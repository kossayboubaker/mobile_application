const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { BSON } = require('mongodb');
const { config } = require('./config');
const { connect, getDb, close } = require('./db');

async function exportCollection(db, name, outDir) {
  const docs = await db.collection(name).find({}).toArray();
  const json = BSON.EJSON.stringify(docs, { relaxed: false });
  const file = path.join(outDir, `${name}.json`);
  fs.writeFileSync(file, json, 'utf8');
  const sha256 = crypto.createHash('sha256').update(json, 'utf8').digest('hex');
  return { collection: name, count: docs.length, file: path.basename(file), bytes: Buffer.byteLength(json, 'utf8'), sha256 };
}

async function run() {
  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const outDir = path.join(config.rootDir, 'backups', `phase1-${stamp}`);
  fs.mkdirSync(outDir, { recursive: true });
  await connect();
  try {
    const db = getDb();
    const collections = (await db.listCollections().toArray())
      .map((c) => c.name)
      .filter((name) => !name.startsWith('system.'))
      .sort();
    const files = [];
    for (const name of collections) {
      files.push(await exportCollection(db, name, outDir));
    }
    const manifest = {
      createdAt: new Date().toISOString(),
      database: db.databaseName,
      collectionCount: files.length,
      totalDocuments: files.reduce((sum, f) => sum + f.count, 0),
      files,
    };
    fs.writeFileSync(path.join(outDir, 'manifest.json'), JSON.stringify(manifest, null, 2), 'utf8');
    console.log(`Backup written to ${outDir}`);
    console.log(`Collections: ${manifest.collectionCount}, documents: ${manifest.totalDocuments}`);
  } finally {
    await close().catch(() => {});
  }
}

if (require.main === module) {
  run().catch((error) => {
    console.error('Backup failed:', error.message);
    process.exit(1);
  });
}

module.exports = { run };
