const crypto = require('crypto');
const { config } = require('./config');
const { getDb } = require('./db');

const SESSION_COLLECTION = 'refresh_sessions';

function hashToken(token) {
  return crypto.createHash('sha256').update(token).digest('hex');
}

function generateRefreshToken() {
  return crypto.randomBytes(48).toString('base64url');
}

async function createSession(user, { familyId } = {}) {
  const raw = generateRefreshToken();
  const tokenHash = hashToken(raw);
  const now = new Date();
  const doc = {
    userId: String(user.idUtilisateur || user._id),
    tokenHash,
    familyId: familyId || crypto.randomUUID(),
    createdAt: now,
    expiresAt: new Date(now.getTime() + config.refreshTokenTtlDays * 24 * 60 * 60 * 1000),
    rotatedAt: null,
    revokedAt: null,
    revokedReason: null,
  };
  await getDb().collection(SESSION_COLLECTION).insertOne(doc);
  return { refreshToken: raw, tokenHash, doc };
}

async function revokeFamily(familyId, reason) {
  await getDb().collection(SESSION_COLLECTION).updateMany(
    { familyId, revokedAt: null },
    { $set: { revokedAt: new Date(), revokedReason: reason } },
  );
}

async function revokeAllForUser(userId, reason = 'logout_all') {
  if (!userId) return;
  await getDb().collection(SESSION_COLLECTION).updateMany(
    { userId: String(userId), revokedAt: null },
    { $set: { revokedAt: new Date(), revokedReason: reason } },
  );
}

async function revokeByToken(rawToken, reason = 'logout') {
  if (typeof rawToken !== 'string' || !rawToken.trim()) return false;
  const result = await getDb().collection(SESSION_COLLECTION).updateOne(
    { tokenHash: hashToken(rawToken.trim()), revokedAt: null },
    { $set: { revokedAt: new Date(), revokedReason: reason } },
  );
  return result.modifiedCount > 0;
}

// Renouvelle un jeton de rafraîchissement avec rotation et détection de réutilisation.
async function rotateSession(rawToken) {
  if (typeof rawToken !== 'string' || !rawToken.trim()) return { ok: false };
  const col = getDb().collection(SESSION_COLLECTION);
  const current = await col.findOne({ tokenHash: hashToken(rawToken.trim()) });
  if (!current || current.revokedAt) return { ok: false };
  if (current.rotatedAt) {
    await revokeFamily(current.familyId, 'reuse_detected');
    return { ok: false, reused: true };
  }
  const now = new Date();
  if (!(current.expiresAt instanceof Date) || current.expiresAt <= now) {
    await col.updateOne({ _id: current._id }, { $set: { revokedAt: now, revokedReason: 'expired' } });
    return { ok: false };
  }
  const claimed = await col.findOneAndUpdate(
    { _id: current._id, rotatedAt: null, revokedAt: null },
    { $set: { rotatedAt: now } },
    { returnDocument: 'after' },
  );
  if (!claimed) {
    await revokeFamily(current.familyId, 'reuse_detected');
    return { ok: false, reused: true };
  }
  const user = await getDb().collection('users').findOne({ idUtilisateur: current.userId });
  if (!user || user.isActive === false) {
    await revokeAllForUser(current.userId, 'account_inactive');
    return { ok: false };
  }
  const next = await createSession(user, { familyId: current.familyId });
  await col.updateOne({ _id: current._id }, { $set: { replacedByHash: next.tokenHash } });
  return { ok: true, user, refreshToken: next.refreshToken };
}

module.exports = {
  hashToken,
  createSession,
  rotateSession,
  revokeByToken,
  revokeAllForUser,
};
