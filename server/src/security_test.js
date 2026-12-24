const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { config } = require('./config');
const { connect, getDb, close } = require('./db');

const BASE = `http://127.0.0.1:${config.port}`;
const PREFIX = `sec-test-${crypto.randomBytes(4).toString('hex')}`;
let passed = 0;
let failed = 0;
const createdUserIds = [];

function check(label, condition, detail = '') {
  if (condition) {
    passed += 1;
    console.log(`PASS  ${label}`);
  } else {
    failed += 1;
    console.log(`FAIL  ${label}${detail ? ` — ${detail}` : ''}`);
  }
}

async function request(method, route, { token, body, headers = {} } = {}) {
  const finalHeaders = { Accept: 'application/json', ...headers };
  if (body !== undefined) finalHeaders['Content-Type'] = 'application/json';
  if (token) finalHeaders.Authorization = `Bearer ${token}`;
  const response = await fetch(`${BASE}${route}`, {
    method,
    headers: finalHeaders,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  let json = null;
  try {
    json = await response.json();
  } catch (_) {
    json = null;
  }
  return { status: response.status, json, headers: response.headers };
}

async function login(email, password) {
  const res = await request('POST', '/api/auth/login', { body: { email, password } });
  return res;
}

async function main() {
  await connect();
  const admin = await login(config.adminEmail, config.adminPassword);
  check('admin login', admin.status === 200 && Boolean(admin.json?.token), `status=${admin.status}`);
  if (admin.status !== 200) throw new Error('Admin login failed, cannot run security tests');
  const adminToken = admin.json.token;

  const emailA = `${PREFIX}-a@sportenergy.test`;
  const emailB = `${PREFIX}-b@sportenergy.test`;
  const password = `Test-${crypto.randomBytes(6).toString('hex')}`;
  for (const [email, nom] of [[emailA, 'A'], [emailB, 'B']]) {
    const created = await request('POST', '/api/users', {
      token: adminToken,
      body: { nom, prenom: 'Security', email, password, role: 'Athlete' },
    });
    check(`create temp user ${nom}`, created.status === 201, `status=${created.status}`);
    if (created.json?.user?.idUtilisateur) createdUserIds.push(created.json.user.idUtilisateur);
  }

  const loginA = await login(emailA, password);
  const loginB = await login(emailB, password);
  check('temp user A login', loginA.status === 200 && Boolean(loginA.json?.token));
  check('temp user B login', loginB.status === 200 && Boolean(loginB.json?.token));
  const tokenA = loginA.json.token;
  const tokenB = loginB.json.token;
  const userA = loginA.json.user;
  const userB = loginB.json.user;

  // --- Authentication required on health-related endpoints (IDOR P0) ---
  const unauthSessions = await request('GET', '/api/sessions');
  check('GET /api/sessions without auth -> 401', unauthSessions.status === 401, `status=${unauthSessions.status}`);
  const unauthMealsPost = await request('POST', '/api/meals', { body: { userId: userB.idUtilisateur, foods: [] } });
  check('POST /api/meals without auth -> 401', unauthMealsPost.status === 401, `status=${unauthMealsPost.status}`);
  const unauthMealsGet = await request('GET', `/api/meals?userId=${userB.idUtilisateur}`);
  check('GET /api/meals without auth -> 401', unauthMealsGet.status === 401, `status=${unauthMealsGet.status}`);
  const unauthWaterPost = await request('POST', '/api/water', { body: { userId: userB.idUtilisateur, date: '2026-12-24', glasses: 99 } });
  check('POST /api/water without auth -> 401', unauthWaterPost.status === 401, `status=${unauthWaterPost.status}`);
  const unauthWaterGet = await request('GET', `/api/water?userId=${userB.idUtilisateur}&date=2026-12-24`);
  check('GET /api/water without auth -> 401', unauthWaterGet.status === 401, `status=${unauthWaterGet.status}`);

  // --- Water ownership ---
  const waterOwn = await request('POST', '/api/water', {
    token: tokenA,
    body: { date: '2026-12-24', glasses: 6 },
  });
  check('POST /api/water own (no userId) -> 200, forced to self', waterOwn.status === 200 && waterOwn.json?.userId === userA.idUtilisateur, `status=${waterOwn.status}`);
  const waterForeignPost = await request('POST', '/api/water', {
    token: tokenA,
    body: { userId: userB.idUtilisateur, date: '2026-12-24', glasses: 99 },
  });
  check('POST /api/water for other user -> 403', waterForeignPost.status === 403, `status=${waterForeignPost.status}`);
  const waterForeignGet = await request('GET', `/api/water?userId=${userB.idUtilisateur}&date=2026-12-24`, { token: tokenA });
  check('GET /api/water for other user -> 403', waterForeignGet.status === 403, `status=${waterForeignGet.status}`);
  const waterOwnGet = await request('GET', '/api/water?date=2026-12-24', { token: tokenA });
  check('GET /api/water own -> 200 glasses=6', waterOwnGet.status === 200 && waterOwnGet.json?.glasses === 6, `status=${waterOwnGet.status}`);

  // --- Sessions ownership ---
  const sessionId = `${PREFIX}-session-1`;
  const sessionForeignPost = await request('POST', '/api/sessions', {
    token: tokenA,
    body: { id: sessionId, athlete_id: userB.idUtilisateur, workout_name: 'Hack' },
  });
  check('POST /api/sessions for other athlete -> 403', sessionForeignPost.status === 403, `status=${sessionForeignPost.status}`);
  const sessionOwnPost = await request('POST', '/api/sessions', {
    token: tokenA,
    body: { id: sessionId, athleteId: userA.idUtilisateur, workout_name: 'Security test', duration_minutes: 10 },
  });
  check('POST /api/sessions own -> 201', sessionOwnPost.status === 201 && sessionOwnPost.json?.session?.athlete_id === userA.idUtilisateur, `status=${sessionOwnPost.status}`);
  const sessionForeignGet = await request('GET', `/api/sessions?athleteId=${userB.idUtilisateur}`, { token: tokenA });
  check('GET /api/sessions for other athlete -> 403', sessionForeignGet.status === 403, `status=${sessionForeignGet.status}`);
  const sessionOwnGet = await request('GET', `/api/sessions?athleteId=${userA.idUtilisateur}`, { token: tokenA });
  check('GET /api/sessions own -> 200 contains session', sessionOwnGet.status === 200 && Array.isArray(sessionOwnGet.json?.items) && sessionOwnGet.json.items.some((s) => s.id === sessionId), `status=${sessionOwnGet.status}`);
  const sessionHijack = await request('POST', '/api/sessions', {
    token: tokenB,
    body: { id: sessionId, workout_name: 'Hijack' },
  });
  check('POST /api/sessions same id as other user -> 409', sessionHijack.status === 409, `status=${sessionHijack.status}`);

  // --- Meals ownership ---
  const mealForeignPost = await request('POST', '/api/meals', {
    token: tokenA,
    body: { userId: userB.idUtilisateur, foods: [{ name: 'x' }] },
  });
  check('POST /api/meals for other user -> 403', mealForeignPost.status === 403, `status=${mealForeignPost.status}`);
  const mealOwnPost = await request('POST', '/api/meals', {
    token: tokenA,
    body: { foods: [{ name: 'Security test meal' }], source: 'manual' },
  });
  check('POST /api/meals own -> 201 forced to self', mealOwnPost.status === 201 && mealOwnPost.json?.meal?.userId === userA.idUtilisateur, `status=${mealOwnPost.status}`);
  const mealForeignGet = await request('GET', `/api/meals?userId=${userB.idUtilisateur}`, { token: tokenA });
  check('GET /api/meals for other user -> 403', mealForeignGet.status === 403, `status=${mealForeignGet.status}`);
  const mealOwnGet = await request('GET', '/api/meals', { token: tokenA });
  check('GET /api/meals own -> 200', mealOwnGet.status === 200 && Array.isArray(mealOwnGet.json?.items), `status=${mealOwnGet.status}`);

  // --- ML artifacts protection ---
  const mlPublic = await request('GET', '/api/ml/report');
  check('GET /api/ml/report without auth -> 401', mlPublic.status === 401, `status=${mlPublic.status}`);
  const mlAthlete = await request('GET', '/api/ml/report', { token: tokenA });
  check('GET /api/ml/report as athlete -> 403', mlAthlete.status === 403, `status=${mlAthlete.status}`);
  const mlAdmin = await request('GET', '/api/ml/report', { token: adminToken });
  check('GET /api/ml/report as admin -> 200', mlAdmin.status === 200, `status=${mlAdmin.status}`);
  const processedPublic = await request('GET', '/media/processed/ml_report.json');
  check('/media/processed no longer publicly served -> 404', processedPublic.status === 404, `status=${processedPublic.status}`);
  const videoDir = config.videoDir;
  const firstVideo = fs.existsSync(videoDir) ? fs.readdirSync(videoDir).find((f) => f.endsWith('.mp4')) : null;
  if (firstVideo) {
    const videoRes = await request('GET', `/media/videos/${firstVideo}`);
    check('/media/videos still served -> 200', videoRes.status === 200, `status=${videoRes.status}`);
  }

  // --- CORS and security headers ---
  const evilOrigin = await request('GET', '/api/health', { headers: { Origin: 'https://evil.example' } });
  check('CORS rejects unknown origin (no ACAO header)', !evilOrigin.headers.get('access-control-allow-origin'), `acao=${evilOrigin.headers.get('access-control-allow-origin')}`);
  const mobileNoOrigin = await request('GET', '/api/health');
  check('API reachable without Origin (mobile client)', mobileNoOrigin.status === 200, `status=${mobileNoOrigin.status}`);
  check('X-Content-Type-Options nosniff present', mobileNoOrigin.headers.get('x-content-type-options') === 'nosniff');
  check('X-Powered-By removed', !mobileNoOrigin.headers.get('x-powered-by'));

  // --- Disabled account token is rejected ---
  const disableB = await request('PATCH', `/api/users/${userB.idUtilisateur}/status`, {
    token: adminToken,
    body: { isActive: false },
  });
  check('admin disables temp user B', disableB.status === 200);
  const meB = await request('GET', '/api/auth/me', { token: tokenB });
  check('disabled user token rejected -> 401', meB.status === 401, `status=${meB.status}`);

  // --- Password reset response has no token and no log line ---
  const forgot = await request('POST', '/api/auth/forgot-password', { body: { email: emailA } });
  check('forgot-password generic response -> 200', forgot.status === 200 && typeof forgot.json?.message === 'string');
  const outputFile = process.env.SERVER_LOG_FILE || '';
  if (outputFile && fs.existsSync(outputFile)) {
    const logs = fs.readFileSync(outputFile, 'utf8');
    check('reset token not logged', !/Password reset token/i.test(logs) && !/\[dev\]/i.test(logs));
  }

  // --- Cleanup test data ---
  const db = getDb();
  await db.collection('sessions').deleteMany({ id: sessionId });
  await db.collection('meal_logs').deleteMany({ userId: { $in: createdUserIds } });
  await db.collection('water_tracking').deleteMany({ userId: { $in: createdUserIds } });
  await db.collection('password_resets').deleteMany({ email: emailA });
  for (const id of createdUserIds) {
    await db.collection('users').deleteOne({ idUtilisateur: id });
  }
  console.log('Cleanup: temp users and test records removed.');

  // --- Rate limiting (last: blocks localhost login for a minute) ---
  let got429 = false;
  for (let i = 0; i < 12; i += 1) {
    const res = await request('POST', '/api/auth/login', { body: { email: `${PREFIX}@rate.test`, password: 'wrong-password' } });
    if (res.status === 429) {
      got429 = true;
      check(`login rate limit triggers after ${i} attempts`, res.headers.get('retry-after') !== null);
      break;
    }
  }
  check('login rate limit returns 429', got429);

  await close();
  console.log(`\nSecurity tests: ${passed} passed, ${failed} failed`);
  process.exit(failed > 0 ? 1 : 0);
}

main().catch(async (error) => {
  console.error('Security test crashed:', error.message);
  await close().catch(() => {});
  process.exit(1);
});
