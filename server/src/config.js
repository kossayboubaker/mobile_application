const path = require('path');
const dotenv = require('dotenv');

const ROOT_DIR = path.resolve(__dirname, '..', '..');
dotenv.config({ path: path.join(ROOT_DIR, 'server', '.env') });

function required(name, fallback = '') {
  const value = process.env[name];
  return value === undefined || value === '' ? fallback : value;
}

const isProduction = process.env.NODE_ENV === 'production';
const KNOWN_INSECURE_SECRETS = new Set([
  'sport-energy-dev-secret-change-me',
  'secret',
  'changeme',
  'change-me',
]);

const config = {
  rootDir: ROOT_DIR,
  isProduction,
  port: Number(required('PORT', '3000')),
  mongoUri: required('MONGODB_URI'),
  mongoDb: required('MONGODB_DB', 'sport_energy'),
  jwtSecret: required('JWT_SECRET'),
  jwtExpiresIn: required('JWT_EXPIRES_IN', '15m'),
  refreshTokenTtlDays: Number(required('REFRESH_TOKEN_TTL_DAYS', '30')),
  adminEmail: required('ADMIN_EMAIL', 'admin@sportenergy.tn'),
  adminPassword: required('ADMIN_PASSWORD', ''),
  demoAccountsEnabled: required('ENABLE_DEMO_ACCOUNTS', isProduction ? 'false' : 'true') === 'true',
  demoPassword: required('DEMO_ACCOUNT_PASSWORD', isProduction ? '' : 'Sporty12345'),
  openrouterApiKey: required('OPENROUTER_API_KEY', ''),
  openrouterModel: required('OPENROUTER_MODEL', 'openai/gpt-4o-mini'),
  openrouterVisionModel: required('OPENROUTER_VISION_MODEL', 'openai/gpt-4o-mini'),
  openrouterBaseUrl: required('OPENROUTER_BASE_URL', 'https://openrouter.ai/api/v1'),
  publicBaseUrl: required('PUBLIC_BASE_URL', ''),
  corsOrigins: required('CORS_ORIGINS', '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
  videoDir: path.join(ROOT_DIR, 'data', 'raw', 'videos'),
  // Médias locaux versionnés (fitness_gym_works). Servis en priorité après
  // data/raw/videos : c'est la seule source réellement présente dans le dépôt.
  fitnessMediaDir: path.join(ROOT_DIR, 'fitness_gym_works'),
  dataDir: path.join(ROOT_DIR, 'data'),
};

function validateConfig() {
  const errors = [];
  if (!config.jwtSecret) {
    errors.push('JWT_SECRET est requis.');
  } else {
    if (KNOWN_INSECURE_SECRETS.has(config.jwtSecret) || config.jwtSecret.length < 16) {
      errors.push('JWT_SECRET est trop faible (16 caractères minimum, valeur par défaut interdite).');
    }
    if (isProduction && config.jwtSecret.length < 32) {
      errors.push('JWT_SECRET doit contenir au moins 32 caractères en production.');
    }
  }
  if (config.demoAccountsEnabled && config.demoPassword === 'Sporty12345' && isProduction) {
    errors.push('Les comptes démo en production exigent un DEMO_ACCOUNT_PASSWORD personnalisé.');
  }
  if (errors.length) {
    throw new Error(`Configuration invalide : ${errors.join(' ')}`);
  }
}

module.exports = { config, validateConfig, ROOT_DIR };
