import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import dotenv from 'dotenv';

dotenv.config({ path: '.env' });
dotenv.config({ path: '.env.test', override: true });
process.env.NODE_ENV = 'test';

const mongoUri = process.env.MONGODB_URI;
if (!mongoUri?.split('?')[0].endsWith('/quizarena_test')) {
  throw new Error('Tests require a separate MongoDB database named quizarena_test. Copy .env.test.example to .env.test first.');
}

type Role = 'student' | 'teacher' | 'admin';
type RequestStatus = 'pending' | 'approved' | 'rejected';

interface ApiResult<T> {
  status: number;
  body: T;
  raw: string;
}

interface ErrorBody {
  error: { code: string; message: string; details: unknown[] };
}

interface AccountData {
  id: string;
  name: string;
  email: string;
  role: Role;
  isActive: boolean;
  roleRequest: { id: string; status: RequestStatus; createdAt: string } | null;
}

interface RoleRequestData {
  id: string;
  userId: string;
  userName: string;
  email: string;
  status: RequestStatus;
  createdAt: string;
}

interface ListResult<T> {
  data: T[];
  meta: { page: number; limit: number; total: number };
}

let server: import('node:http').Server;
let baseUrl: string;
let userModule: typeof import('../src/features/auth/user.model.js');
let adminToken: string;
let teacherToken: string;
let studentToken: string;
let student2Token: string;
let adminId: string;
let teacherId: string;
let studentId: string;
let student2Id: string;
let studentRequestId: string;

async function call<T = Record<string, unknown>>(
  path: string,
  token?: string,
  init: { method?: string; body?: unknown } = {},
): Promise<ApiResult<T>> {
  const headers: Record<string, string> = {};
  if (token) headers.authorization = `Bearer ${token}`;
  if (init.body !== undefined) headers['content-type'] = 'application/json';

  const response = await fetch(`${baseUrl}/api/v1${path}`, {
    method: init.method ?? 'GET',
    headers,
    body: init.body === undefined ? undefined : JSON.stringify(init.body),
  });
  const raw = await response.text();
  return { status: response.status, body: (raw ? JSON.parse(raw) : null) as T, raw };
}

function assertNoSecrets(raw: string): void {
  assert.equal(raw.includes('passwordHash'), false, 'passwordHash must not leak');
  assert.equal(raw.includes('refreshToken'), false, 'refreshToken must not leak');
  assert.equal(raw.includes('accessToken'), false, 'accessToken must not leak');
  assert.equal(raw.includes('not-used'), false, 'stored password must not leak');
}

before(async () => {
  const [{ app }, mongooseModule, users, roleRequests, tokenModule] = await Promise.all([
    import('../src/app.js'),
    import('mongoose'),
    import('../src/features/auth/user.model.js'),
    import('../src/features/admin/role-request.model.js'),
    import('../src/features/auth/token.service.js'),
  ]);

  try {
    await mongooseModule.default.connect(mongoUri, { serverSelectionTimeoutMS: 5_000 });
  } catch (error: unknown) {
    throw new Error('Could not connect to the test MongoDB. Check that MongoDB is running and .env.test points to quizarena_test.', { cause: error });
  }

  userModule = users;
  await Promise.all([users.UserModel.init(), roleRequests.RoleRequestModel.init()]);
  await Promise.all([
    users.UserModel.deleteMany({}),
    roleRequests.RoleRequestModel.deleteMany({}),
  ]);

  const [admin, teacher, student, student2] = await users.UserModel.create([
    { name: 'Admin Test', email: 'admin@test.invalid', passwordHash: 'not-used', role: 'admin' },
    { name: 'Teacher Test', email: 'teacher@test.invalid', passwordHash: 'not-used', role: 'teacher' },
    { name: 'Student Test', email: 'student@test.invalid', passwordHash: 'not-used', role: 'student' },
    { name: 'Student Two', email: 'student2@test.invalid', passwordHash: 'not-used', role: 'student' },
  ]);

  adminId = admin.id;
  teacherId = teacher.id;
  studentId = student.id;
  student2Id = student2.id;

  [adminToken, teacherToken, studentToken, student2Token] = await Promise.all([
    tokenModule.createAccessToken(admin.id, 'admin'),
    tokenModule.createAccessToken(teacher.id, 'teacher'),
    tokenModule.createAccessToken(student.id, 'student'),
    tokenModule.createAccessToken(student2.id, 'student'),
  ]);

  server = app.listen(0);
  await new Promise<void>((resolve, reject) => {
    server.once('listening', resolve);
    server.once('error', reject);
  });
  const address = server.address();
  if (!address || typeof address === 'string') throw new Error('Could not determine test server address.');
  baseUrl = `http://127.0.0.1:${address.port}`;
});

