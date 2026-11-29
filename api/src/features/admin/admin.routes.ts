import { Router } from 'express';
import { requireAuthentication } from '../../core/middleware/authentication.middleware.js';
import { requireRoles } from '../../core/middleware/authorization.middleware.js';
import {
  createRoleRequestController,
  decideRoleRequestController,
  listRoleRequestsController,
  listUsersController,
  meController,
  updateUserRoleController,
  updateUserStatusController,
} from './admin.controller.js';

// Compte courant : disponible pour tous les rôles authentifiés.
export const accountRouter = Router();
accountRouter.get('/me', requireAuthentication, meController);
accountRouter.post('/me/role-request', requireAuthentication, createRoleRequestController);

// Espace admin : 403 pour étudiant et enseignant, sans exception.
export const adminRouter = Router();
adminRouter.use(requireAuthentication, requireRoles('admin'));
adminRouter.get('/role-requests', listRoleRequestsController);
adminRouter.post('/role-requests/:id/decision', decideRoleRequestController);
adminRouter.get('/users', listUsersController);
adminRouter.patch('/users/:id/role', updateUserRoleController);
adminRouter.patch('/users/:id/status', updateUserStatusController);
