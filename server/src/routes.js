const crypto = require('crypto');
const express = require('express');
const bcrypt = require('bcryptjs');
const { ObjectId } = require('mongodb');
const { getDb } = require('./db');
const { publicUser, signToken, sessionPayload, optionalAuth, requireAuth, requireRole } = require('./auth');
const { createSession, rotateSession, revokeByToken, revokeAllForUser } = require('./tokens');
const ai = require('./ai');

const router = express.Router();

function createRateLimiter({ windowMs, limit, message }) {
  const hits = new Map();
  return (req, res, next) => {
    const now = Date.now();
    if (hits.size > 5000) {
      for (const [key, stamps] of hits) {
        const fresh = stamps.filter((t) => now - t < windowMs);
        if (fresh.length) hits.set(key, fresh);
        else hits.delete(key);
      }
    }
    const key = `${req.ip || 'unknown'}:${req.baseUrl || ''}`;
    const recent = (hits.get(key) || []).filter((t) => now - t < windowMs);
    if (recent.length >= limit) {
      res.set('Retry-After', String(Math.ceil(windowMs / 1000)));
      return res.status(429).json({ error: message });
    }
    recent.push(now);
    hits.set(key, recent);
    next();
  };
}

const aiRateLimit = createRateLimiter({
  windowMs: 60_000,
  limit: 30,
  message: 'Trop de requêtes IA. Réessaye dans une minute.',
});
const loginRateLimit = createRateLimiter({
  windowMs: 60_000,
  limit: 10,
  message: 'Trop de tentatives de connexion. Réessaye dans une minute.',
});
const registerRateLimit = createRateLimiter({
  windowMs: 60 * 60_000,
  limit: 30,
  message: 'Trop de créations de compte. Réessaye plus tard.',
});
const passwordResetRateLimit = createRateLimiter({
  windowMs: 60_000,
  limit: 5,
  message: 'Trop de demandes de réinitialisation. Réessaye dans une minute.',
});
const directoryRateLimit = createRateLimiter({
  windowMs: 60_000,
  limit: 120,
  message: 'Trop de requêtes. Réessaye dans une minute.',
});
const sessionRateLimit = createRateLimiter({
  windowMs: 60_000,
  limit: 60,
  message: 'Trop de requêtes de session. Réessaye dans une minute.',
});

const OWNER_MISMATCH = (fieldName) =>
  `Accès refusé : ${fieldName} ne correspond pas à l'utilisateur authentifié.`;

function rejectForeignId(req, res, providedId, fieldName) {
  const selfId = String(req.user?.idUtilisateur || '');
  const requested = String(providedId || '').trim();
  if (requested && requested !== selfId) {
    res.status(403).json({ error: OWNER_MISMATCH(fieldName) });
    return true;
  }
  return false;
}

