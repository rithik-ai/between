const test = require('node:test');
const assert = require('node:assert');
const http = require('http');
const path = require('path');
const fs = require('fs');

// Set test environment database
const testDbFile = path.join(__dirname, 'test_sanctuary.sqlite');
if (fs.existsSync(testDbFile)) {
  fs.unlinkSync(testDbFile);
}
process.env.DATABASE_FILE = testDbFile;
process.env.PORT = '4001';
process.env.NODE_ENV = 'test';

const app = require('../src/app');
const { initSchema, db } = require('../src/config/database');

let server;
let baseUrl;

const request = async (method, endpoint, body = null, token = null) => {
  const url = `${baseUrl}${endpoint}`;
  const headers = { 'Content-Type': 'application/json' };
  if (token) {
    headers['Authorization'] = `Bearer ${token}`;
  }

  const res = await fetch(url, {
    method,
    headers,
    body: body ? JSON.stringify(body) : null,
  });

  const data = await res.json().catch(() => ({}));
  return { status: res.status, data };
};

test.before(async () => {
  await initSchema();
  await new Promise((resolve) => {
    server = http.createServer(app);
    server.listen(4001, () => {
      baseUrl = 'http://localhost:4001';
      resolve();
    });
  });
});

test.after(async () => {
  await new Promise((resolve) => server.close(resolve));
  db.close();
  if (fs.existsSync(testDbFile)) {
    fs.unlinkSync(testDbFile);
  }
});

