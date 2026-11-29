import { z } from 'zod';

const objectId = z.string().regex(/^[0-9a-fA-F]{24}$/, 'ID must be a valid MongoDB ID');

export const roleRequestIdParamSchema = z.strictObject({ id: objectId });
export const userIdParamSchema = z.strictObject({ id: objectId });

export const listRoleRequestsQuerySchema = z.strictObject({
  status: z.enum(['pending', 'approved', 'rejected']).default('pending'),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(50).default(20),
});

export const decisionSchema = z.strictObject({
  decision: z.enum(['approve', 'reject']),
});

export const listUsersQuerySchema = z.strictObject({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(50).default(20),
  q: z.string().trim().min(1).max(100).optional(),
});

// Un administrateur ne peut jamais être créé ni attribué via l'API.
export const updateUserRoleSchema = z.strictObject({
  role: z.enum(['student', 'teacher']),
});

export const updateUserStatusSchema = z.strictObject({
  isActive: z.boolean(),
});

export type ListRoleRequestsQuery = z.infer<typeof listRoleRequestsQuerySchema>;
export type DecisionInput = z.infer<typeof decisionSchema>;
export type ListUsersQuery = z.infer<typeof listUsersQuerySchema>;
export type UpdateUserRoleInput = z.infer<typeof updateUserRoleSchema>;
export type UpdateUserStatusInput = z.infer<typeof updateUserStatusSchema>;
