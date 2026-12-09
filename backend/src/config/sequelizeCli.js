const env = require('./environment');

const buildConfig = () => {
  if (env.db.dialect === 'sqlite') {
    return {
      dialect: 'sqlite',
      storage: env.db.storage,
      logging: false,
    };
  }
  return {
    username: env.db.user,
    password: env.db.password || null,
    database: env.db.name,
    host: env.db.host,
    port: env.db.port,
    dialect: 'mysql',
    dialectOptions: env.db.ssl ? { ssl: env.db.ssl } : {},
    timezone: '+07:00',
    logging: false,
  };
};

module.exports = {
  development: buildConfig(),
  test: {
    dialect: 'sqlite',
    storage: ':memory:',
    logging: false,
  },
  production: buildConfig(),
};