test('Between Us Complete Backend Architecture Test Suite', async (t) => {
  let user1Token;
  let user1Id;
  let user2Token;
  let user2Id;
  let memoryId;
  let journalId;
  let requestId;
  let commentId;

  await t.test('1. Health Check Endpoint', async () => {
    const res = await request('GET', '/api/health');
    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.data.status, 'online');
    assert.strictEqual(res.data.product, 'Between Us');
  });

  await t.test('2. Authentication: User 1 Registration', async () => {
    const res = await request('POST', '/api/auth/register', {
      display_name: 'Elena Rostova',
      username: 'elena_r',
      email: 'elena@example.com',
      password: 'SanctuaryPassword2026',
    });

    assert.strictEqual(res.status, 201);
    assert.ok(res.data.token);
    assert.strictEqual(res.data.user.username, 'elena_r');
    user1Token = res.data.token;
    user1Id = res.data.user.id;
  });

  await t.test('3. Authentication: Duplicate Email Prevention', async () => {
    const res = await request('POST', '/api/auth/register', {
      display_name: 'Imposter',
      username: 'elena_fake',
      email: 'elena@example.com',
      password: 'password123',
    });

    assert.strictEqual(res.status, 400);
    assert.ok(res.data.error.includes('already registered'));
  });

  await t.test('4. Authentication: User 2 Registration', async () => {
    const res = await request('POST', '/api/auth/register', {
      display_name: 'Julian Vance',
      username: 'julian_v',
      email: 'julian@example.com',
      password: 'JulianPassword2026',
    });

    assert.strictEqual(res.status, 201);
    user2Token = res.data.token;
    user2Id = res.data.user.id;
  });

  await t.test('5. Authentication: User 1 Login', async () => {
    const res = await request('POST', '/api/auth/login', {
      email: 'elena@example.com',
      password: 'SanctuaryPassword2026',
    });

    assert.strictEqual(res.status, 200);
    assert.ok(res.data.token);
    assert.strictEqual(res.data.user.id, user1Id);
  });

  await t.test('6. Authentication: User 1 Profile (/auth/me)', async () => {
    const res = await request('GET', '/api/auth/me', null, user1Token);
    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.data.user.username, 'elena_r');
  });

  await t.test('7. Memories: Create Memory with Companions Visibility', async () => {
    const res = await request(
      'POST',
      '/api/memories',
      {
        title: 'Autumn Rain in Kyoto',
        description: 'Leaves glistening on the stone steps of the temple shrine.',
        memory_date: '2026-11-13T09:00:00Z',
        location: 'Kyoto, Japan',
        visibility: 'companions',
        tags: 'travel, autumn, quietude',
      },
      user1Token
    );

    assert.strictEqual(res.status, 201);
    assert.ok(res.data.memory.id);
    assert.strictEqual(res.data.memory.title, 'Autumn Rain in Kyoto');
    memoryId = res.data.memory.id;
  });

  await t.test('8. Memories: List Memories for Owner', async () => {
    const res = await request('GET', '/api/memories', null, user1Token);
    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.data.memories.length, 1);
    assert.strictEqual(res.data.memories[0].id, memoryId);
  });

  await t.test('9. Memories: User 2 cannot see companions memory before becoming companions', async () => {
    const res = await request('GET', '/api/memories', null, user2Token);
    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.data.memories.length, 0);
  });

  await t.test('10. Journal: Create Private Journal Entry', async () => {
    const res = await request(
      'POST',
      '/api/journal',
      {
        title: 'Solitude and Reflections',
        content: 'I find that the quiet hours before dawn bring absolute clarity.',
        mood: 'Reflective',
        is_private: true,
      },
      user1Token
    );

    assert.strictEqual(res.status, 201);
    assert.strictEqual(res.data.entry.is_private, 1);
    journalId = res.data.entry.id;
  });

  await t.test('11. Journal: User 2 cannot access User 1 journal entry', async () => {
    const res = await request('GET', `/api/journal/${journalId}`, null, user2Token);
    assert.strictEqual(res.status, 404);
  });

  await t.test('12. Companions: User 2 sends request to User 1', async () => {
    const res = await request(
      'POST',
      '/api/companions/requests',
      { username: 'elena_r' },
      user2Token
    );

    assert.strictEqual(res.status, 201);
  });

  await t.test('13. Companions: User 1 sees incoming request', async () => {
    const res = await request('GET', '/api/companions/requests', null, user1Token);
    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.data.requests.length, 1);
    assert.strictEqual(res.data.requests[0].sender.username, 'julian_v');
    requestId = res.data.requests[0].id;
  });

  await t.test('14. Companions: User 1 accepts request', async () => {
    const res = await request(
      'POST',
      `/api/companions/requests/${requestId}/accept`,
      null,
      user1Token
    );

    assert.strictEqual(res.status, 200);
  });

  await t.test('15. Companions: Both users are now Companions', async () => {
    const res1 = await request('GET', '/api/companions', null, user1Token);
    assert.strictEqual(res1.status, 200);
    assert.strictEqual(res1.data.companions.length, 1);
    assert.strictEqual(res1.data.companions[0].user.username, 'julian_v');

    const res2 = await request('GET', '/api/companions', null, user2Token);
    assert.strictEqual(res2.status, 200);
    assert.strictEqual(res2.data.companions.length, 1);
    assert.strictEqual(res2.data.companions[0].user.username, 'elena_r');
  });

  await t.test('16. Memories: User 2 can now view companion shared memory', async () => {
    const res = await request('GET', '/api/memories', null, user2Token);
    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.data.memories.length, 1);
    assert.strictEqual(res.data.memories[0].id, memoryId);
  });

  await t.test('17. Social Interactions: User 2 comments on User 1 memory', async () => {
    const res = await request(
      'POST',
      `/api/memories/${memoryId}/comments`,
      { content: 'The atmosphere in this picture is breathtaking.' },
      user2Token
    );

    assert.strictEqual(res.status, 201);
    assert.ok(res.data.comment.id);
    commentId = res.data.comment.id;
  });

  await t.test('18. Social Interactions: User 2 reacts to memory', async () => {
    const res = await request(
      'POST',
      `/api/memories/${memoryId}/reactions`,
      { reaction_type: 'heart' },
      user2Token
    );

    assert.strictEqual(res.status, 201);
    assert.strictEqual(res.data.status, 'added');
  });

  await t.test('19. Notifications: User 1 received notifications for comment and reaction', async () => {
    const res = await request('GET', '/api/notifications', null, user1Token);
    assert.strictEqual(res.status, 200);
    assert.ok(res.data.notifications.length >= 2);
  });

  await t.test('20. Social Interactions: User 2 deletes own comment', async () => {
    const res = await request(
      'DELETE',
      `/api/memories/${memoryId}/comments/${commentId}`,
      null,
      user2Token
    );

    assert.strictEqual(res.status, 200);
  });
});
