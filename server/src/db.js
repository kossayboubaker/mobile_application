const { MongoClient } = require('mongodb');
const { config } = require('./config');

let client = null;
let db = null;

async function connect() {
  if (db) return db;
  if (!config.mongoUri) {
    throw new Error('MONGODB_URI is not configured in server/.env');
  }
  client = new MongoClient(config.mongoUri, {
    serverSelectionTimeoutMS: 15000,
    connectTimeoutMS: 15000,
    maxPoolSize: 20,
  });
  await client.connect();
  db = client.db(config.mongoDb);
  await db.command({ ping: 1 });
  return db;
}

function getDb() {
  if (!db) throw new Error('MongoDB not connected. Call connect() first.');
  return db;
}

async function close() {
  if (client) {
    await client.close();
    client = null;
    db = null;
  }
}

async function ensureIndexes() {
  const database = getDb();
  await database.collection('users').createIndex({ email: 1 }, { unique: true });
  await database.collection('exercises').createIndex({ name: 1 });
  await database.collection('exercises').createIndex({ name_fr: 1 });
  await database.collection('exercises').createIndex({ category: 1 });
  await database.collection('exercises').createIndex({ equipment: 1 });
  await database.collection('exercises').createIndex({ difficulty: 1 });
  await database.collection('foods').createIndex({ name: 1 });
  await database.collection('foods').createIndex({ source: 1 });
  await database.collection('videos').createIndex({ exercise_id: 1 });
  await database.collection('feature_content').createIndex(
    { feature: 1, locale: 1, target_role: 1, sort_order: 1 },
    { name: 'feature_content_lookup' },
  );
  await database.collection('publications').createIndex({ createdAt: -1 });
  await database.collection('sessions').createIndex({ athlete_id: 1, completed_at: -1 });
  await database.collection('meal_logs').createIndex({ userId: 1, analyzedAt: -1 });
  await database.collection('water_tracking').createIndex({ userId: 1, date: 1 }, { unique: true });
  const refreshSessions = database.collection('refresh_sessions');
  await refreshSessions.createIndex({ tokenHash: 1 }, { unique: true });
  await refreshSessions.createIndex({ userId: 1 });
  await refreshSessions.createIndex({ familyId: 1 });
  await refreshSessions.createIndex({ expiresAt: 1 }, { expireAfterSeconds: 0 });
}

module.exports = { connect, getDb, close, ensureIndexes };
