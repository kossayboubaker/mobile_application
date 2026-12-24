const assert = require('assert');
const { config } = require('./config');

const BASE = process.env.API_BASE_URL || `http://localhost:${process.env.PORT || 3000}`;

async function request(method, path, { token, body } = {}) {
  const res = await fetch(`${BASE}${path}`, {
    method,
    headers: {
      ...(body ? { 'Content-Type': 'application/json' } : {}),
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  let json = null;
  try { json = JSON.parse(text); } catch (_) {}
  return { status: res.status, json, text };
}

async function main() {
  const results = [];
  const check = (name, ok, detail = '') => {
    results.push({ name, ok, detail });
    console.log(`${ok ? 'PASS' : 'FAIL'} ${name}${detail ? ` — ${detail}` : ''}`);
    if (!ok) process.exitCode = 1;
  };

  const health = await request('GET', '/api/health');
  check('health', health.status === 200 && health.json.dbConnected === true, `exercises=${health.json?.collections?.exercises}`);

  let adminToken = null;
  if (config.adminPassword) {
    const adminLogin = await request('POST', '/api/auth/login', {
      body: { email: config.adminEmail, password: config.adminPassword },
    });
    check('admin login', adminLogin.status === 200 && !!adminLogin.json?.token);
    adminToken = adminLogin.json?.token || null;
  }

  const exercises = await request('GET', '/api/exercises?limit=3&q=curl');
  check('exercises search', exercises.status === 200 && exercises.json.items.length > 0 && exercises.json.total > 0, `total=${exercises.json?.total}`);

  const first = exercises.json?.items?.[0];
  if (first) {
    const detail = await request('GET', `/api/exercises/${encodeURIComponent(first.id)}`);
    check('exercise detail', detail.status === 200 && detail.json.exercise.id === first.id);
  }

  const mlReportPublic = await request('GET', '/api/ml/report');
  check('ml report requires auth', mlReportPublic.status === 401);
  if (adminToken) {
    const mlReport = await request('GET', '/api/ml/report', { token: adminToken });
    check('ml report admin', mlReport.status === 200 && typeof mlReport.json.model_selected === 'string', `model=${mlReport.json?.model_selected}`);
  }

  const videos = await request('GET', '/api/videos?limit=5');
  check('videos list', videos.status === 200 && Array.isArray(videos.json.items), `total=${videos.json?.total}`);

  const feature = await request('GET', '/api/feature-content?feature=exercise_catalog&locale=fr&role=athlete');
  check('feature content', feature.status === 200 && feature.json.items.length > 0, `items=${feature.json?.items?.length}`);

  const foods = await request('GET', '/api/foods?q=pain&limit=3');
  check('foods search', foods.status === 200 && foods.json.items.length > 0, `total=${foods.json?.total}`);

  const ask = await request('POST', '/api/ai/ask', { body: { question: 'Comment faire un squat correctement ?' } });
  check('ai ask', ask.status === 200 && typeof ask.json.result === 'string' && ask.json.result.length > 10, `model=${ask.json?.model}`);

  const safety = await request('POST', '/api/ai/ask', { body: { question: 'J ai une douleur au genou, que faire ?' } });
  check('ai safety guardrail', safety.status === 200 && safety.json.model === 'safety-guardrail');

  const calories = await request('POST', '/api/ai/calories', { body: { dishes: [{ name: 'riz cuit', portionG: 200 }] } });
  check('ai calories', calories.status === 200 && calories.json.items?.length > 0, `model=${calories.json?.model}`);

  const nutrition = await request('POST', '/api/nutrition/search', { body: { source: 'ciqual', query: 'poulet' } });
  check('nutrition search', nutrition.status === 200 && nutrition.json.foods.length > 0, `foods=${nutrition.json?.foods?.length}`);

  const email = `smoke_${Date.now()}@example.com`;
  const register = await request('POST', '/api/auth/register', {
    body: { email, password: 'TestPass123!', nom: 'Smoke', prenom: 'Test', role: 'Athlete' },
  });
  check('auth register', register.status === 201 && !!register.json.token, register.json?.error || '');
  const token = register.json?.token;

  const login = await request('POST', '/api/auth/login', { body: { email, password: 'TestPass123!' } });
  check('auth login', login.status === 200 && !!login.json.token);

  const me = await request('GET', '/api/auth/me', { token });
  check('auth me', me.status === 200 && me.json.user.email === email);

  const pwdUpdate = await request('POST', '/api/auth/update-password', { token, body: { password: 'NewTestPass123!' } });
  check('auth update password', pwdUpdate.status === 200);
  const relogin = await request('POST', '/api/auth/login', { body: { email, password: 'NewTestPass123!' } });
  check('auth login new password', relogin.status === 200 && !!relogin.json.token);
  const loginToken = relogin.json?.token || token;

  const pub = await request('POST', '/api/publications', { token: loginToken, body: { content: 'Publication de test smoke', tags: ['test'] } });
  check('publication create', pub.status === 201 && !!pub.json.publication?.id, pub.json?.error || '');
  const pubId = pub.json?.publication?.id;

  const feed = await request('GET', '/api/publications?limit=5');
  check('publication feed', feed.status === 200 && feed.json.items.some((p) => p.id === pubId));

  if (pubId) {
    const like = await request('POST', `/api/publications/${pubId}/like`, { token: loginToken });
    check('publication like', like.status === 200 && like.json.likesCount === 1);
    const comment = await request('POST', `/api/publications/${pubId}/comments`, { token: loginToken, body: { text: 'Bravo !' } });
    check('publication comment', comment.status === 201 && comment.json.comment?.text === 'Bravo !');
    const del = await request('DELETE', `/api/publications/${pubId}`, { token: loginToken });
    check('publication delete', del.status === 200);
  }

  const sessionId = `smoke-session-${Date.now()}`;
  const session = await request('POST', '/api/sessions', {
    token,
    body: { id: sessionId, athlete_id: me.json?.user?.idUtilisateur || 'smoke-athlete', workout_id: 'ex_hammer_curls', workout_name: 'Curls marteau', duration_minutes: 12, rpe: 7, estimated_calories: 30, completed_at: new Date().toISOString() },
  });
  check('session save', session.status === 201 && session.json.session?.id === sessionId);
  const sessions = await request('GET', '/api/sessions', { token });
  check('session history', sessions.status === 200 && sessions.json.items.length >= 1);

  const meal = await request('POST', '/api/meals', { token, body: { name: 'Poulet grillé', kcal: 320, proteinG: 50, carbG: 0, fatG: 7 } });
  check('meal save', meal.status === 201 && !!meal.json.meal?.id);

  const waterDate = new Date().toISOString().slice(0, 10);
  const water = await request('POST', '/api/water', { token, body: { date: waterDate, glasses: 4 } });
  check('water save', water.status === 200 && water.json.glasses === 4);
  const waterRead = await request('GET', `/api/water?date=${waterDate}`, { token });
  check('water read', waterRead.status === 200 && waterRead.json.glasses === 4);

  const unauthorized = await request('POST', '/api/publications', { body: { content: 'no token' } });
  check('auth guard', unauthorized.status === 401);

  const directory = await request('GET', '/api/users/directory?role=Coach', { token });
  check(
    'user directory',
    directory.status === 200 &&
      Array.isArray(directory.json.items) &&
      directory.json.items.every((user) => !('email' in user)),
  );
  const adminUsersDenied = await request('GET', '/api/users', { token });
  check('admin guard on users', adminUsersDenied.status === 403);

  const smokeUserId = register.json?.user?.idUtilisateur;
  if (adminToken && smokeUserId) {
    const adminList = await request('GET', '/api/users', { token: adminToken });
    check('admin users list', adminList.status === 200 && Array.isArray(adminList.json.items));
    const cleanup = await request('DELETE', `/api/users/${smokeUserId}`, { token: adminToken });
    check('smoke user cleanup', cleanup.status === 200 && cleanup.json?.ok === true);
  }

  const failed = results.filter((r) => !r.ok).length;
  console.log(`\nSmoke tests: ${results.length - failed}/${results.length} passed`);
  if (failed) process.exit(1);
}

main().catch((err) => {
  console.error('Smoke test crashed:', err);
  process.exit(1);
});
