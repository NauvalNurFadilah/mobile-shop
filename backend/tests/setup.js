const origWarn = console.warn;
console.warn = (...args) => {
  const msg = String(args[0] || '');
  if (msg.includes('SQLite does not support')) return;
  origWarn(...args);
};

if (typeof jest !== 'undefined') {
  jest.setTimeout(20000);
}

const bcrypt = require('bcryptjs');
const { sequelize, Role, User } = require('../src/models');
const { seedCoreData } = require('../src/utils/seedCore');

const setupTestDb = async () => {
  await sequelize.sync({ force: true });
  await seedCoreData();
};

const createTestUser = async ({
  roleName = 'user',
  fullName = 'Test User',
  username = 'testuser',
  email = 'test@cinax.local',
  password = 'Password123!',
} = {}) => {
  const role = await Role.findOne({ where: { name: roleName } });
  const hash = await bcrypt.hash(password, 8);
  return User.create({
    role_id: role.id,
    full_name: fullName,
    username,
    email,
    phone_number: '+628123456789',
    password_hash: hash,
    is_active: true,
    email_verified: true,
    location: 'Jakarta, Indonesia',
  });
};

// Minimal 1x1 PNG buffer for upload tests
const TINY_PNG_BUFFER = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  'base64'
);

module.exports = {
  setupTestDb,
  createTestUser,
  TINY_PNG_BUFFER,
};
