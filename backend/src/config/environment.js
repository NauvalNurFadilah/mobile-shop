const fs = require('fs');
const path = require('path');
const dotenv = require('dotenv');

dotenv.config({ path: path.resolve(__dirname, '../../.env') });

const defaultSqlitePath = path.resolve(__dirname, '../../database/demo_cinax.sqlite');

const buildSslConfig = () => {
  const sslEnabled = process.env.DB_SSL === 'true' || (process.env.DB_HOST || '').includes('aivencloud.com');
  if (!sslEnabled) return null;

  const caPath = process.env.DB_SSL_CA_PATH
    ? path.resolve(__dirname, '../../', process.env.DB_SSL_CA_PATH)
    : null;

  if (caPath && fs.existsSync(caPath)) {
    return {
      ca: fs.readFileSync(caPath, 'utf8'),
      rejectUnauthorized: process.env.DB_SSL_REJECT_UNAUTHORIZED !== 'false',
    };
  }

  return {
    require: true,
    rejectUnauthorized: process.env.DB_SSL_REJECT_UNAUTHORIZED === 'true',
  };
};

const env = {
  nodeEnv: process.env.NODE_ENV || 'development',
  port: parseInt(process.env.PORT || '3000', 10),
  db: {
    dialect: process.env.DB_DIALECT || 'sqlite',
    storage: process.env.DB_STORAGE
      ? path.resolve(__dirname, '../../', process.env.DB_STORAGE)
      : defaultSqlitePath,
    host: process.env.DB_HOST || 'localhost',
    port: parseInt(process.env.DB_PORT || '3306', 10),
    name: process.env.DB_NAME || 'demo_cinax',
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    ssl: buildSslConfig(),
  },
  jwt: {
    secret: process.env.JWT_SECRET || 'dev_only_cinax_jwt_secret_change_in_prod',
    refreshSecret: process.env.JWT_REFRESH_SECRET || 'dev_only_cinax_refresh_secret_change_in_prod',
    expiresIn: process.env.JWT_EXPIRES_IN || '15m',
    refreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN || '7d',
  },
  appUrl: process.env.APP_URL || 'http://localhost:3000',
  frontendUrl: process.env.FRONTEND_URL || 'http://localhost:3000',
  timezone: process.env.TZ || 'Asia/Jakarta',
  payment: {
    provider: process.env.PAYMENT_PROVIDER || 'manual',
    midtransIsProduction: process.env.MIDTRANS_IS_PRODUCTION === 'true',
    midtransServerKey: process.env.MIDTRANS_SERVER_KEY || '',
    midtransClientKey: process.env.MIDTRANS_CLIENT_KEY || '',
    xenditSecretKey: process.env.XENDIT_SECRET_KEY || '',
    xenditWebhookToken: process.env.XENDIT_WEBHOOK_TOKEN || '',
  },
};

module.exports = env;
