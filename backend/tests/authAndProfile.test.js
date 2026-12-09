const request = require('supertest');
const { setupTestDb, createTestUser, TINY_PNG_BUFFER } = require('./setup');
const app = require('../src/app');
const { sequelize } = require('../src/models');

describe('Auth, Role Authorization & Profile API', () => {
  beforeAll(async () => {
    await setupTestDb();
  });

  afterAll(async () => {
    await sequelize.close();
  });

  it('registers a normal user, logs in, refreshes token, and logs out', async () => {
    const regRes = await request(app).post('/api/auth/register').send({
      full_name: 'Alex Johnson',
      username: 'alexlaundry',
      email: 'alex@example.com',
      phone_number: '+62812000111',
      password: 'Password123!',
      confirm_password: 'Password123!',
      address: 'Jakarta, Indonesia',
    });

    expect(regRes.status).toBe(201);
    expect(regRes.body.success).toBe(true);
    expect(regRes.body.data.user.role).toBe('user');
    expect(regRes.body.data.user.password_hash).toBeUndefined();

    const loginRes = await request(app).post('/api/auth/login').send({
      identifier: 'alexlaundry',
      password: 'Password123!',
    });
    expect(loginRes.status).toBe(200);
    const { accessToken, refreshToken } = loginRes.body.data;
    expect(accessToken).toBeTruthy();
    expect(refreshToken).toBeTruthy();

    // Refresh token rotation
    const refreshRes = await request(app).post('/api/auth/refresh').send({ refreshToken });
    expect(refreshRes.status).toBe(200);
    expect(refreshRes.body.data.accessToken).toBeTruthy();
    expect(refreshRes.body.data.refreshToken).not.toBe(refreshToken);

    // Old refresh token cannot be reused
    const reuseRes = await request(app).post('/api/auth/refresh').send({ refreshToken });
    expect(reuseRes.status).toBe(401);

    // Normal user cannot access Admin dashboard
    const adminRes = await request(app)
      .get('/api/admin/dashboard')
      .set('Authorization', `Bearer ${refreshRes.body.data.accessToken}`);
    expect(adminRes.status).toBe(403);

    // Logout revokes token
    const logoutRes = await request(app)
      .post('/api/auth/logout')
      .send({ refreshToken: refreshRes.body.data.refreshToken });
    expect(logoutRes.status).toBe(200);
  });

  it('allows profile updates, password change, and profile photo upload', async () => {
    await createTestUser({
      roleName: 'user',
      username: 'profileuser',
      email: 'profile@example.com',
      password: 'Password123!',
    });

    const loginRes = await request(app).post('/api/auth/login').send({
      identifier: 'profile@example.com',
      password: 'Password123!',
    });
    const token = loginRes.body.data.accessToken;

    const updateRes = await request(app)
      .put('/api/profile')
      .set('Authorization', `Bearer ${token}`)
      .send({
        full_name: 'Alex Johnson Updated',
        bio: 'I love clean clothes and quality service.',
        location: 'Jakarta, Indonesia',
      });
    expect(updateRes.status).toBe(200);
    expect(updateRes.body.data.bio).toBe('I love clean clothes and quality service.');

    const photoRes = await request(app)
      .post('/api/profile/photo')
      .set('Authorization', `Bearer ${token}`)
      .attach('photo', TINY_PNG_BUFFER, 'avatar.png');
    expect(photoRes.status).toBe(200);
    expect(photoRes.body.data.profile_photo).toMatch(/^\/uploads\/profiles\//);

    const passRes = await request(app)
      .put('/api/profile/password')
      .set('Authorization', `Bearer ${token}`)
      .send({
        current_password: 'Password123!',
        new_password: 'NewPassword456!',
      });
    expect(passRes.status).toBe(200);
  });

  it('restricts admin creation to super_admin', async () => {
    await createTestUser({
      roleName: 'super_admin',
      username: 'superboss',
      email: 'super@cinax.local',
      password: 'SuperPassword123!',
    });

    const loginRes = await request(app).post('/api/auth/login').send({
      identifier: 'superboss',
      password: 'SuperPassword123!',
    });
    const superToken = loginRes.body.data.accessToken;

    const createAdminRes = await request(app)
      .post('/api/admin/admins')
      .set('Authorization', `Bearer ${superToken}`)
      .send({
        full_name: 'Branch Admin',
        username: 'branchadmin',
        email: 'branch@cinax.local',
        password: 'AdminPassword123!',
      });
    expect(createAdminRes.status).toBe(201);
    expect(createAdminRes.body.data.role).toBe('admin');
  });
});
