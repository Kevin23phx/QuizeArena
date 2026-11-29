import { z } from 'zod';

const quizStatusSchema = z.enum(['draft', 'published']);

const nullableDateTimeSchema = z.string().datetime().nullable();

const validDateWindow = (data: {
  opensAt?: string | null;
  closesAt?: string | null;
}): boolean =>
  data.opensAt == null ||
  data.closesAt == null ||
  new Date(data.closesAt) > new Date(data.opensAt);

const dateWindowRefinement = {
  path: ['closesAt'],
  message: 'closesAt must be after opensAt.',
};

export const createQuizSchema = z.strictObject({
  title: z.string().trim().min(1).max(100),
  description: z.string().trim().max(500).default(''),
  durationMinutes: z.number().int().min(1).default(20),
  status: quizStatusSchema.default('draft'),
  opensAt: nullableDateTimeSchema.default(null),
  closesAt: nullableDateTimeSchema.default(null),
}).refine(validDateWindow, dateWindowRefinement);

export const updateQuizSchema = z.strictObject({
  title: z.string().trim().min(1).max(100).optional(),
  description: z.string().trim().max(500).optional(),
  durationMinutes: z.number().int().min(1).optional(),
  status: quizStatusSchema.optional(),
  opensAt: nullableDateTimeSchema.optional(),
  closesAt: nullableDateTimeSchema.optional(),
}).refine((data) => Object.keys(data).length > 0, {
  message: 'At least one field must be provided.',
}).refine(validDateWindow, dateWindowRefinement);

export const createQuestionSchema = z.preprocess(
  (val) => {
    if (typeof val === 'object' && val !== null) {
      const raw = val as Record<string, unknown>;
      return {
        prompt: raw.prompt ?? raw.text,
        options: raw.options ?? raw.choices,
        correctOptionIndex: raw.correctOptionIndex ?? raw.correctIndex,
        points: raw.points,
        position: raw.position ?? raw.order,
      };
    }
    return val;
  },
  z.strictObject({
    prompt: z.string().trim().min(1).max(500),
    options: z.array(z.string().trim().min(1).max(150)).min(2).max(6),
    correctOptionIndex: z.number().int().min(0),
    points: z.number().int().min(1).max(100).default(1),
    position: z.number().int().min(0).optional(),
  }).refine((question) => question.correctOptionIndex < question.options.length, {
    path: ['correctOptionIndex'],
    message: 'Correct option index must refer to an existing option.',
  }),
);

export const updateQuestionSchema = z.preprocess(
  (val) => {
    if (typeof val === 'object' && val !== null) {
      const raw = val as Record<string, unknown>;
      const res: Record<string, unknown> = {};
      if (raw.prompt !== undefined || raw.text !== undefined) res.prompt = raw.prompt ?? raw.text;
      if (raw.options !== undefined || raw.choices !== undefined) res.options = raw.options ?? raw.choices;
      if (raw.correctOptionIndex !== undefined || raw.correctIndex !== undefined) {
        res.correctOptionIndex = raw.correctOptionIndex ?? raw.correctIndex;
      }
      if (raw.points !== undefined) res.points = raw.points;
      if (raw.position !== undefined || raw.order !== undefined) res.position = raw.position ?? raw.order;
      return res;
    }
    return val;
  },
  z.strictObject({
    prompt: z.string().trim().min(1).max(500).optional(),
    options: z.array(z.string().trim().min(1).max(150)).min(2).max(6).optional(),
    correctOptionIndex: z.number().int().min(0).optional(),
    points: z.number().int().min(1).max(100).optional(),
    position: z.number().int().min(0).optional(),
  }).refine((data) => Object.keys(data).length > 0, {
    message: 'At least one field must be provided.',
  }).refine(
    (question) =>
      question.options === undefined ||
      question.correctOptionIndex === undefined ||
      question.correctOptionIndex < question.options.length,
    {
      path: ['correctOptionIndex'],
      message: 'Correct option index must refer to an existing option.',
    },
  ),
);

export const courseIdParamSchema = z.strictObject({
  courseId: z.string().regex(/^[0-9a-fA-F]{24}$/),
});

export const quizIdParamSchema = z.strictObject({
  quizId: z.string().regex(/^[0-9a-fA-F]{24}$/),
});

export const questionIdParamSchema = z.strictObject({
  questionId: z.string().regex(/^[0-9a-fA-F]{24}$/),
});

export const listCourseQuizzesQuerySchema = z.strictObject({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(50).default(20),
  q: z.string().trim().min(1).max(100).optional(),
});

export const quizResultsQuerySchema = z.strictObject({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(50).default(20),
});

export type CreateQuizInput = z.infer<typeof createQuizSchema>;
export type UpdateQuizInput = z.infer<typeof updateQuizSchema>;
export type CreateQuestionInput = z.infer<typeof createQuestionSchema>;
export type UpdateQuestionInput = z.infer<typeof updateQuestionSchema>;
export type ListCourseQuizzesQuery = z.infer<typeof listCourseQuizzesQuerySchema>;
export type QuizResultsQuery = z.infer<typeof quizResultsQuerySchema>;