function escapeRegex(value) {
  return String(value).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function withId(doc) {
  if (!doc) return null;
  const { _id, passwordHash, ...rest } = doc;
  return { id: String(_id), ...rest };
}


function readMlReport() {
  try {
    const fs = require('fs');
    const path = require('path');
    const { config } = require('./config');
    const reportPath = path.join(config.dataDir, 'processed', 'ml_report.json');
    if (!fs.existsSync(reportPath)) return null;
    return JSON.parse(fs.readFileSync(reportPath, 'utf-8'));
  } catch (_error) {
    return null;
  }
}

function mlSummary() {
  const report = readMlReport();
  if (!report) return { available: false };
  return {
    available: true,
    model: report.model_selected,
    labels: report.labels,
    clips_total: report.dataset?.clips_total ?? 0,
    test_clip_accuracy: report.test_clip_level?.accuracy ?? null,
    test_clip_macro_f1: report.test_clip_level?.macro_f1 ?? null,
    test_exercise_accuracy: report.test_exercise_level?.accuracy ?? null,
    test_exercise_macro_f1: report.test_exercise_level?.macro_f1 ?? null,
  };
}

router.get('/ml/report', optionalAuth, requireAuth, requireRole('Administrator', 'Admin', 'Superuser'), (_req, res, next) => {
  try {
    const report = readMlReport();
    if (!report) {
      return res.status(404).json({ error: 'Rapport ML introuvable.' });
    }
    res.json(report);
  } catch (error) {
    next(error);
  }
});

router.get('/health', async (_req, res, next) => {
  try {
    const db = getDb();
    await db.command({ ping: 1 });
    const [exercises, foods, videos, publications, users, featureContent] = await Promise.all([
      db.collection('exercises').countDocuments(),
      db.collection('foods').countDocuments(),
      db.collection('videos').countDocuments(),
      db.collection('publications').countDocuments(),
      db.collection('users').countDocuments(),
      db.collection('feature_content').countDocuments(),
    ]);
    res.json({
      ok: true,
      dbConnected: true,
      service: 'sport-energy-mongo-api',
      database: db.databaseName,
      collections: { exercises, foods, videos, publications, users, featureContent },
      ai: {
        provider: 'openrouter',
        configured: Boolean(require('./config').config.openrouterApiKey),
        model: require('./config').config.openrouterModel,
      },
      ml: mlSummary(),
      timestamp: new Date().toISOString(),
    });
  } catch (error) {
    next(error);
  }
});

// ----------------------------- Exercises & media -----------------------------

router.get('/exercises', async (req, res, next) => {
  try {
    const db = getDb();
    const limit = Math.min(Math.max(Number(req.query.limit) || 50, 1), 200);
    const offset = Math.max(Number(req.query.offset) || 0, 0);
    const filter = {};
    if (req.query.q) {
      const regex = new RegExp(escapeRegex(req.query.q), 'i');
      filter.$or = [{ name: regex }, { name_fr: regex }, { category: regex }];
    }
    if (req.query.category) filter.category = String(req.query.category);
    if (req.query.equipment) filter.equipment = String(req.query.equipment);
    if (req.query.difficulty) filter.difficulty = String(req.query.difficulty);
    if (req.query.muscle) {
      const regex = new RegExp(escapeRegex(req.query.muscle), 'i');
      filter.$or = [
        ...(filter.$or || []),
        { primary_muscles: regex },
        { secondary_muscles: regex },
      ];
    }
    const [items, total] = await Promise.all([
      db.collection('exercises').find(filter).skip(offset).limit(limit).toArray(),
      db.collection('exercises').countDocuments(filter),
    ]);
    res.json({ items: items.map(withId), total, limit, offset });
  } catch (error) {
    next(error);
  }
});

router.get('/exercises/:id', async (req, res, next) => {
  try {
    const doc = await getDb().collection('exercises').findOne({ id: req.params.id });
    if (!doc) return res.status(404).json({ error: 'Exercice introuvable.' });
    res.json({ exercise: withId(doc) });
  } catch (error) {
    next(error);
  }
});

router.get('/videos', async (req, res, next) => {
  try {
    const limit = Math.min(Math.max(Number(req.query.limit) || 50, 1), 200);
    const offset = Math.max(Number(req.query.offset) || 0, 0);
    const filter = {};
    if (req.query.exerciseId) filter.exercise_id = String(req.query.exerciseId);
    if (req.query.split) filter.split = String(req.query.split);
    if (req.query.primary === 'true') filter.is_main = true;
    if (req.query.mapped === 'true') filter.catalog_match = true;
    const [items, total] = await Promise.all([
      getDb().collection('videos').find(filter).skip(offset).limit(limit).toArray(),
      getDb().collection('videos').countDocuments(filter),
    ]);
    res.json({ items: items.map(withId), total, limit, offset });
  } catch (error) {
    next(error);
  }
});

// ----------------------------- Feature content -----------------------------

router.get('/feature-content', async (req, res, next) => {
  try {
    const feature = String(req.query.feature || '').trim();
    if (!feature) return res.status(400).json({ error: 'Paramètre feature requis.' });
    const locale = String(req.query.locale || 'fr');
    const role = String(req.query.role || 'all').toLowerCase();
    const records = await getDb()
      .collection('feature_content')
      .find({
        feature,
        locale,
        target_role: { $in: [role, 'all'] },
        is_published: { $ne: false },
      })
      .sort({ sort_order: 1 })
      .toArray();
    res.json({
      items: records.map((record) => ({
        feature: record.feature,
        content_key: record.content_key,
        locale: record.locale,
        target_role: record.target_role,
        sort_order: record.sort_order || 0,
        payload: record.payload || {},
      })),
    });
  } catch (error) {
    next(error);
  }
});

// ----------------------------- Nutrition catalog -----------------------------

router.get('/foods', async (req, res, next) => {
  try {
    const limit = Math.min(Math.max(Number(req.query.limit) || 50, 1), 200);
    const offset = Math.max(Number(req.query.offset) || 0, 0);
    const filter = {};
    if (req.query.type) filter.type = String(req.query.type);
    if (req.query.q) {
      const regex = new RegExp(escapeRegex(req.query.q), 'i');
      filter.$or = [{ name: regex }, { description: regex }, { group: regex }];
    }
    const [items, total] = await Promise.all([
      getDb().collection('foods').find(filter).skip(offset).limit(limit).toArray(),
      getDb().collection('foods').countDocuments(filter),
    ]);
    res.json({ items: items.map(withId), total, limit, offset });
  } catch (error) {
    next(error);
  }
});

// ----------------------------- Authentication -----------------------------

const SELF_REGISTER_ROLES = new Set(['Athlete', 'Coach', 'Nutritionniste', 'Coach ', 'Nutritionist']);

router.post('/auth/register', registerRateLimit, async (req, res, next) => {
  try {
    const { nom, prenom, email, password, role, preferences, profileImage, bio } = req.body || {};
    const cleanEmail = String(email || '').trim().toLowerCase();
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(cleanEmail)) {
      return res.status(400).json({ error: 'Adresse e-mail invalide.' });
    }
    if (typeof password !== 'string' || password.length < 8) {
      return res.status(400).json({ error: 'Le mot de passe doit contenir au moins 8 caractères.' });
    }
    if (!nom || !prenom) {
      return res.status(400).json({ error: 'Nom et prénom requis.' });
    }
    let safeRole = 'Athlete';
    if (typeof role === 'string') {
      const requested = role.trim();
      if (requested.toLowerCase() === 'nutritionist') safeRole = 'Nutritionniste';
      else if (SELF_REGISTER_ROLES.has(requested)) safeRole = requested;
    }
    const db = getDb();
    const existing = await db.collection('users').findOne({ email: cleanEmail });
    if (existing) return res.status(409).json({ error: 'Un compte existe déjà avec cet e-mail.' });
    const doc = {
      idUtilisateur: crypto.randomUUID(),
      nom: String(nom).trim(),
      prenom: String(prenom).trim(),
      email: cleanEmail,
      passwordHash: await bcrypt.hash(password, 10),
      role: safeRole,
      createdAt: new Date(),
      isActive: true,
      preferences: preferences && typeof preferences === 'object' ? preferences : {},
      profileImage: profileImage || null,
      bio: bio || null,
      height: null,
      weight: null,
      age: null,
      gender: null,
    };
    await db.collection('users').insertOne(doc);
    const session = await createSession(doc);
    res.status(201).json(sessionPayload(doc, session.refreshToken));
  } catch (error) {
    next(error);
  }
});

