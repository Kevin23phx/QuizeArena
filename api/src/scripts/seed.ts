import bcrypt from 'bcryptjs';
import { connectToDatabase, disconnectFromDatabase } from '../config/database.js';
import { UserModel, type UserRole } from '../features/auth/user.model.js';
import { CourseMembershipModel } from '../features/courses/course-membership.model.js';
import { CourseModel } from '../features/courses/course.model.js';
import { QuestionModel } from '../features/quizzes/question.model.js';
import { QuizModel } from '../features/quizzes/quiz.model.js';

// Les comptes admin ne peuvent venir que du seed : jamais de l'API.
const ADMIN_ACCOUNT = {
  name: 'Admin QuizArena',
  email: 'admin@quizarena.local',
  password: 'AdminPass123',
  role: 'admin' as UserRole,
};

const DEMO_ACCOUNTS: Array<{ name: string; email: string; password: string; role: UserRole }> = [
  { name: 'Prof. Aminata Diallo', email: 'teacher@quizarena.local', password: 'TeacherPass123', role: 'teacher' },
  { name: 'Awa Traoré', email: 'student1@quizarena.local', password: 'StudentPass123', role: 'student' },
  { name: 'Moussa Kaboré', email: 'student2@quizarena.local', password: 'StudentPass123', role: 'student' },
  ADMIN_ACCOUNT,
];

async function upsertUser(account: (typeof DEMO_ACCOUNTS)[number]) {
  const passwordHash = await bcrypt.hash(account.password, 12);
  let user = await UserModel.findOne({ email: account.email });
  if (!user) {
    user = await UserModel.create({
      name: account.name,
      email: account.email,
      passwordHash,
      role: account.role,
    });
  }
  return user;
}

async function main(): Promise<void> {
  await connectToDatabase();
  try {
    const [teacher, student1, student2] = await Promise.all(DEMO_ACCOUNTS.map(upsertUser));

    let course = await CourseModel.findOne({ teacherId: teacher._id, name: 'Développement Mobile Flutter' }).select('+joinCode');
    if (!course) {
      course = await CourseModel.create({
        name: 'Développement Mobile Flutter',
        description: 'Cours de démonstration QuizArena (BLoC, Clean Architecture, API REST).',
        teacherId: teacher._id,
        joinCode: 'DEMO2026',
      });
    }

    await Promise.all([
      CourseMembershipModel.updateOne(
        { courseId: course._id, studentId: student1._id },
        { $setOnInsert: { courseId: course._id, studentId: student1._id } },
        { upsert: true },
      ),
      CourseMembershipModel.updateOne(
        { courseId: course._id, studentId: student2._id },
        { $setOnInsert: { courseId: course._id, studentId: student2._id } },
        { upsert: true },
      ),
    ]);

    let quiz = await QuizModel.findOne({ courseId: course._id, title: 'Quiz 1 · Architecture Flutter & HTTP' });
    if (!quiz) {
      quiz = await QuizModel.create({
        courseId: course._id,
        teacherId: teacher._id,
        title: 'Quiz 1 · Architecture Flutter & HTTP',
        description: 'Révision sur Clean Architecture, BLoC et codes HTTP.',
        status: 'published',
      });
      await QuestionModel.create([
        {
          quizId: quiz._id,
          prompt: 'Quelle couche ne doit dépendre ni de Flutter ni de Dio ?',
          options: ['presentation', 'domain', 'data', 'core'],
          correctOptionIndex: 1,
          points: 2,
          position: 0,
        },
        {
          quizId: quiz._id,
          prompt: 'Quel code HTTP indique une erreur de validation de champs ?',
          options: ['200', '401', '422', '500'],
          correctOptionIndex: 2,
          points: 1,
          position: 1,
        },
      ]);
    }

    console.info('Seed completed.');
    console.info(`Teacher: ${teacher.email} / TeacherPass123`);
    console.info(`Students: ${student1.email}, ${student2.email} / StudentPass123`);
    console.info(`Admin: ${ADMIN_ACCOUNT.email} / ${ADMIN_ACCOUNT.password}`);
    console.info(`Course joinCode: ${course.joinCode}`);
  } finally {
    await disconnectFromDatabase();
  }
}

main().catch((error: unknown) => {
  console.error('Seed failed:', error);
  process.exit(1);
});
