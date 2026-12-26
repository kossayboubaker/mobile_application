'use strict';

// Test réel (sans base de données) du contrat de payload catalogue consommé par
// l'application Flutter : les exercices câblés à une vidéo locale doivent
// produire un champ `localVideo` = URL locale servie par Express, et ce champ
// doit se décoder vers un fichier réellement présent dans fitness_gym_works/.
//
// Exécution : node src/catalog_payload_test.js  (npm run payload:test)

const assert = require('assert');
const fs = require('fs');
const path = require('path');
const { catalogPayload, exerciseLocalVideo } = require('./catalog_payload');

const ROOT = path.resolve(__dirname, '..', '..');
const URL_PREFIX = '/media/videos/';

function readJson(rel) {
  return JSON.parse(fs.readFileSync(path.join(ROOT, rel), 'utf8'));
}

const checks = [];
function check(name, fn) {
  try {
    fn();
    checks.push({ name, ok: true });
    console.log(`PASS ${name}`);
  } catch (error) {
    checks.push({ name, ok: false, error: error.message });
    console.log(`FAIL ${name} — ${error.message}`);
    process.exitCode = 1;
  }
}

const mapping = readJson('data/processed/local_video_mapping.json');
const catalog = readJson('data/processed/exercise_catalog.json');
const byId = new Map(catalog.map((doc) => [doc.id, doc]));

check('mapping non vide', () => {
  assert.ok(Array.isArray(mapping.items) && mapping.items.length > 0);
});

check('exerciseLocalVideo expose path et file', () => {
  const item = mapping.items[0];
  const doc = exerciseLocalVideo(item);
  assert.strictEqual(doc.path, item.url);
  assert.strictEqual(doc.file, item.file);
  assert.ok(doc.path.startsWith(URL_PREFIX));
});

check('chaque URL locale se décode vers un fichier existant', () => {
  for (const item of mapping.items) {
    const segment = item.url.slice(URL_PREFIX.length);
    const decoded = decodeURIComponent(segment);
    const expected = path.basename(item.file);
    assert.strictEqual(decoded, expected, `${decoded} != ${expected}`);
    assert.ok(fs.existsSync(path.join(ROOT, item.file)), `absent: ${item.file}`);
  }
});

check('catalogue : les payloads câblés contiennent localVideo', () => {
  let mapped = 0;
  for (const item of mapping.items) {
    const record = byId.get(item.exercise_id);
    assert.ok(record, `exercice absent du catalogue: ${item.exercise_id}`);
    const payload = catalogPayload(record, {
      url: item.url,
      attribution: 'x',
      author: 'SPORT ENERGY',
      sha256: item.sha256,
      durationSeconds: item.duration_seconds,
    });
    assert.ok(typeof payload.localVideo === 'string');
    assert.ok(payload.localVideo.startsWith('/media/'), payload.localVideo);
    // Le parseur Dart concatène baseUrl avec les chemins commençant par /media/.
    assert.strictEqual(payload.localVideo, item.url);
    mapped += 1;
  }
  assert.ok(mapped >= 1);
});

check('catalogue : un exercice non câblé ne fabrique pas de localVideo', () => {
  const id = mapping.items[0].exercise_id;
  const other = catalog.find((doc) => doc.id !== id);
  const payload = catalogPayload(other, null);
  assert.ok(!('localVideo' in payload));
});

check('repli distant conservé pour les exercices sans vidéo locale', () => {
  const withVideo = catalog.find((doc) => doc.video && doc.video.url);
  if (withVideo) {
    const payload = catalogPayload(withVideo, null);
    assert.ok(payload.video && payload.video.url);
  }
});

console.log(`\n${checks.filter((c) => c.ok).length}/${checks.length} vérifications réussies.`);
