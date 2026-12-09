const readline = require('readline');
const bcrypt = require('bcryptjs');
const { sequelize, Role, User } = require('../models');

const getArg = (flag) => {
  const idx = process.argv.indexOf(flag);
  if (idx !== -1 && idx + 1 < process.argv.length) {
    return process.argv[idx + 1].trim();
  }
  return '';
};

async function run() {
  let rl;
  try {
    await sequelize.authenticate();
    const [superAdminRole] = await Role.findOrCreate({
      where: { name: 'super_admin' },
      defaults: { id: 1, name: 'super_admin', description: 'Super Administrator' },
    });

    let fullName = getArg('--name');
    let email = getArg('--email');
    let username = getArg('--username');
    let phoneNumber = getArg('--phone') || '+628110000001';
    let password = getArg('--password');

    if (!fullName || !email || !username || !password) {
      rl = readline.createInterface({ input: process.stdin, output: process.stdout });
      const ask = (question) =>
        new Promise((resolve) => rl.question(question, (answer) => resolve(answer.trim())));

      console.log('\n=== DEMO CINAX: Create Super Admin ===\n');
      if (!fullName) fullName = await ask('Full Name: ');
      if (!email) email = await ask('Email: ');
      if (!username) username = await ask('Username: ');
      if (!getArg('--phone')) {
        phoneNumber = (await ask('Phone Number (optional, default +628110000001): ')) || '+628110000001';
      }
      if (!password) password = await ask('Password (min 8 chars): ');
    }

    if (!fullName || !email || !username || !password || password.length < 8) {
      console.error('Error: Full Name, Email, Username, and Password (>= 8 chars) are required.');
      process.exit(1);
    }

    const existing = await User.unscoped().findOne({
      where: { email: email.toLowerCase() },
    });
    if (existing) {
      console.error('Error: A user with that email already exists.');
      process.exit(1);
    }

    const existingUsername = await User.unscoped().findOne({
      where: { username: username.toLowerCase() },
    });
    if (existingUsername) {
      console.error('Error: A user with that username already exists.');
      process.exit(1);
    }

    const passwordHash = await bcrypt.hash(password, 12);

    const admin = await User.create({
      role_id: superAdminRole.id,
      full_name: fullName,
      email: email.toLowerCase(),
      username: username.toLowerCase(),
      phone_number: phoneNumber,
      password_hash: passwordHash,
      is_active: true,
      email_verified: true,
      bio: 'Super Administrator of DEMO CINAX',
      location: 'Jakarta, Indonesia',
    });

    console.log(`\nSuper Admin created successfully! ID: ${admin.id}, Username: @${admin.username}\n`);
    process.exit(0);
  } catch (err) {
    console.error('Failed to create Super Admin:', err.message);
    process.exit(1);
  } finally {
    if (rl) rl.close();
  }
}

run();