router.post('/auth/login', loginRateLimit, async (req, res, next) => {
  try {
    const { email, password } = req.body || {};
    const cleanEmail = String(email || '').trim().toLowerCase();
    if (!cleanEmail || typeof password !== 'string') {
      return res.status(400).json({ error: 'E-mail et mot de passe requis.' });
    }
    const user = await getDb().collection('users').findOne({ email: cleanEmail });
    if (!user || !user.passwordHash) {
      return res.status(401).json({ error: 'E-mail ou mot de passe incorrect.' });
    }
    const valid = await bcrypt.compare(password, user.passwordHash);
    if (!valid) {
      return res.status(401).json({ error: 'E-mail ou mot de passe incorrect.' });
    }
    if (user.isActive === false) {
      return res.status(403).json({ error: 'Compte désactivé.' });
    }
    const session = await createSession(user);
    res.json(sessionPayload(user, session.refreshToken));
  } catch (error) {
    next(error);
  }
});

router.get('/auth/me', optionalAuth, requireAuth, (req, res) => {
  res.json({ user: publicUser(req.user) });
});

router.post('/auth/refresh', sessionRateLimit, async (req, res, next) => {
  try {
    const result = await rotateSession(req.body?.refreshToken);
    if (!result.ok) {
      return res.status(401).json({ error: 'Session expirée ou révoquée.' });
    }
    res.json(sessionPayload(result.user, result.refreshToken));
  } catch (error) {
    next(error);
  }
});

router.post('/auth/logout', sessionRateLimit, async (req, res, next) => {
  try {
    await revokeByToken(req.body?.refreshToken, 'logout');
    res.json({ ok: true });
  } catch (error) {
    next(error);
  }
});

router.post('/auth/logout-all', optionalAuth, requireAuth, sessionRateLimit, async (req, res, next) => {
  try {
    await revokeAllForUser(req.user.idUtilisateur, 'logout_all');
    res.json({ ok: true });
  } catch (error) {
    next(error);
  }
});

