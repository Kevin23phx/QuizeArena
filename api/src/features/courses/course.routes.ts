import { Router } from 'express';
import { requireAuthentication } from '../../core/middleware/authentication.middleware.js';
import { requireRoles } from '../../core/middleware/authorization.middleware.js';
import {
  createCourseController,
  getCourseController,
  joinCourseController,
  listCourseMembersController,
  listCoursesController,
  updateCourseController,
} from './course.controller.js';

export const courseRouter = Router();

courseRouter.post('/', requireAuthentication, requireRoles('teacher'), createCourseController);
courseRouter.get('/', requireAuthentication, listCoursesController);
courseRouter.post('/join', requireAuthentication, requireRoles('student'), joinCourseController);
courseRouter.get('/:courseId/members', requireAuthentication, requireRoles('teacher'), listCourseMembersController);
courseRouter.patch('/:courseId', requireAuthentication, requireRoles('teacher'), updateCourseController);
courseRouter.get('/:courseId', requireAuthentication, getCourseController);
