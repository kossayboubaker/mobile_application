const crypto = require('crypto');
const { config } = require('./config');
const { connect, getDb, close } = require('./db');

const BASE = `http://127.0.0.1:${config.port}`;
const PREFIX = `rt-test-${crypto.randomBytes(4).toString('hex')}`;
let passed = 0;
let failed = 0;

function check(label, condition, detail = '') {
  if (condition) {
    passed += 1;
    console.log(`PASS  ${label}`);
  } else {
    failed += 1;
    console.log(`FAIL  ${label}${detail ? ` — ${detail}` : ''}`);
  }
}

async function request(method, route, { token, body } = {}) {
  const headers = { Accept: 'application/json' };
  if (body !== undefined) headers['Content-Type'] = 'application/json';
  if (token) headers.Authorization = `Bearer ${token}`;
  const response = await fetch(`${BASE}${route}`, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  let json = null;
  try {
    json = await response.json();
  } catch (_) {
    json = null;
  }
  return { status: response.status, json };
}

const login = (email, password) =>
  request('POST', '/api/auth/login', { body: { email, password } });
const refresh = (refreshToken) =>
  request('POST', '/api/auth/refresh', { body: { refreshToken } });
const sha256 = (value) => crypto.createHash('sha256').update(value).digest('hex');

async function main() {
  await connect();
  const db = getDb();
  const admin = await login(config.adminEmail, config.adminPassword);
  check('admin login', admin.status === 200 && Boolean(admin.json?.token), `status=${admin.status}`);
  if (admin.status !== 200) throw new Error('Admin login failed');
  const adminToken = admin.json.token;

  const email = `${PREFIX}@sportenergy.test`;
  const password = `Test-${crypto.randomBytes(6).toString('hex')}`;
  const newPassword = `Test-${crypto.randomBytes(6).toString('hex')}`;
  const created = await request('POST', '/api/users', {
    token: adminToken,
    body: { nom: 'Refresh', prenom: 'Test', email, password, role: 'Athlete' },
  });
  check('create temp user', created.status === 201, `status=${created.status}`);
  const userId = created.json?.user?.idUtilisateur;
  if (!userId) throw new Error('Temp user not created');

  try {
    // --- Login #1: paire de jetons, TTL, stockage haché ---
    const s1 = await login(email, password);
    check('login returns access + refresh tokens', s1.status === 200 && Boolean(s1.json?.token) && Boolean(s1.json?.refreshToken));
    check('access token lifetime short (<= 900s)', s1.json?.expiresIn > 0 && s1.json?.expiresIn <= 900, `expiresIn=${s1.json?.expiresIn}`);
    const sessions = await db.collection('refresh_sessions').find({ userId }).toArray();
    const firstDoc = sessions.find((d) => d.tokenHash === sha256(s1.json.refreshToken));
    check('refresh token stored hashed (SHA-256)', Boolean(firstDoc));
    check('raw refresh token never stored in DB', !JSON.stringify(sessions).includes(s1.json.refreshToken));
    const ttlDays = (firstDoc.expiresAt.getTime() - firstDoc.createdAt.getTime()) / 86400000;
    check('refresh session expiry ~ configured TTL', Math.abs(ttlDays - config.refreshTokenTtlDays) < 0.01, `days=${ttlDays.toFixed(3)}`);

    const me1 = await request('GET', '/api/auth/me', { token: s1.json.token });
    check('GET /auth/me with access token', me1.status === 200 && me1.json?.user?.email === email);

    // --- Rotation ---
    const r1 = await refresh(s1.json.refreshToken);
    check('refresh rotates tokens', r1.status === 200 && Boolean(r1.json?.token) && Boolean(r1.json?.refreshToken));
    check('new refresh token differs from previous', r1.json?.refreshToken !== s1.json.refreshToken);
    const me2 = await request('GET', '/api/auth/me', { token: r1.json.token });
    check('new access token valid', me2.status === 200);
    const rotatedDoc = await db.collection('refresh_sessions').findOne({ tokenHash: sha256(s1.json.refreshToken) });
    check('old session marked rotated with replacement hash', Boolean(rotatedDoc?.rotatedAt) && rotatedDoc?.replacedByHash === sha256(r1.json.refreshToken));

    // --- Détection de réutilisation ---
    const reuse = await refresh(s1.json.refreshToken);
    check('reused old refresh token rejected (401)', reuse.status === 401, `status=${reuse.status}`);
    const afterReuse = await refresh(r1.json.refreshToken);
    check('family revoked after reuse detection (new token rejected)', afterReuse.status === 401, `status=${afterReuse.status}`);
    const familyDocs = await db.collection('refresh_sessions').find({ userId }).toArray();
    check('all family sessions revoked', familyDocs.every((d) => d.revokedAt instanceof Date));
    check('reuse reason recorded', familyDocs.some((d) => d.revokedReason === 'reuse_detected'));

    // --- Login #2: logout simple ---
    const s2 = await login(email, password);
    const out = await request('POST', '/api/auth/logout', { body: { refreshToken: s2.json.refreshToken } });
    check('logout returns ok', out.status === 200 && out.json?.ok === true);
    const afterLogout = await refresh(s2.json.refreshToken);
    check('refresh after logout rejected (401)', afterLogout.status === 401, `status=${afterLogout.status}`);

    // --- Login #3 & #4: logout-all (tous les appareils) ---
    const d1 = await login(email, password);
    const d2 = await login(email, password);
    const outAll = await request('POST', '/api/auth/logout-all', { token: d1.json.token, body: {} });
    check('logout-all returns ok', outAll.status === 200 && outAll.json?.ok === true);
    const d1r = await refresh(d1.json.refreshToken);
    const d2r = await refresh(d2.json.refreshToken);
    check('device 1 session revoked by logout-all', d1r.status === 401, `status=${d1r.status}`);
    check('device 2 session revoked by logout-all', d2r.status === 401, `status=${d2r.status}`);

    // --- Login #5: compte désactivé ---
    const s5 = await login(email, password);
    const disabled = await request('PATCH', `/api/users/${userId}/status`, {
      token: adminToken,
      body: { isActive: false },
    });
    check('admin disables user', disabled.status === 200 && disabled.json?.user?.isActive === false);
    const disabledRefresh = await refresh(s5.json.refreshToken);
    check('refresh rejected for disabled account (401)', disabledRefresh.status === 401, `status=${disabledRefresh.status}`);
    const enabled = await request('PATCH', `/api/users/${userId}/status`, {
      token: adminToken,
      body: { isActive: true },
    });
    check('admin re-enables user', enabled.status === 200);

    // --- Login #6: changement de mot de passe ---
    const s6 = await login(email, password);
    const changed = await request('POST', '/api/auth/update-password', {
      token: s6.json.token,
      body: { password: newPassword },
    });
    check('update-password returns fresh token pair', changed.status === 200 && Boolean(changed.json?.token) && Boolean(changed.json?.refreshToken));
    const oldAfterChange = await refresh(s6.json.refreshToken);
    check('prior refresh token revoked after password change', oldAfterChange.status === 401, `status=${oldAfterChange.status}`);
    const freshAfterChange = await refresh(changed.json.refreshToken);
    check('fresh refresh token works after password change', freshAfterChange.status === 200);

    // --- Login #7: nouveau mot de passe ---
    const s7 = await login(email, newPassword);
    check('login with new password works', s7.status === 200 && Boolean(s7.json?.refreshToken));

    // --- Requêtes invalides ---
    const empty = await refresh('');
    const garbage = await refresh('not-a-real-token');
    const badLogout = await request('POST', '/api/auth/logout', { body: { refreshToken: 'unknown' } });
    check('empty/garbage refresh rejected (401)', empty.status === 401 && garbage.status === 401);
    check('logout with unknown token stays idempotent (200)', badLogout.status === 200 && badLogout.json?.ok === true);
  } finally {
    await db.collection('refresh_sessions').deleteMany({ userId });
    await db.collection('users').deleteOne({ idUtilisateur: userId });
    await db.collection('password_resets').deleteMany({ email });
    console.log('Cleanup: temp user, refresh sessions and reset tokens removed.');
    await close();
  }

  console.log(`\nRefresh token tests: ${passed} passed, ${failed} failed`);
  process.exit(failed === 0 ? 0 : 1);
}

main().catch((error) => {
  console.error('Refresh test error:', error && error.message ? error.message : error);
  process.exit(1);
});
