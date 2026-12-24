const jwt = require('jsonwebtoken');
const { config } = require('./config');
const { getDb } = require('./db');

function publicUser(doc) {
  if (!doc) return null;
  return {
    idUtilisateur: doc.idUtilisateur || String(doc._id),
    nom: doc.nom || '',
    prenom: doc.prenom || '',
    email: doc.email || '',
    role: doc.role || 'Athlete',
    createdAt: doc.createdAt instanceof Date ? doc.createdAt.toISOString() : doc.createdAt,
    isActive: doc.isActive !== false,
    preferences: doc.preferences || {},
    profileImage: doc.profileImage || null,
    bio: doc.bio || null,
    height: doc.height ?? null,
    weight: doc.weight ?? null,
    age: doc.age ?? null,
    gender: doc.gender ?? null,
  };
}

function signToken(user) {
  return jwt.sign(
    {
      sub: user.idUtilisateur || String(user._id),
      email: user.email,
      role: user.role || 'Athlete',
    },
    config.jwtSecret,
    { expiresIn: config.jwtExpiresIn },
  );
}

function sessionPayload(user, refreshToken) {
  const token = signToken(user);
  const decoded = jwt.decode(token) || {};
  const expiresIn =
    typeof decoded.exp === 'number' && typeof decoded.iat === 'number'
      ? decoded.exp - decoded.iat
      : null;
  return { token, refreshToken, expiresIn, user: publicUser(user) };
}

function readToken(req) {
  const header = req.headers.authorization || '';
  if (!header.startsWith('Bearer ')) return null;
  const token = header.slice(7).trim();
  if (!token) return null;
  try {
    return jwt.verify(token, config.jwtSecret);
  } catch (_) {
    return null;
  }
}

async function optionalAuth(req, _res, next) {
  const payload = readToken(req);
  if (payload && payload.sub) {
    try {
      const user = await getDb()
        .collection('users')
        .findOne({ idUtilisateur: payload.sub });
      req.user = user && user.isActive !== false ? user : null;
    } catch (_) {
      req.user = null;
    }
  }
  next();
}

function requireAuth(req, res, next) {
  if (!req.user) {
    return res.status(401).json({ error: 'Authentification requise.' });
  }
  next();
}

function requireRole(...roles) {
  const allowed = roles.map((r) => r.toLowerCase());
  return (req, res, next) => {
    if (!req.user) {
      return res.status(401).json({ error: 'Authentification requise.' });
    }
    const role = String(req.user.role || '').toLowerCase();
    if (!allowed.includes(role) && role !== 'admin' && role !== 'administrator' && role !== 'superuser') {
      return res.status(403).json({ error: 'Accès refusé pour ce rôle.' });
    }
    next();
  };
}

module.exports = { publicUser, signToken, sessionPayload, optionalAuth, requireAuth, requireRole };
