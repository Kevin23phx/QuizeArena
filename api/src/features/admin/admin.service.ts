import { AppError } from '../../core/errors/app-error.js';
import { UserModel, type UserRole } from '../auth/user.model.js';
import { revokeSessionsForUser } from '../auth/session.service.js';
import type {
  DecisionInput,
  ListRoleRequestsQuery,
  ListUsersQuery,
  UpdateUserRoleInput,
  UpdateUserStatusInput,
} from './admin.schemas.js';
import { RoleRequestModel, type RoleRequestStatus } from './role-request.model.js';

interface PublicUserView {
  id: string;
  name: string;
  email: string;
  role: UserRole;
  isActive: boolean;
}

function escapeRegExp(value: string): string {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function isDuplicateKeyError(error: unknown): boolean {
  return (
    typeof error === 'object' &&
    error !== null &&
    'code' in error &&
    error.code === 11000
  );
}

function toPublicUser(user: {
  _id: { toString(): string };
  name: string;
  email: string;
  role: string;
  isActive: boolean;
}): PublicUserView {
  return {
    id: user._id.toString(),
    name: user.name,
    email: user.email,
    role: user.role as UserRole,
    isActive: user.isActive !== false,
  };
}

// MongoDB local fonctionne en standalone : pas de transaction multi-documents.
// La demande est réservée par une mise à jour conditionnelle, puis le rôle est
// changé ; en cas d'échec, la décision est annulée pour rester "tout ou rien".
async function rollbackDecision(requestId: string): Promise<void> {
  await RoleRequestModel.updateOne(
    { _id: requestId, status: 'approved' },
    { $set: { status: 'pending', decidedAt: null, decidedBy: null } },
  );
}

export async function getCurrentAccount(userId: string) {
  const user = await UserModel.findById(userId);
  if (!user) throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');

  const lastRequest = await RoleRequestModel.findOne({ userId }).sort({ createdAt: -1, _id: -1 });

  return {
    ...toPublicUser(user),
    roleRequest: lastRequest
      ? {
          id: lastRequest.id,
          status: lastRequest.status as RoleRequestStatus,
          createdAt: lastRequest.createdAt,
        }
      : null,
  };
}

export async function createRoleRequest(userId: string) {
  const user = await UserModel.findById(userId);
  if (!user) throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');
  if (user.role !== 'student') {
    throw new AppError(409, 'ROLE_REQUEST_NOT_ALLOWED', 'Only a student can request the teacher role.');
  }

  if (await RoleRequestModel.exists({ userId, status: 'pending' })) {
    throw new AppError(409, 'ROLE_REQUEST_ALREADY_PENDING', 'A role request is already pending.');
  }

  try {
    const request = await RoleRequestModel.create({ userId });
    return {
      id: request.id,
      status: request.status as RoleRequestStatus,
      createdAt: request.createdAt,
    };
  } catch (error: unknown) {
    if (isDuplicateKeyError(error)) {
      throw new AppError(409, 'ROLE_REQUEST_ALREADY_PENDING', 'A role request is already pending.');
    }
    throw error;
  }
}

export async function listRoleRequests(query: ListRoleRequestsQuery) {
  const filter = { status: query.status };
  const [requests, total] = await Promise.all([
    RoleRequestModel.find(filter)
      .sort({ createdAt: -1, _id: -1 })
      .skip((query.page - 1) * query.limit)
      .limit(query.limit)
      .populate('userId', 'name email'),
    RoleRequestModel.countDocuments(filter),
  ]);

  return {
    data: requests.map((request) => {
      const applicant = request.userId as unknown as {
        _id?: { toString(): string };
        name?: string;
        email?: string;
      } | null;
      return {
        id: request.id,
        userId: applicant?._id?.toString() ?? request.userId.toString(),
        userName: applicant?.name ?? 'Compte supprimé',
        email: applicant?.email ?? '',
        status: request.status as RoleRequestStatus,
        createdAt: request.createdAt,
      };
    }),
    meta: { page: query.page, limit: query.limit, total },
  };
}

export async function decideRoleRequest(
  requestId: string,
  adminId: string,
  input: DecisionInput,
) {
  const request = await RoleRequestModel.findById(requestId);
  if (!request) throw new AppError(404, 'ROLE_REQUEST_NOT_FOUND', 'Role request not found.');
  if (request.status !== 'pending') {
    throw new AppError(409, 'ROLE_REQUEST_ALREADY_DECIDED', 'This role request has already been decided.');
  }

  const target = await UserModel.findById(request.userId);
  if (!target) throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');
  if (input.decision === 'approve' && target.role !== 'student') {
    throw new AppError(409, 'ROLE_REQUEST_TARGET_CHANGED', 'The account is no longer a student.');
  }
  if (input.decision === 'approve' && target.isActive === false) {
    throw new AppError(409, 'ROLE_REQUEST_TARGET_DISABLED', 'The account has been deactivated.');
  }

  const nextStatus: RoleRequestStatus = input.decision === 'approve' ? 'approved' : 'rejected';
  const claimed = await RoleRequestModel.findOneAndUpdate(
    { _id: requestId, status: 'pending' },
    { $set: { status: nextStatus, decidedAt: new Date(), decidedBy: adminId } },
    { new: true },
  );

  // Concurrence : une autre décision vient de prendre la demande.
  if (!claimed) {
    throw new AppError(409, 'ROLE_REQUEST_ALREADY_DECIDED', 'This role request has already been decided.');
  }

  if (input.decision === 'approve') {
    let promoted;
    try {
      promoted = await UserModel.findOneAndUpdate(
        { _id: target.id, role: 'student' },
        { $set: { role: 'teacher' } },
        { new: true },
      );
    } catch (error: unknown) {
      await rollbackDecision(requestId);
      throw error;
    }

    if (!promoted) {
      await rollbackDecision(requestId);
      throw new AppError(409, 'ROLE_REQUEST_TARGET_CHANGED', 'The account is no longer a student.');
    }
  }

  return {
    id: claimed.id,
    userId: target.id,
    status: nextStatus,
    createdAt: claimed.createdAt,
    decidedAt: claimed.decidedAt,
  };
}

export async function listUsers(query: ListUsersQuery) {
  const pattern = query.q ? escapeRegExp(query.q) : null;
  const filter = pattern
    ? { $or: [{ name: { $regex: pattern, $options: 'i' } }, { email: { $regex: pattern, $options: 'i' } }] }
    : {};

  const [users, total] = await Promise.all([
    UserModel.find(filter)
      .select('name email role isActive')
      .sort({ createdAt: -1, _id: -1 })
      .skip((query.page - 1) * query.limit)
      .limit(query.limit),
    UserModel.countDocuments(filter),
  ]);

  return {
    data: users.map(toPublicUser),
    meta: { page: query.page, limit: query.limit, total },
  };
}

export async function updateUserRole(targetId: string, input: UpdateUserRoleInput) {
  const target = await UserModel.findById(targetId);
  if (!target) throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');
  if (target.role === 'admin') {
    throw new AppError(403, 'ADMIN_IMMUTABLE', 'An administrator account cannot be modified.');
  }

  target.role = input.role;
  await target.save();
  return toPublicUser(target);
}

export async function updateUserStatus(targetId: string, input: UpdateUserStatusInput) {
  const target = await UserModel.findById(targetId);
  if (!target) throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');
  if (target.role === 'admin') {
    throw new AppError(403, 'ADMIN_IMMUTABLE', 'An administrator account cannot be modified.');
  }

  target.isActive = input.isActive;
  await target.save();
  if (!input.isActive) await revokeSessionsForUser(target.id);
  return toPublicUser(target);
}
