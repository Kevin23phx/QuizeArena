import { AppError } from '../../core/errors/app-error.js';
import { CourseMembershipModel } from '../courses/course-membership.model.js';
import { CourseModel } from '../courses/course.model.js';
import type { UserRole } from '../auth/user.model.js';
import { QuestionModel } from './question.model.js';
import { QuizModel } from './quiz.model.js';
import type {
  CreateQuestionInput,
  CreateQuizInput,
  ListCourseQuizzesQuery,
  UpdateQuestionInput,
  UpdateQuizInput,
} from './quiz.schemas.js';

function escapeRegExp(value: string): string {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function isDuplicateKeyError(error: unknown): boolean {
  return typeof error === 'object' && error !== null && 'code' in error && error.code === 11000;
}

function toDateOrNull(value: string | Date | null | undefined): Date | null {
  if (value == null) return null;
  return value instanceof Date ? value : new Date(value);
}

function invalidBody(field: string, message: string): AppError {
  return new AppError(422, 'VALIDATION_ERROR', 'The request body is invalid.', [
    { field, message },
  ]);
}

async function countQuestionsByQuiz(quizIds: readonly unknown[]): Promise<Map<string, number>> {
  if (quizIds.length === 0) return new Map();
  const rows = await QuestionModel.aggregate<{ _id: unknown; count: number }>([
    { $match: { quizId: { $in: quizIds } } },
    { $group: { _id: '$quizId', count: { $sum: 1 } } },
  ]);
  return new Map(rows.map((row) => [String(row._id), row.count]));
}

export async function createQuiz(courseId: string, teacherId: string, input: CreateQuizInput) {
  const course = await CourseModel.findById(courseId).select('teacherId');
  if (!course || course.teacherId.toString() !== teacherId) {
    throw new AppError(404, 'COURSE_NOT_FOUND', 'Course not found.');
  }

  if (input.status === 'published') {
    throw invalidBody('status', 'Add at least one question before publishing.');
  }

  const quiz = await QuizModel.create({ ...input, courseId, teacherId });
  return toQuizDto(quiz, 0);
}

export async function updateQuiz(quizId: string, teacherId: string, input: UpdateQuizInput) {
  const quiz = await QuizModel.findOne({ _id: quizId, teacherId });
  if (!quiz) throw new AppError(404, 'QUIZ_NOT_FOUND', 'Quiz not found.');
  if (quiz.status !== 'draft') {
    throw new AppError(409, 'QUIZ_NOT_EDITABLE', 'Only draft quizzes can be edited.');
  }

  const opensAt = input.opensAt !== undefined ? toDateOrNull(input.opensAt) : toDateOrNull(quiz.opensAt);
  const closesAt = input.closesAt !== undefined ? toDateOrNull(input.closesAt) : toDateOrNull(quiz.closesAt);
  if (opensAt && closesAt && closesAt <= opensAt) {
    throw invalidBody('closesAt', 'closesAt must be after opensAt.');
  }

  const questionCount = await QuestionModel.countDocuments({ quizId: quiz._id });
  if (input.status === 'published' && questionCount === 0) {
    throw invalidBody('status', 'Add at least one question before publishing.');
  }

  if (input.title !== undefined) quiz.title = input.title;
  if (input.description !== undefined) quiz.description = input.description;
  if (input.durationMinutes !== undefined) quiz.durationMinutes = input.durationMinutes;
  if (input.status !== undefined) quiz.status = input.status;
  if (input.opensAt !== undefined) quiz.opensAt = opensAt;
  if (input.closesAt !== undefined) quiz.closesAt = closesAt;
  await quiz.save();

  return toQuizDto(quiz, questionCount);
}

export async function deleteQuiz(quizId: string, teacherId: string): Promise<void> {
  const quiz = await QuizModel.findOne({ _id: quizId, teacherId });
  if (!quiz) throw new AppError(404, 'QUIZ_NOT_FOUND', 'Quiz not found.');
  if (quiz.status !== 'draft') {
    throw new AppError(409, 'QUIZ_NOT_EDITABLE', 'Only draft quizzes can be deleted.');
  }

  await QuestionModel.deleteMany({ quizId: quiz._id });
  await QuizModel.deleteOne({ _id: quiz._id });
}

export async function addQuestion(quizId: string, teacherId: string, input: CreateQuestionInput) {
  const quiz = await QuizModel.findOne({ _id: quizId, teacherId });
  if (!quiz) throw new AppError(404, 'QUIZ_NOT_FOUND', 'Quiz not found.');
  if (quiz.status !== 'draft') {
    throw new AppError(409, 'QUIZ_NOT_EDITABLE', 'Only draft quizzes can be edited.');
  }

  const lastQuestion = await QuestionModel.findOne({ quizId }).sort({ position: -1 }).select('position');
  const position = input.position ?? (lastQuestion ? lastQuestion.position + 1 : 0);
  try {
    const question = await QuestionModel.create({ ...input, position, quizId });
    return toQuestionDto(question, true);
  } catch (error: unknown) {
    if (isDuplicateKeyError(error)) {
      throw new AppError(409, 'QUESTION_POSITION_CONFLICT', 'A question already exists at this position.');
    }
    throw error;
  }
}

export async function updateQuestion(questionId: string, teacherId: string, input: UpdateQuestionInput) {
  const question = await QuestionModel.findById(questionId).select('+correctOptionIndex');
  if (!question) throw new AppError(404, 'QUESTION_NOT_FOUND', 'Question not found.');

  const quiz = await QuizModel.findOne({ _id: question.quizId, teacherId }).select('status');
  if (!quiz) throw new AppError(404, 'QUESTION_NOT_FOUND', 'Question not found.');
  if (quiz.status !== 'draft') {
    throw new AppError(409, 'QUIZ_NOT_EDITABLE', 'Only draft quizzes can be edited.');
  }

  const nextOptions = input.options ?? question.options;
  const nextCorrectIndex = input.correctOptionIndex ?? question.correctOptionIndex;
  if (nextCorrectIndex >= nextOptions.length) {
    throw new AppError(422, 'VALIDATION_ERROR', 'The request body is invalid.', [
      { field: 'correctOptionIndex', message: 'Correct option index must refer to an existing option.' },
    ]);
  }

  if (input.prompt !== undefined) question.prompt = input.prompt;
  if (input.options !== undefined) question.options = input.options;
  if (input.correctOptionIndex !== undefined) question.correctOptionIndex = input.correctOptionIndex;
  if (input.points !== undefined) question.points = input.points;
  if (input.position !== undefined) question.position = input.position;

  try {
    await question.save();
  } catch (error: unknown) {
    if (isDuplicateKeyError(error)) {
      throw new AppError(409, 'QUESTION_POSITION_CONFLICT', 'A question already exists at this position.');
    }
    throw error;
  }

  return toQuestionDto(question, true);
}

export async function deleteQuestion(questionId: string, teacherId: string): Promise<void> {
  const question = await QuestionModel.findById(questionId).select('quizId');
  if (!question) throw new AppError(404, 'QUESTION_NOT_FOUND', 'Question not found.');

  const quiz = await QuizModel.findOne({ _id: question.quizId, teacherId }).select('status');
  if (!quiz) throw new AppError(404, 'QUESTION_NOT_FOUND', 'Question not found.');
  if (quiz.status !== 'draft') {
    throw new AppError(409, 'QUIZ_NOT_EDITABLE', 'Only draft quizzes can be edited.');
  }

  await QuestionModel.deleteOne({ _id: question._id });
}

export async function publishQuiz(quizId: string, teacherId: string) {
  const quiz = await QuizModel.findOne({ _id: quizId, teacherId });
  if (!quiz) throw new AppError(404, 'QUIZ_NOT_FOUND', 'Quiz not found.');
  if (quiz.status !== 'draft') {
    throw new AppError(409, 'QUIZ_NOT_EDITABLE', 'Only draft quizzes can be published.');
  }
  const questionCount = await QuestionModel.countDocuments({ quizId });
  if (questionCount === 0) {
    throw new AppError(409, 'QUIZ_HAS_NO_QUESTIONS', 'Add at least one question before publishing.');
  }
  quiz.status = 'published';
  await quiz.save();
  return toQuizDto(quiz, questionCount);
}

export async function closeQuiz(quizId: string, teacherId: string) {
  const quiz = await QuizModel.findOne({ _id: quizId, teacherId });
  if (!quiz) throw new AppError(404, 'QUIZ_NOT_FOUND', 'Quiz not found.');
  if (quiz.status !== 'published') {
    throw new AppError(409, 'QUIZ_NOT_PUBLISHED', 'Only published quizzes can be closed.');
  }
  quiz.status = 'closed';
  await quiz.save();
  const questionCount = await QuestionModel.countDocuments({ quizId });
  return toQuizDto(quiz, questionCount);
}

export async function listCourseQuizzes(
  courseId: string,
  userId: string,
  role: UserRole,
  query: ListCourseQuizzesQuery,
) {
  const course = await CourseModel.findById(courseId).select('teacherId');
  if (!course) throw new AppError(404, 'COURSE_NOT_FOUND', 'Course not found.');

  const baseFilter: Record<string, unknown> = { courseId };
  if (role === 'teacher') {
    if (course.teacherId.toString() !== userId) throw new AppError(404, 'COURSE_NOT_FOUND', 'Course not found.');
  } else {
    const member = await CourseMembershipModel.exists({ courseId, studentId: userId });
    if (!member) throw new AppError(404, 'COURSE_NOT_FOUND', 'Course not found.');
    baseFilter.status = 'published';
  }

  const filter = query.q
    ? { ...baseFilter, title: { $regex: escapeRegExp(query.q), $options: 'i' } }
    : baseFilter;
  const skip = (query.page - 1) * query.limit;

  const [quizzes, total] = await Promise.all([
    QuizModel.find(filter).sort({ createdAt: -1 }).skip(skip).limit(query.limit),
    QuizModel.countDocuments(filter),
  ]);
  const counts = await countQuestionsByQuiz(quizzes.map((quiz) => quiz._id));

  return {
    data: quizzes.map((quiz) => toQuizDto(quiz, counts.get(quiz.id) ?? 0)),
    meta: { page: query.page, limit: query.limit, total },
  };
}

export async function getQuiz(quizId: string, userId: string, role: UserRole) {
  const quiz = await QuizModel.findById(quizId);
  if (!quiz) throw new AppError(404, 'QUIZ_NOT_FOUND', 'Quiz not found.');

  const isTeacher = role === 'teacher' && quiz.teacherId.toString() === userId;
  if (!isTeacher) {
    const member = role === 'student' && await CourseMembershipModel.exists({
      courseId: quiz.courseId,
      studentId: userId,
    });
    if (!member || quiz.status !== 'published') {
      throw new AppError(404, 'QUIZ_NOT_FOUND', 'Quiz not found.');
    }
  }

  let questionsQuery = QuestionModel.find({ quizId }).sort({ position: 1 });
  if (isTeacher) questionsQuery = questionsQuery.select('+correctOptionIndex');
  const questions = await questionsQuery;
  return {
    data: {
      ...toQuizDto(quiz, questions.length),
      questions: questions.map((question) => toQuestionDto(question, isTeacher)),
    },
  };
}

function toQuizDto(
  quiz: {
    id?: string;
    _id: { toString(): string };
    courseId: unknown;
    teacherId: unknown;
    title: string;
    description: string;
    durationMinutes: number;
    opensAt?: Date | null;
    closesAt?: Date | null;
    timePerQuestionSeconds: number;
    status: string;
    createdAt: Date;
  },
  questionCount: number,
) {
  const opensAt = toDateOrNull(quiz.opensAt);
  const closesAt = toDateOrNull(quiz.closesAt);
  return {
    id: quiz.id ?? quiz._id.toString(),
    courseId: String(quiz.courseId),
    teacherId: String(quiz.teacherId),
    title: quiz.title,
    description: quiz.description,
    durationMinutes: quiz.durationMinutes ?? 20,
    status: quiz.status,
    questionCount,
    opensAt: opensAt ? opensAt.toISOString() : null,
    closesAt: closesAt ? closesAt.toISOString() : null,
    timePerQuestionSeconds: quiz.timePerQuestionSeconds,
    createdAt: quiz.createdAt,
  };
}

function toQuestionDto(
  question: {
    id?: string;
    _id: { toString(): string };
    quizId: unknown;
    prompt: string;
    options: string[];
    correctOptionIndex?: number;
    points: number;
    position: number;
  },
  includeAnswer: boolean,
) {
  // Les deux jeux de noms sont exposés le temps que l'app Flutter et l'API
  // convergent vers le contrat Quiz v4 (text/choices/correctIndex/order).
  return {
    id: question.id ?? question._id.toString(),
    quizId: String(question.quizId),
    prompt: question.prompt,
    text: question.prompt,
    options: question.options,
    choices: question.options,
    points: question.points,
    position: question.position,
    order: question.position,
    ...(includeAnswer
      ? {
          correctOptionIndex: question.correctOptionIndex,
          correctIndex: question.correctOptionIndex,
        }
      : {}),
  };
}