after(async () => {
  if (server?.listening) {
    await new Promise<void>((resolve, reject) => server.close((error) => error ? reject(error) : resolve()));
  }
  const mongooseModule = await import('mongoose');
  await mongooseModule.default.disconnect();
});

test('/me reads the role from the database and exposes the last request', async (context) => {
  const me = await call<{ data: AccountData }>('/me', studentToken);
  assert.equal(me.status, 200);
  assert.equal(me.body.data.role, 'student');
  assert.equal(me.body.data.isActive, true);
  assert.equal(me.body.data.roleRequest, null);
  assertNoSecrets(me.raw);

  const created = await call<{ data: { id: string; status: RequestStatus } }>(
    '/me/role-request',
    studentToken,
    { method: 'POST', body: {} },
  );
  assert.equal(created.status, 201);
  assert.equal(created.body.data.status, 'pending');
  studentRequestId = created.body.data.id;

  const withRequest = await call<{ data: AccountData }>('/me', studentToken);
  assert.equal(withRequest.body.data.roleRequest?.id, studentRequestId);
  assert.equal(withRequest.body.data.roleRequest?.status, 'pending');

  // Le jeton dit encore "student" : seule la lecture en base doit faire foi.
  await userModule.UserModel.findByIdAndUpdate(studentId, { $set: { role: 'teacher' } });
  const afterDbChange = await call<{ data: AccountData }>('/me', studentToken);
  assert.equal(afterDbChange.body.data.role, 'teacher');
  await userModule.UserModel.findByIdAndUpdate(studentId, { $set: { role: 'student' } });
});

test('students and teachers get 403 on every /admin route', async () => {
  const protectedCalls: Array<{ path: string; method: string; body?: unknown }> = [
    { path: '/admin/role-requests', method: 'GET' },
    { path: '/admin/users', method: 'GET' },
    { path: `/admin/role-requests/${studentRequestId}/decision`, method: 'POST', body: { decision: 'approve' } },
    { path: `/admin/users/${studentId}/role`, method: 'PATCH', body: { role: 'teacher' } },
    { path: `/admin/users/${studentId}/status`, method: 'PATCH', body: { isActive: false } },
  ];

  for (const token of [studentToken, teacherToken]) {
    for (const endpoint of protectedCalls) {
      const response = await call<ErrorBody>(endpoint.path, token, { method: endpoint.method, body: endpoint.body });
      assert.equal(response.status, 403, `${endpoint.method} ${endpoint.path}`);
      assert.equal(response.body.error.code, 'FORBIDDEN');
      assertNoSecrets(response.raw);
    }
  }
});

