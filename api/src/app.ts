import { readFileSync } from 'node:fs';
import cors from 'cors';
import express from 'express';
import { rateLimit } from 'express-rate-limit';
import helmet from 'helmet';
import swaggerUi from 'swagger-ui-express';
import { env } from './config/env.js';
import { errorHandler } from './core/middleware/error.middleware.js';
import { notFoundHandler } from './core/middleware/not-found.middleware.js';
import { accountRouter, adminRouter } from './features/admin/admin.routes.js';
import { authRouter } from './features/auth/auth.routes.js';
import { attemptRouter } from './features/attempts/attempt.routes.js';
import { courseRouter } from './features/courses/course.routes.js';
import { healthRouter } from './features/health/health.routes.js';
import { quizRouter } from './features/quizzes/quiz.routes.js';

const openApiSpec = readFileSync(new URL('../../docs/openapi.yaml', import.meta.url), 'utf8');

export const app = express();

app.disable('x-powered-by');
// cross-origin : l'app Flutter web (autre port) doit pouvoir lire les réponses API.
app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));
app.use(cors({ origin: env.CORS_ORIGIN === '*' ? true : env.CORS_ORIGIN }));
app.use(express.json({ limit: '100kb' }));
app.use(rateLimit({ windowMs: 15 * 60 * 1000, limit: 300, standardHeaders: 'draft-8', legacyHeaders: false }));

app.use(
  '/api-docs',
  helmet.contentSecurityPolicy({
    directives: {
      scriptSrc: ["'self'", "'unsafe-inline'"],
    },
  }),
);
app.get('/openapi.yaml', (_request, response) => {
  response.type('application/yaml').send(openApiSpec);
});
app.use(
  '/api-docs',
  swaggerUi.serve,
  swaggerUi.setup(undefined, {
    customSiteTitle: 'QuizArena API',
    swaggerOptions: { url: '/openapi.yaml' },
  }),
);

app.get('/', (_request, response) => response.redirect('/api-docs/'));

app.use('/api/v1', healthRouter);
app.use('/api/v1/auth', authRouter);
app.use('/api/v1', accountRouter);
app.use('/api/v1/admin', adminRouter);
app.use('/api/v1/courses', courseRouter);
app.use('/api/v1', quizRouter);
app.use('/api/v1', attemptRouter);

app.use(notFoundHandler);
app.use(errorHandler);