router.post('/auth/update-password', optionalAuth, requireAuth, async (req, res, next) => {
  try {
    const password = req.body?.password;
    if (typeof password !== 'string' || password.length < 8) {
      return res.status(400).json({ error: 'Le mot de passe doit contenir au moins 8 caractères.' });
    }
    await getDb().collection('users').updateOne(
      { idUtilisateur: req.user.idUtilisateur },
      { $set: { passwordHash: await bcrypt.hash(password, 10), updatedAt: new Date() } },
    );
    await revokeAllForUser(req.user.idUtilisateur, 'password_change');
    const session = await createSession(req.user);
    res.json({ message: 'Mot de passe mis à jour.', ...sessionPayload(req.user, session.refreshToken) });
  } catch (error) {
    next(error);
  }
});

router.post('/auth/forgot-password', passwordResetRateLimit, async (req, res, next) => {
  try {
    const cleanEmail = String(req.body?.email || '').trim().toLowerCase();
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(cleanEmail)) {
      return res.status(400).json({ error: 'Adresse e-mail invalide.' });
    }
    const db = getDb();
    const user = await db.collection('users').findOne({ email: cleanEmail });
    if (user) {
      const token = crypto.randomBytes(24).toString('hex');
      await db.collection('password_resets').insertOne({
        email: cleanEmail,
        tokenHash: crypto.createHash('sha256').update(token).digest('hex'),
        expiresAt: new Date(Date.now() + 30 * 60 * 1000),
        used: false,
      });
      // No e-mail provider is configured yet: the token is never logged or returned.
    }
    res.json({ message: 'Si cette adresse est associée à un compte, un lien de réinitialisation sera envoyé.' });
  } catch (error) {
    next(error);
  }
});

router.post('/auth/reset-password', passwordResetRateLimit, async (req, res, next) => {
  try {
    const { token, password } = req.body || {};
    if (typeof token !== 'string' || typeof password !== 'string' || password.length < 8) {
      return res.status(400).json({ error: 'Jeton et mot de passe (8 caractères minimum) requis.' });
    }
    const db = getDb();
    const tokenHash = crypto.createHash('sha256').update(token).digest('hex');
    const reset = await db.collection('password_resets').findOne({
      tokenHash,
      used: false,
      expiresAt: { $gt: new Date() },
    });
    if (!reset) return res.status(400).json({ error: 'Jeton invalide ou expiré.' });
    await db.collection('users').updateOne(
      { email: reset.email },
      { $set: { passwordHash: await bcrypt.hash(password, 10) } },
    );
    const updatedUser = await db.collection('users').findOne({ email: reset.email });
    if (updatedUser) await revokeAllForUser(updatedUser.idUtilisateur, 'password_reset');
    await db.collection('password_resets').updateOne({ _id: reset._id }, { $set: { used: true } });
    res.json({ message: 'Mot de passe mis à jour.' });
  } catch (error) {
    next(error);
  }
});

// ----------------------------- Users (admin) -----------------------------

const ADMIN_ROLES = ['Administrator', 'Admin', 'Superuser'];
const ASSIGNABLE_ROLES = [
  'Athlete',
  'Coach',
  'Nutritionniste',
  'Doctor',
  'Physiotherapist',
  'Administrator',
  'Superuser',
  'Club Manager',
  'Manager',
];

function directoryUser(doc) {
  const user = publicUser(doc);
  return {
    idUtilisateur: user.idUtilisateur,
    nom: user.nom,
    prenom: user.prenom,
    role: user.role,
    createdAt: user.createdAt,
    isActive: user.isActive,
    profileImage: user.profileImage,
    bio: user.bio,
    height: user.height,
    weight: user.weight,
    age: user.age,
    gender: user.gender,
  };
}

// Authenticated directory of professionals/athletes (no e-mail exported).
router.get('/users/directory', optionalAuth, requireAuth, directoryRateLimit, async (req, res, next) => {
  try {
    const role = String(req.query.role || '').trim();
    const filter = { isActive: { $ne: false } };
    if (role && role.toLowerCase() !== 'all') {
      filter.role = new RegExp(`^${escapeRegex(role)}$`, 'i');
    }
    const users = await getDb()
      .collection('users')
      .find(filter)
      .sort({ createdAt: -1 })
      .limit(200)
      .toArray();
    res.json({ items: users.map(directoryUser) });
  } catch (error) {
    next(error);
  }
});

router.get('/users', optionalAuth, requireAuth, requireRole('Administrator', 'Admin', 'Superuser'), async (_req, res, next) => {
  try {
    const users = await getDb().collection('users').find({}).sort({ createdAt: -1 }).limit(500).toArray();
    res.json({ items: users.map(publicUser) });
  } catch (error) {
    next(error);
  }
});

