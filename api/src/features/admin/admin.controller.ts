import type { RequestHandler } from 'express';
import { AppError } from '../../core/errors/app-error.js';
import { toErrorDetails } from '../../core/validation/zod-error-details.js';
import {
  decisionSchema,
  listRoleRequestsQuerySchema,
  listUsersQuerySchema,
  roleRequestIdParamSchema,
  updateUserRoleSchema,
  updateUserStatusSchema,
  userIdParamSchema,
} from './admin.schemas.js';
import {
  createRoleRequest,
  decideRoleRequest,
  getCurrentAccount,
  listRoleRequests,
  listUsers,
  updateUserRole,
  updateUserStatus,
} from './admin.service.js';

export const meController: RequestHandler = async (request, response, next) => {
  const authUser = request.authUser;
  if (!authUser) {
    next(new AppError(401, 'AUTHENTICATION_REQUIRED', 'Authentication is required.'));
    return;
  }

  try {
    response.status(200).json({ data: await getCurrentAccount(authUser.id) });
  } catch (error: unknown) {
    next(error);
  }
};

export const createRoleRequestController: RequestHandler = async (request, response, next) => {
  const authUser = request.authUser;
  if (!authUser) {
    next(new AppError(401, 'AUTHENTICATION_REQUIRED', 'Authentication is required.'));
    return;
  }

  try {
    response.status(201).json({ data: await createRoleRequest(authUser.id) });
  } catch (error: unknown) {
    next(error);
  }
};

export const listRoleRequestsController: RequestHandler = async (request, response, next) => {
  const parsedQuery = listRoleRequestsQuerySchema.safeParse(request.query);
  if (!parsedQuery.success) {
    next(new AppError(422, 'VALIDATION_ERROR', 'The query parameters are invalid.', toErrorDetails(parsedQuery.error.issues)));
    return;
  }

  try {
    response.status(200).json(await listRoleRequests(parsedQuery.data));
  } catch (error: unknown) {
    next(error);
  }
};

export const decideRoleRequestController: RequestHandler = async (request, response, next) => {
  const parsedParams = roleRequestIdParamSchema.safeParse(request.params);
  const parsedBody = decisionSchema.safeParse(request.body);
  if (!parsedParams.success) {
    next(new AppError(422, 'VALIDATION_ERROR', 'The role request ID is invalid.', toErrorDetails(parsedParams.error.issues)));
    return;
  }
  if (!parsedBody.success) {
    next(new AppError(422, 'VALIDATION_ERROR', 'The request body is invalid.', toErrorDetails(parsedBody.error.issues)));
    return;
  }
  const authUser = request.authUser;
  if (!authUser) {
    next(new AppError(401, 'AUTHENTICATION_REQUIRED', 'Authentication is required.'));
    return;
  }

  try {
    const decision = await decideRoleRequest(parsedParams.data.id, authUser.id, parsedBody.data);
    response.status(200).json({ data: decision });
  } catch (error: unknown) {
    next(error);
  }
};

export const listUsersController: RequestHandler = async (request, response, next) => {
  const parsedQuery = listUsersQuerySchema.safeParse(request.query);
  if (!parsedQuery.success) {
    next(new AppError(422, 'VALIDATION_ERROR', 'The query parameters are invalid.', toErrorDetails(parsedQuery.error.issues)));
    return;
  }

  try {
    response.status(200).json(await listUsers(parsedQuery.data));
  } catch (error: unknown) {
    next(error);
  }
};

export const updateUserRoleController: RequestHandler = async (request, response, next) => {
  const parsedParams = userIdParamSchema.safeParse(request.params);
  const parsedBody = updateUserRoleSchema.safeParse(request.body);
  if (!parsedParams.success) {
    next(new AppError(422, 'VALIDATION_ERROR', 'The user ID is invalid.', toErrorDetails(parsedParams.error.issues)));
    return;
  }
  if (!parsedBody.success) {
    next(new AppError(422, 'VALIDATION_ERROR', 'The request body is invalid.', toErrorDetails(parsedBody.error.issues)));
    return;
  }

  try {
    const user = await updateUserRole(parsedParams.data.id, parsedBody.data);
    response.status(200).json({ data: user });
  } catch (error: unknown) {
    next(error);
  }
};

export const updateUserStatusController: RequestHandler = async (request, response, next) => {
  const parsedParams = userIdParamSchema.safeParse(request.params);
  const parsedBody = updateUserStatusSchema.safeParse(request.body);
  if (!parsedParams.success) {
    next(new AppError(422, 'VALIDATION_ERROR', 'The user ID is invalid.', toErrorDetails(parsedParams.error.issues)));
    return;
  }
  if (!parsedBody.success) {
    next(new AppError(422, 'VALIDATION_ERROR', 'The request body is invalid.', toErrorDetails(parsedBody.error.issues)));
    return;
  }

  try {
    const user = await updateUserStatus(parsedParams.data.id, parsedBody.data);
    response.status(200).json({ data: user });
  } catch (error: unknown) {
    next(error);
  }
};