test('admin lists requests and users without secrets', async () => {
  const requests = await call<ListResult<RoleRequestData>>(
    '/admin/role-requests?status=pending&page=1&limit=10',
    adminToken,
  );
  assert.equal(requests.status, 200);
  assert.equal(requests.body.meta.page, 1);
  assert.ok(requests.body.data.some((request) => request.id === studentRequestId && request.userId === studentId));
  const listed = requests.body.data.find((request) => request.id === studentRequestId)!;
  assert.equal(listed.userName, 'Student Test');
  assert.equal(listed.email, 'student@test.invalid');
  assert.equal(listed.status, 'pending');
  assertNoSecrets(requests.raw);

  const users = await call<ListResult<AccountData>>('/admin/users?q=Student&page=1&limit=10', adminToken);
  assert.equal(users.status, 200);
  assert.ok(users.body.data.some((user) => user.id === studentId));
  assert.ok(users.body.data.some((user) => user.id === student2Id));
  assert.equal(users.body.data.find((user) => user.id === studentId)?.isActive, true);
  assertNoSecrets(users.raw);
});

test('approval promotes immediately and a second decision is rejected with 409', async () => {
  const decision = await call<{ data: { status: RequestStatus } }>(
    `/admin/role-requests/${studentRequestId}/decision`,
    adminToken,
    { method: 'POST', body: { decision: 'approve' } },
  );
  assert.equal(decision.status, 200);
  assert.equal(decision.body.data.status, 'approved');

  const promoted = await call<{ data: AccountData }>('/me', studentToken);
  assert.equal(promoted.body.data.role, 'teacher', 'the old token must see the new role immediately');

  const twice = await call<ErrorBody>(
    `/admin/role-requests/${studentRequestId}/decision`,
    adminToken,
    { method: 'POST', body: { decision: 'reject' } },
  );
  assert.equal(twice.status, 409);
  assert.equal(twice.body.error.code, 'ROLE_REQUEST_ALREADY_DECIDED');

  const stillTeacher = await call<{ data: AccountData }>('/me', studentToken);
  assert.equal(stillTeacher.body.data.role, 'teacher', 'the second decision must have no effect');
});

test('only one pending request per student, and a rejection allows a new one', async () => {
  const first = await call<{ data: { id: string; status: RequestStatus } }>(
    '/me/role-request',
    student2Token,
    { method: 'POST', body: {} },
  );
  assert.equal(first.status, 201);

  const duplicate = await call<ErrorBody>('/me/role-request', student2Token, { method: 'POST', body: {} });
  assert.equal(duplicate.status, 409);
  assert.equal(duplicate.body.error.code, 'ROLE_REQUEST_ALREADY_PENDING');

  const rejected = await call<{ data: { status: RequestStatus } }>(
    `/admin/role-requests/${first.body.data.id}/decision`,
    adminToken,
    { method: 'POST', body: { decision: 'reject' } },
  );
  assert.equal(rejected.status, 200);
  assert.equal(rejected.body.data.status, 'rejected');

  const afterRejection = await call<{ data: AccountData }>('/me', student2Token);
  assert.equal(afterRejection.body.data.role, 'student');
  assert.equal(afterRejection.body.data.roleRequest?.status, 'rejected');

  const retry = await call<{ data: { status: RequestStatus } }>('/me/role-request', student2Token, { method: 'POST', body: {} });
  assert.equal(retry.status, 201);
  assert.equal(retry.body.data.status, 'pending');
});

test('unknown request is 404 and invalid input is 422', async () => {
  const missing = await call<ErrorBody>(
    '/admin/role-requests/000000000000000000000000/decision',
    adminToken,
    { method: 'POST', body: { decision: 'approve' } },
  );
  assert.equal(missing.status, 404);
  assert.equal(missing.body.error.code, 'ROLE_REQUEST_NOT_FOUND');

  const badDecision = await call<ErrorBody>(
    `/admin/role-requests/${studentRequestId}/decision`,
    adminToken,
    { method: 'POST', body: { decision: 'maybe' } },
  );
  assert.equal(badDecision.status, 422);
  assert.equal(badDecision.body.error.code, 'VALIDATION_ERROR');

  const badPagination = await call<ErrorBody>('/admin/users?limit=100', adminToken);
  assert.equal(badPagination.status, 422);

  const badStatus = await call<ErrorBody>(`/admin/users/${studentId}/status`, adminToken, {
    method: 'PATCH',
    body: { active: false },
  });
  assert.equal(badStatus.status, 422);
});

