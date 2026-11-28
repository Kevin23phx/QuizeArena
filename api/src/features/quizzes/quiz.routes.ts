import { Router } from 'express';
import { requireAuthentication } from '../../core/middleware/authentication.middleware.js';
import { requireRoles } from '../../core/middleware/authorization.middleware.js';
import {
  addQuestionController,
  closeQuizController,
  createQuizController,
  deleteQuestionController,
  deleteQuizController,
  getQuizController,
  getQuizLeaderboardController,
  getQuizResultsController,
  listCourseQuizzesController,
  publishQuizController,
  updateQuestionController,
  updateQuizController,
} from './quiz.controller.js';

export const quizRouter = Router();

quizRouter.post('/courses/:courseId/quizzes', requireAuthentication, requireRoles('teacher'), createQuizController);
quizRouter.get('/courses/:courseId/quizzes', requireAuthentication, listCourseQuizzesController);
quizRouter.post('/quizzes/:quizId/questions', requireAuthentication, requireRoles('teacher'), addQuestionController);
quizRouter.patch('/questions/:questionId', requireAuthentication, requireRoles('teacher'), updateQuestionController);
quizRouter.delete('/questions/:questionId', requireAuthentication, requireRoles('teacher'), deleteQuestionController);
quizRouter.post('/quizzes/:quizId/publish', requireAuthentication, requireRoles('teacher'), publishQuizController);
quizRouter.post('/quizzes/:quizId/close', requireAuthentication, requireRoles('teacher'), closeQuizController);
quizRouter.get('/quizzes/:quizId', requireAuthentication, getQuizController);
quizRouter.patch('/quizzes/:quizId', requireAuthentication, requireRoles('teacher'), updateQuizController);
quizRouter.delete('/quizzes/:quizId', requireAuthentication, requireRoles('teacher'), deleteQuizController);
quizRouter.get('/quizzes/:quizId/results', requireAuthentication, requireRoles('teacher'), getQuizResultsController);
quizRouter.get('/quizzes/:quizId/leaderboard', requireAuthentication, getQuizLeaderboardController);
