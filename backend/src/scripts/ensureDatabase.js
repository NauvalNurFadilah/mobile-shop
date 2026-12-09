const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');
const env = require('../config/environment');

async function ensureDatabase() {
  if (env.db.dialect === 'sqlite') {
    const dir = path.dirname(env.db.storage);
    if (!fs.existsSync(dir)) {
      fs.mkdirSync(dir, { recursive: true });
    }
    console.log(`SQLite database ready at: ${env.db.storage}`);
    return;
  }

  let connection;
  try {
    connection = await mysql.createConnection({
      host: env.db.host,
      port: env.db.port,
      user: env.db.user,
      password: env.db.password || undefined,
      ssl: env.db.ssl || undefined,
    });
    await connection.query(
      `CREATE DATABASE IF NOT EXISTS \`${env.db.name.replace(/`/g, '')}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`
    );
    console.log(`MySQL database "${env.db.name}" is ready (${env.db.host}:${env.db.port}).`);
  } catch (err) {
    console.error(`MySQL connection failed (${env.db.user}@${env.db.host}:${env.db.port}): ${err.message}`);
    process.exit(1);
  } finally {
    if (connection) await connection.end();
  }
}

ensureDatabase();