test('admin role can neither be granted nor modified through the API', async () => {
  for (const role of ['teacher', 'admin']) {
    const registration = await call<ErrorBody>('/auth/register', undefined, {
      method: 'POST',
      body: { name: 'Hacker', email: `hacker-${role}@test.invalid`, password: 'Password123', role },
    });
    assert.equal(registration.status, 422, `register with role=${role}`);
  }

  const self = await call<ErrorBody>(`/admin/users/${adminId}/role`, adminToken, {
    method: 'PATCH',
    body: { role: 'student' },
  });
  assert.equal(self.status, 403);
  assert.equal(self.body.error.code, 'ADMIN_IMMUTABLE');

  const selfStatus = await call<ErrorBody>(`/admin/users/${adminId}/status`, adminToken, {
    method: 'PATCH',
    body: { isActive: false },
  });
  assert.equal(selfStatus.status, 403);
  assert.equal(selfStatus.body.error.code, 'ADMIN_IMMUTABLE');

  const grant = await call<ErrorBody>(`/admin/users/${student2Id}/role`, adminToken, {
    method: 'PATCH',
    body: { role: 'admin' },
  });
  assert.equal(grant.status, 422);

  const missing = await call<ErrorBody>('/admin/users/000000000000000000000000/role', adminToken, {
    method: 'PATCH',
    body: { role: 'student' },
  });
  assert.equal(missing.status, 404);

  const patch = await call<{ data: AccountData }>(`/admin/users/${student2Id}/role`, adminToken, {
    method: 'PATCH',
    body: { role: 'teacher' },
  });
  assert.equal(patch.status, 200);
  assert.equal(patch.body.data.role, 'teacher');
  assertNoSecrets(patch.raw);
});

test('admin can deactivate and reactivate users without deleting their data', async () => {
  const bcrypt = await import('bcryptjs');
  const { createSessionForUser } = await import('../src/features/auth/session.service.js');
  await userModule.UserModel.findByIdAndUpdate(teacherId, {
    $set: { passwordHash: await bcrypt.hash('TeacherPassword123', 4) },
  });
  const session = await createSessionForUser(teacherId);

  const disabled = await call<{ data: AccountData }>(`/admin/users/${teacherId}/status`, adminToken, {
    method: 'PATCH',
    body: { isActive: false },
  });
  assert.equal(disabled.status, 200);
  assert.equal(disabled.body.data.isActive, false);

  const blockedAccess = await call<ErrorBody>('/me', teacherToken);
  assert.equal(blockedAccess.status, 403);
  assert.equal(blockedAccess.body.error.code, 'ACCOUNT_DISABLED');

  const blockedLogin = await call<ErrorBody>('/auth/login', undefined, {
    method: 'POST',
    body: { email: 'teacher@test.invalid', password: 'TeacherPassword123' },
  });
  assert.equal(blockedLogin.status, 403);
  assert.equal(blockedLogin.body.error.code, 'ACCOUNT_DISABLED');

  const blockedRefresh = await call<ErrorBody>('/auth/refresh', undefined, {
    method: 'POST',
    body: { refreshToken: session.refreshToken },
  });
  assert.equal(blockedRefresh.status, 401);
  assert.equal(blockedRefresh.body.error.code, 'INVALID_REFRESH_TOKEN');

  const reactivated = await call<{ data: AccountData }>(`/admin/users/${teacherId}/status`, adminToken, {
    method: 'PATCH',
    body: { isActive: true },
  });
  assert.equal(reactivated.status, 200);
  assert.equal(reactivated.body.data.isActive, true);

  const restoredAccess = await call<{ data: AccountData }>('/me', teacherToken);
  assert.equal(restoredAccess.status, 200);
});