router.post('/users', optionalAuth, requireAuth, requireRole('Administrator', 'Admin', 'Superuser'), async (req, res, next) => {
  try {
    const { nom, prenom, email, password, passwordHash, role } = req.body || {};
    const cleanEmail = String(email || '').trim().toLowerCase();
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(cleanEmail)) {
      return res.status(400).json({ error: 'Adresse e-mail invalide.' });
    }
    if (!nom || !prenom) return res.status(400).json({ error: 'Nom et prénom requis.' });
    const safeRole = ASSIGNABLE_ROLES.includes(String(role || '')) ? String(role) : 'Athlete';
    let hash;
    if (typeof passwordHash === 'string' && /^\$2[aby]\$\d{2}\$/.test(passwordHash)) {
      hash = passwordHash;
    } else if (typeof password === 'string' && password.length >= 8) {
      hash = await bcrypt.hash(password, 10);
    } else {
      return res.status(400).json({ error: 'Mot de passe invalide (8 caractères minimum).' });
    }
    const db = getDb();
    const existing = await db.collection('users').findOne({ email: cleanEmail });
    if (existing) return res.status(409).json({ error: 'Un compte existe déjà avec cet e-mail.' });
    const doc = {
      idUtilisateur: crypto.randomUUID(),
      nom: String(nom).trim(),
      prenom: String(prenom).trim(),
      email: cleanEmail,
      passwordHash: hash,
      role: safeRole,
      createdAt: new Date(),
      isActive: true,
      preferences: {},
    };
    await db.collection('users').insertOne(doc);
    res.status(201).json({ user: publicUser(doc) });
  } catch (error) {
    next(error);
  }
});

router.patch('/users/:id/role', optionalAuth, requireAuth, requireRole('Administrator', 'Admin', 'Superuser'), async (req, res, next) => {
  try {
    const role = String(req.body?.role || '');
    if (!ASSIGNABLE_ROLES.includes(role)) return res.status(400).json({ error: 'Rôle invalide.' });
    const result = await getDb()
      .collection('users')
      .findOneAndUpdate(
        { idUtilisateur: req.params.id },
        { $set: { role } },
        { returnDocument: 'after' },
      );
    if (!result) return res.status(404).json({ error: 'Utilisateur introuvable.' });
    res.json({ user: publicUser(result) });
  } catch (error) {
    next(error);
  }
});

router.patch('/users/:id/status', optionalAuth, requireAuth, requireRole('Administrator', 'Admin', 'Superuser'), async (req, res, next) => {
  try {
    if (typeof req.body?.isActive !== 'boolean') {
      return res.status(400).json({ error: 'Champ isActive booléen requis.' });
    }
    const result = await getDb()
      .collection('users')
      .findOneAndUpdate(
        { idUtilisateur: req.params.id },
        { $set: { isActive: req.body.isActive } },
        { returnDocument: 'after' },
      );
    if (!result) return res.status(404).json({ error: 'Utilisateur introuvable.' });
    if (req.body.isActive === false) {
      await revokeAllForUser(req.params.id, 'account_disabled');
    }
    res.json({ user: publicUser(result) });
  } catch (error) {
    next(error);
  }
});

router.delete('/users/:id', optionalAuth, requireAuth, requireRole('Administrator', 'Admin', 'Superuser'), async (req, res, next) => {
  try {
    const target = await getDb().collection('users').findOne({ idUtilisateur: req.params.id });
    if (!target) return res.status(404).json({ error: 'Utilisateur introuvable.' });
    if (String(req.user.email || '').toLowerCase() === String(target.email || '').toLowerCase()) {
      return res.status(400).json({ error: 'Impossible de supprimer votre propre compte.' });
    }
    await getDb().collection('users').deleteOne({ idUtilisateur: req.params.id });
    await revokeAllForUser(req.params.id, 'account_deleted');
    res.json({ ok: true });
  } catch (error) {
    next(error);
  }
});

// ----------------------------- Publications (social feed) -----------------------------

