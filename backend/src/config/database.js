const fs = require('fs');
const path = require('path');
const { Sequelize } = require('sequelize');
const env = require('./environment');

// Silence harmless Sequelize SQLite UNSIGNED type warnings while keeping real errors visible
const origWarn = console.warn;
console.warn = (...args) => {
  const msg = String(args[0] || '');
  if (msg.includes('SQLite does not support')) return;
  origWarn(...args);
};

const isTest = env.nodeEnv === 'test';
const useSqlite = (isTest && process.env.TEST_USE_MYSQL !== 'true') || env.db.dialect === 'sqlite';

let sequelize;
if (useSqlite) {
  const storagePath = isTest ? ':memory:' : env.db.storage;
  if (storagePath !== ':memory:') {
    const dir = path.dirname(storagePath);
    if (!fs.existsSync(dir)) {
      fs.mkdirSync(dir, { recursive: true });
    }
  }
  sequelize = new Sequelize({
    dialect: 'sqlite',
    storage: storagePath,
    logging: false,
    define: {
      underscored: true,
      timestamps: true,
    },
  });
} else {
  sequelize = new Sequelize(env.db.name, env.db.user, env.db.password, {
    host: env.db.host,
    port: env.db.port,
    dialect: 'mysql',
    dialectOptions: env.db.ssl ? { ssl: env.db.ssl } : {},
    timezone: '+07:00',
    logging: false,
    pool: {
      max: 15,
      min: 0,
      acquire: 30000,
      idle: 10000,
    },
    define: {
      underscored: true,
      timestamps: true,
    },
  });
}

module.exports = sequelize;
