const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const { config, validateConfig } = require('./config');
const { connect, close, ensureIndexes } = require('./db');
const { optionalAuth } = require('./auth');
const apiRouter = require('./routes');

function corsOrigin(origin, callback) {
  if (!origin) return callback(null, true);
  if (config.corsOrigins.includes(origin)) return callback(null, true);
  return callback(null, false);
}

function requireHttps(req, res, next) {
  const forwarded = String(req.headers['x-forwarded-proto'] || '').split(',')[0].trim();
  if (req.secure || forwarded === 'https') return next();
  return res.status(403).json({ error: 'HTTPS requis en production.' });
}

function createApp() {
  validateConfig();
  const app = express();
  app.disable('x-powered-by');
  app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));
  app.use(
    cors({
      origin: corsOrigin,
      methods: ['GET', 'POST', 'PATCH', 'DELETE', 'OPTIONS'],
      allowedHeaders: ['Content-Type', 'Authorization'],
    }),
  );
  if (config.isProduction) {
    app.set('trust proxy', 1);
    app.use(requireHttps);
  }
  app.use(express.json({ limit: '8mb' }));
  // Les médias locaux réels sont versionnés dans fitness_gym_works/ (le dossier
  // data/raw/videos est gitignoré et peut être vide). On sert d'abord les
  // téléchargements bruts éventuels, puis les médias versionnés ; un fichier
  // introuvable retombe sur le 404 JSON applicatif.
  app.use('/media/videos', express.static(config.videoDir, { fallthrough: true }));
  app.use('/media/videos', express.static(config.fitnessMediaDir, { fallthrough: true }));
  app.use('/api', optionalAuth, apiRouter);
  app.use((req, res) => res.status(404).json({ error: 'Route introuvable.' }));
  app.use((err, _req, res, _next) => {
    if (err && err.type === 'entity.too.large') {
      return res.status(413).json({ error: 'Charge utile trop volumineuse.' });
    }
    if (err && err.type === 'entity.parse.failed') {
      return res.status(400).json({ error: 'JSON invalide.' });
    }
    console.error('[error]', err && err.message ? err.message : err);
    return res.status(500).json({ error: 'Erreur interne du serveur.' });
  });
  return app;
}

async function start() {
  validateConfig();
  await connect();
  await ensureIndexes();
  const app = createApp();
  const server = app.listen(config.port, () => {
    const scheme = config.isProduction ? 'https (proxy)' : 'http';
    console.log(`Sport Energy API listening on ${scheme}://localhost:${config.port}`);
  });
  const shutdown = async () => {
    server.close();
    await close().catch(() => {});
    process.exit(0);
  };
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
  return server;
}

if (require.main === module) {
  start().catch((err) => {
    console.error('Failed to start server:', err.message);
    process.exit(1);
  });
}

module.exports = { createApp, start };
