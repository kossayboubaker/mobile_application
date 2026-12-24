const path = require('path');
const dotenv = require('dotenv');

const ROOT_DIR = path.resolve(__dirname, '..', '..');
dotenv.config({ path: path.join(ROOT_DIR, 'server', '.env') });

function required(name, fallback = '') {
  const value = process.env[name];
  return value === undefined || value === '' ? fallback : value;
}

const config = {
  rootDir: ROOT_DIR,
  port: Number(required('PORT', '3000')),
  mongoUri: required('MONGODB_URI'),
  mongoDb: required('MONGODB_DB', 'sport_energy'),
  jwtSecret: required('JWT_SECRET', 'sport-energy-dev-secret-change-me'),
  jwtExpiresIn: required('JWT_EXPIRES_IN', '7d'),
  adminEmail: required('ADMIN_EMAIL', 'admin@sportenergy.tn'),
  adminPassword: required('ADMIN_PASSWORD', ''),
  demoPassword: required('DEMO_ACCOUNT_PASSWORD', 'Sporty12345'),
  openrouterApiKey: required('OPENROUTER_API_KEY', ''),
  openrouterModel: required('OPENROUTER_MODEL', 'openai/gpt-4o-mini'),
  openrouterVisionModel: required('OPENROUTER_VISION_MODEL', 'openai/gpt-4o-mini'),
  openrouterBaseUrl: required('OPENROUTER_BASE_URL', 'https://openrouter.ai/api/v1'),
  publicBaseUrl: required('PUBLIC_BASE_URL', ''),
  videoDir: path.join(ROOT_DIR, 'data', 'raw', 'videos'),
  dataDir: path.join(ROOT_DIR, 'data'),
};

module.exports = { config, ROOT_DIR };