async function serializePublication(db, doc, viewerId, isAdmin) {
  const commentsCount = await db
    .collection('publication_comments')
    .countDocuments({ publicationId: String(doc._id) });
  const likes = Array.isArray(doc.likes) ? doc.likes : [];
  return {
    id: String(doc._id),
    authorId: doc.authorId,
    authorName: doc.authorName || 'Sport Energy',
    authorRole: doc.authorRole || 'Athlete',
    content: doc.content,
    imageUrl: doc.imageUrl || null,
    workoutId: doc.workoutId || null,
    tags: doc.tags || [],
    likesCount: likes.length,
    likedByMe: viewerId ? likes.includes(viewerId) : false,
    commentsCount,
    createdAt: doc.createdAt instanceof Date ? doc.createdAt.toISOString() : doc.createdAt,
    canDelete: Boolean(isAdmin || (viewerId && doc.authorId === viewerId)),
  };
}

router.get('/publications', optionalAuth, async (req, res, next) => {
  try {
    const db = getDb();
    const limit = Math.min(Math.max(Number(req.query.limit) || 30, 1), 100);
    const offset = Math.max(Number(req.query.offset) || 0, 0);
    const filter = {};
    if (req.query.authorId) filter.authorId = String(req.query.authorId);
    if (req.query.q) filter.content = new RegExp(escapeRegex(req.query.q), 'i');
    const docs = await db
      .collection('publications')
      .find(filter)
      .sort({ createdAt: -1 })
      .skip(offset)
      .limit(limit)
      .toArray();
    const viewerId = req.user?.idUtilisateur || null;
    const isAdmin = req.user && ['admin', 'administrator', 'superuser'].includes(String(req.user.role).toLowerCase());
    const items = await Promise.all(docs.map((d) => serializePublication(db, d, viewerId, isAdmin)));
    const total = await db.collection('publications').countDocuments(filter);
    res.json({ items, total, limit, offset });
  } catch (error) {
    next(error);
  }
});

