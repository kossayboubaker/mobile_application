const path = require('path');
const express = require('express');
const cors = require('cors');
const { config } = require('./config');
const { connect, close } = require('./db');
const { optionalAuth } = require('./auth');
const apiRouter = require('./routes');

function createApp() {
  const app = express();
  app.disable('x-powered-by');
  app.use(cors());
  app.use(express.json({ limit: '8mb' }));
  app.use('/media/videos', express.static(config.videoDir, { fallthrough: false }));
  app.use('/media/processed', express.static(path.join(config.dataDir, 'processed'), { fallthrough: false }));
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
  await connect();
  const app = createApp();
  const server = app.listen(config.port, () => {
    console.log(`Sport Energy API listening on http://localhost:${config.port}`);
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
