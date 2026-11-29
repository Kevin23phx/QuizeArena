import assert from 'node:assert/strict';
import { after, test } from 'node:test';

process.env.NODE_ENV = 'test';
process.env.MONGODB_URI = 'mongodb://127.0.0.1:27017/quizarena_test';
process.env.JWT_ACCESS_SECRET = 'api-docs-test-secret-with-at-least-32-characters';

const { app } = await import('../src/app.js');
const server = app.listen(0);
const address = server.address();

if (!address || typeof address === 'string') {
  throw new Error('Could not determine the test server address.');
}

const baseUrl = `http://127.0.0.1:${address.port}`;

after(async () => {
  await new Promise<void>((resolve, reject) => {
    server.close((error) => {
      if (error) {
        reject(error);
      } else {
        resolve();
      }
    });
  });
});

test('serves Swagger UI and its OpenAPI document', async () => {
  const [uiResponse, specResponse] = await Promise.all([
    fetch(`${baseUrl}/api-docs/`),
    fetch(`${baseUrl}/openapi.yaml`),
  ]);

  assert.equal(uiResponse.status, 200);
  const uiHtml = await uiResponse.text();
  assert.match(uiHtml, /id="swagger-ui"/);
  assert.match(uiHtml, /swagger-ui-init\.js/);
  assert.match(uiResponse.headers.get('content-security-policy') ?? '', /script-src[^;]*'unsafe-inline'/);

  assert.equal(specResponse.status, 200);
  assert.match(specResponse.headers.get('content-type') ?? '', /application\/yaml/);
  assert.match(await specResponse.text(), /^openapi: 3\.1\.0/m);
});

test('redirects the API root to Swagger UI', async () => {
  const response = await fetch(baseUrl, { redirect: 'manual' });

  assert.equal(response.status, 302);
  assert.equal(response.headers.get('location'), '/api-docs/');
});