router.post('/publications', optionalAuth, requireAuth, async (req, res, next) => {
  try {
    const content = String(req.body?.content || '').trim();
    if (content.length < 1 || content.length > 2000) {
      return res.status(400).json({ error: 'Le contenu doit contenir entre 1 et 2000 caractères.' });
    }
    let imageUrl = req.body?.imageUrl ? String(req.body.imageUrl).trim() : null;
    if (imageUrl && !/^https:\/\//i.test(imageUrl)) {
      return res.status(400).json({ error: "L'URL de l'image doit utiliser HTTPS." });
    }
    if (imageUrl && imageUrl.length > 1000) imageUrl = imageUrl.slice(0, 1000);
    const rawTags = Array.isArray(req.body?.tags) ? req.body.tags : [];
    const tags = rawTags
      .filter((tag) => typeof tag === 'string' && tag.trim())
      .map((tag) => tag.trim().replace(/^#/, '').slice(0, 30))
      .slice(0, 5);
    const doc = {
      authorId: req.user.idUtilisateur,
      authorName: `${req.user.prenom || ''} ${req.user.nom || ''}`.trim() || req.user.email,
      authorRole: req.user.role || 'Athlete',
      content,
      imageUrl,
      workoutId: req.body?.workoutId ? String(req.body.workoutId).slice(0, 100) : null,
      tags,
      likes: [],
      createdAt: new Date(),
    };
    const result = await getDb().collection('publications').insertOne(doc);
    const created = await getDb().collection('publications').findOne({ _id: result.insertedId });
    res.status(201).json({ publication: await serializePublication(getDb(), created, req.user.idUtilisateur, false) });
  } catch (error) {
    next(error);
  }
});

router.post('/publications/:id/like', optionalAuth, requireAuth, async (req, res, next) => {
  try {
    if (!ObjectId.isValid(req.params.id)) return res.status(400).json({ error: 'Identifiant invalide.' });
    const db = getDb();
    const _id = new ObjectId(req.params.id);
    const doc = await db.collection('publications').findOne({ _id });
    if (!doc) return res.status(404).json({ error: 'Publication introuvable.' });
    const viewerId = req.user.idUtilisateur;
    const likes = Array.isArray(doc.likes) ? doc.likes : [];
    const hasLiked = likes.includes(viewerId);
    await db.collection('publications').updateOne(
      { _id },
      hasLiked ? { $pull: { likes: viewerId } } : { $addToSet: { likes: viewerId } },
    );
    res.json({ liked: !hasLiked, likesCount: hasLiked ? likes.length - 1 : likes.length + 1 });
  } catch (error) {
    next(error);
  }
});

router.get('/publications/:id/comments', async (req, res, next) => {
  try {
    if (!ObjectId.isValid(req.params.id)) return res.status(400).json({ error: 'Identifiant invalide.' });
    const comments = await getDb()
      .collection('publication_comments')
      .find({ publicationId: req.params.id })
      .sort({ createdAt: 1 })
      .limit(100)
      .toArray();
    res.json({
      items: comments.map((c) => ({
        id: String(c._id),
        authorName: c.authorName,
        authorRole: c.authorRole,
        text: c.text,
        createdAt: c.createdAt instanceof Date ? c.createdAt.toISOString() : c.createdAt,
      })),
    });
  } catch (error) {
    next(error);
  }
});

router.post('/publications/:id/comments', optionalAuth, requireAuth, async (req, res, next) => {
  try {
    if (!ObjectId.isValid(req.params.id)) return res.status(400).json({ error: 'Identifiant invalide.' });
    const text = String(req.body?.text || '').trim();
    if (text.length < 1 || text.length > 500) {
      return res.status(400).json({ error: 'Le commentaire doit contenir entre 1 et 500 caractères.' });
    }
    const db = getDb();
    const publication = await db.collection('publications').findOne({ _id: new ObjectId(req.params.id) });
    if (!publication) return res.status(404).json({ error: 'Publication introuvable.' });
    const doc = {
      publicationId: req.params.id,
      authorId: req.user.idUtilisateur,
      authorName: `${req.user.prenom || ''} ${req.user.nom || ''}`.trim() || req.user.email,
      authorRole: req.user.role || 'Athlete',
      text,
      createdAt: new Date(),
    };
    const result = await db.collection('publication_comments').insertOne(doc);
    res.status(201).json({
      comment: {
        id: String(result.insertedId),
        authorName: doc.authorName,
        authorRole: doc.authorRole,
        text: doc.text,
        createdAt: doc.createdAt.toISOString(),
      },
    });
  } catch (error) {
    next(error);
  }
});

router.delete('/publications/:id', optionalAuth, requireAuth, async (req, res, next) => {
  try {
    if (!ObjectId.isValid(req.params.id)) return res.status(400).json({ error: 'Identifiant invalide.' });
    const db = getDb();
    const doc = await db.collection('publications').findOne({ _id: new ObjectId(req.params.id) });
    if (!doc) return res.status(404).json({ error: 'Publication introuvable.' });
    const isAdmin = ['admin', 'administrator', 'superuser'].includes(String(req.user.role).toLowerCase());
    if (doc.authorId !== req.user.idUtilisateur && !isAdmin) {
      return res.status(403).json({ error: 'Suppression non autorisée.' });
    }
    await db.collection('publications').deleteOne({ _id: doc._id });
    await db.collection('publication_comments').deleteMany({ publicationId: req.params.id });
    res.json({ deleted: true });
  } catch (error) {
    next(error);
  }
});

// ----------------------------- Sessions / meals / water -----------------------------

router.post('/sessions', requireAuth, async (req, res, next) => {
  try {
    const body = req.body || {};
    const id = String(body.id || '').trim();
    const selfId = String(req.user.idUtilisateur);
    if (!id) return res.status(400).json({ error: 'id requis.' });
    if (rejectForeignId(req, res, body.athlete_id || body.athleteId, 'athlete_id')) return;
    const db = getDb();
    const existing = await db.collection('sessions').findOne({ id });
    if (existing && existing.athlete_id !== selfId) {
      return res.status(409).json({ error: 'Identifiant de séance déjà utilisé.' });
    }
    const doc = {
      id,
      athlete_id: selfId,
      workout_id: String(body.workout_id || body.workoutId || ''),
      workout_name: String(body.workout_name || body.workoutName || ''),
      completed_at: body.completed_at || body.completedAt || new Date().toISOString(),
      duration_minutes: Number(body.duration_minutes ?? body.durationMinutes ?? 0),
      rpe: body.rpe == null ? null : Number(body.rpe),
      estimated_calories: Number(body.estimated_calories ?? body.estimatedCalories ?? 0),
      synced_at: new Date(),
    };
    await db.collection('sessions').updateOne(
      { id, athlete_id: selfId },
      { $set: doc },
      { upsert: true },
    );
    res.status(201).json({ session: doc });
  } catch (error) {
    next(error);
  }
});

router.get('/sessions', requireAuth, async (req, res, next) => {
  try {
    if (rejectForeignId(req, res, req.query.athleteId || req.query.athlete_id, 'athleteId')) return;
    const athleteId = String(req.user.idUtilisateur);
    const limit = Math.min(Math.max(Number(req.query.limit) || 30, 1), 200);
    const sessions = await getDb()
      .collection('sessions')
      .find({ athlete_id: athleteId })
      .sort({ completed_at: -1 })
      .limit(limit)
      .toArray();
    res.json({ items: sessions.map(withId) });
  } catch (error) {
    next(error);
  }
});

router.post('/meals', requireAuth, async (req, res, next) => {
  try {
    const body = req.body || {};
    if (rejectForeignId(req, res, body.userId, 'userId')) return;
    const userId = String(req.user.idUtilisateur);
    const doc = {
      userId,
      analyzedAt: body.analyzedAt || new Date().toISOString(),
      source: body.source || 'manual',
      foods: body.foods || [],
      nutritionRange: body.nutritionRange || null,
      modelVersion: body.modelVersion || 'manual',
      consentRef: body.consentRef || '',
    };
    const result = await getDb().collection('meal_logs').insertOne(doc);
    res.status(201).json({ meal: { id: String(result.insertedId), ...doc } });
  } catch (error) {
    next(error);
  }
});

router.get('/meals', requireAuth, async (req, res, next) => {
  try {
    if (rejectForeignId(req, res, req.query.userId, 'userId')) return;
    const userId = String(req.user.idUtilisateur);
    const meals = await getDb()
      .collection('meal_logs')
      .find({ userId })
      .sort({ analyzedAt: -1 })
      .limit(100)
      .toArray();
    res.json({ items: meals.map(withId) });
  } catch (error) {
    next(error);
  }
});

router.post('/water', requireAuth, async (req, res, next) => {
  try {
    const body = req.body || {};
    if (rejectForeignId(req, res, body.userId, 'userId')) return;
    const userId = String(req.user.idUtilisateur);
    const date = String(body.date || '').trim();
    const glasses = Number(body.glasses);
    if (!/^\d{4}-\d{2}-\d{2}$/.test(date) || !Number.isFinite(glasses) || glasses < 0) {
      return res.status(400).json({ error: 'date YYYY-MM-DD et glasses valides requis.' });
    }
    await getDb().collection('water_tracking').updateOne(
      { userId, date },
      { $set: { userId, date, glasses, recordedAt: new Date() } },
      { upsert: true },
    );
    res.json({ userId, date, glasses });
  } catch (error) {
    next(error);
  }
});

router.get('/water', requireAuth, async (req, res, next) => {
  try {
    if (rejectForeignId(req, res, req.query.userId, 'userId')) return;
    const userId = String(req.user.idUtilisateur);
    const date = String(req.query.date || '');
    if (!date) return res.status(400).json({ error: 'date requise.' });
    const doc = await getDb().collection('water_tracking').findOne({ userId, date });
    res.json({ userId, date, glasses: doc?.glasses || 0 });
  } catch (error) {
    next(error);
  }
});

// ----------------------------- AI & nutrition proxies -----------------------------

router.post('/ai/ask', aiRateLimit, async (req, res, next) => {
  try {
    const result = await ai.askGym(getDb(), req.body?.question);
    if (result.error) return res.status(result.status || 400).json({ error: result.error });
    res.json(result);
  } catch (error) {
    next(error);
  }
});

router.post('/ai/calories', aiRateLimit, async (req, res, next) => {
  try {
    const result = await ai.calculateCalories(getDb(), req.body?.dishes);
    if (result.error) return res.status(result.status || 400).json({ error: result.error });
    res.json(result);
  } catch (error) {
    next(error);
  }
});

router.post('/ai/meal-analysis', aiRateLimit, async (req, res, next) => {
  try {
    const result = await ai.mealPhotoAnalysis({ imageDataUrl: req.body?.imageDataUrl });
    if (result.error) return res.status(result.status || 400).json({ error: result.error });
    res.json(result);
  } catch (error) {
    next(error);
  }
});

router.post('/nutrition/search', aiRateLimit, async (req, res, next) => {
  try {
    const source = String(req.body?.source || 'ciqual');
    if (source === 'openfoodfacts') {
      const result = await ai.barcodeLookup(req.body?.barcode);
      if (result.error) return res.status(result.status || 400).json({ error: result.error });
      return res.json(result);
    }
    const result = await ai.nutritionSearch(getDb(), {
      query: req.body?.query,
      source,
    });
    if (result.error) return res.status(result.status || 400).json({ error: result.error });
    res.json(result);
  } catch (error) {
    next(error);
  }
});

router.get('/nutrition/barcode/:barcode', aiRateLimit, async (req, res, next) => {
  try {
    const result = await ai.barcodeLookup(req.params.barcode);
    if (result.error) return res.status(result.status || 400).json({ error: result.error });
    res.json(result);
  } catch (error) {
    next(error);
  }
});

module.exports = router;
