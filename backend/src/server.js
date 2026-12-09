const http = require('http');
const env = require('./config/environment');
const { sequelize } = require('./models');
const { seedCoreData } = require('./utils/seedCore');
const { initSocket } = require('./sockets/socketHandler');
const app = require('./app');

const startServer = async () => {
  try {
    await sequelize.authenticate();
    console.log(`${env.db.dialect.toUpperCase()} connection established successfully.`);

    if (process.env.AUTO_SYNC === 'true') {
      await sequelize.sync();
      await seedCoreData();
      console.log('Database synced and core reference data verified.');
    }

    const server = http.createServer(app);
    initSocket(server);

    server.listen(env.port, '0.0.0.0', () => {
      console.log(`DEMO CINAX Backend running on http://localhost:${env.port}`);
    });
  } catch (err) {
    console.error('Failed to start DEMO CINAX server:', err);
    process.exit(1);
  }
};

startServer();
