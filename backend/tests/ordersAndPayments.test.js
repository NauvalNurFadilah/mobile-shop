const crypto = require('crypto');
const request = require('supertest');
const { setupTestDb, createTestUser, TINY_PNG_BUFFER } = require('./setup');
const app = require('../src/app');
const env = require('../src/config/environment');
const { sequelize, Service } = require('../src/models');

describe('Orders, Pricing, Payments, QR & Revenue API', () => {
  let userToken;
  let adminToken;
  let washAndFold;

  beforeAll(async () => {
    await setupTestDb();
    await createTestUser({
      roleName: 'user',
      username: 'orderuser',
      email: 'orderuser@example.com',
      password: 'Password123!',
    });
    await createTestUser({
      roleName: 'admin',
      username: 'orderadmin',
      email: 'orderadmin@example.com',
      password: 'Password123!',
    });

    const userLogin = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'orderuser', password: 'Password123!' });
    userToken = userLogin.body.data.accessToken;

    const adminLogin = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'orderadmin', password: 'Password123!' });
    adminToken = adminLogin.body.data.accessToken;

    washAndFold = await Service.findOne({ where: { slug: 'wash-and-fold' } });
  });

  afterAll(async () => {
    await sequelize.close();
  });

  it('recalculates order pricing authoritatively in Express.js and runs payment & revenue flow', async () => {
    // User tries submitting a tampered total_price of 1; server MUST calculate 5 * 10000 + 5000 = 55000
    const orderRes = await request(app)
      .post('/api/orders')
      .set('Authorization', `Bearer ${userToken}`)
      .send({
        service_id: washAndFold.id,
        customer_name: 'Alex Johnson',
        phone_number: '+628123456789',
        weight_kg: 5,
        total_price: 1,
        pickup_address: 'Jl. Sudirman No 10, Jakarta',
        delivery_address: 'Jl. Sudirman No 10, Jakarta',
        items: [
          { category_key: 'shirts', quantity: 5 },
          { category_key: 't_shirts', quantity: 3 },
          { category_key: 'trousers', quantity: 2 },
        ],
      });

    expect(orderRes.status).toBe(201);
    const { order } = orderRes.body.data;
    expect(order.order_code).toMatch(/^CINAX-\d{5}$/);
    expect(order.total_clothes).toBe(10);
    expect(parseFloat(order.total_price)).toBe(55000);

    // Admin uploads static QR for QRIS
    const qrRes = await request(app)
      .post('/api/admin/payment-qr')
      .set('Authorization', `Bearer ${adminToken}`)
      .field('provider', 'QRIS')
      .field('account_name', 'DEMO CINAX OFFICIAL')
      .attach('qr_image', TINY_PNG_BUFFER, 'qris.png');
    expect(qrRes.status).toBe(201);

    // User creates payment transaction for QRIS
    const payRes = await request(app)
      .post('/api/payments/create')
      .set('Authorization', `Bearer ${userToken}`)
      .send({ order_id: order.id, method_code: 'QRIS' });
    expect(payRes.status).toBe(201);
    expect(payRes.body.data.staticQr).toBeTruthy();
    const payment = payRes.body.data.payment;

    // User uploads payment proof
    const proofRes = await request(app)
      .post('/api/payments/upload-proof')
      .set('Authorization', `Bearer ${userToken}`)
      .field('payment_id', String(payment.id))
      .field('sender_name', 'Alex Johnson')
      .attach('proof', TINY_PNG_BUFFER, 'proof.png');
    expect(proofRes.status).toBe(201);

    // Before verification, revenue must be 0
    const revBefore = await request(app)
      .get('/api/admin/revenue')
      .set('Authorization', `Bearer ${adminToken}`);
    expect(revBefore.status).toBe(200);
    expect(revBefore.body.data.summary.total_revenue).toBe(0);

    // Simulate Midtrans webhook verification with valid SHA-512 signature
    env.payment.midtransServerKey = 'test-midtrans-server-key';
    const grossAmount = String(Math.round(parseFloat(payment.amount)));
    const statusCode = '200';
    const sig = crypto
      .createHash('sha512')
      .update(`${payment.transaction_ref}${statusCode}${grossAmount}${env.payment.midtransServerKey}`)
      .digest('hex');

    const webhookRes = await request(app).post('/api/payments/webhook').send({
      order_id: payment.transaction_ref,
      status_code: statusCode,
      gross_amount: grossAmount,
      transaction_status: 'settlement',
      signature_key: sig,
    });
    expect(webhookRes.status).toBe(200);
    expect(webhookRes.body.data.payment.status).toBe('Paid');

    // Duplicate webhook is idempotent
    const dupRes = await request(app).post('/api/payments/webhook').send({
      order_id: payment.transaction_ref,
      status_code: statusCode,
      gross_amount: grossAmount,
      transaction_status: 'settlement',
      signature_key: sig,
    });
    expect(dupRes.status).toBe(200);
    expect(dupRes.body.data.duplicate).toBe(true);

    // After verification, revenue reflects paid amount
    const revAfter = await request(app)
      .get('/api/admin/revenue')
      .set('Authorization', `Bearer ${adminToken}`);
    expect(revAfter.body.data.summary.total_revenue).toBe(55000);

    // Admin updates status and estimated completion schedule
    const statusRes = await request(app)
      .put(`/api/admin/orders/${order.id}/status`)
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ status: 'Washing', notes: 'Started washing with gentle detergent' });
    expect(statusRes.status).toBe(200);
    expect(statusRes.body.data.status).toBe('Washing');

    const scheduleRes = await request(app)
      .put(`/api/admin/orders/${order.id}/schedule`)
      .set('Authorization', `Bearer ${adminToken}`)
      .send({
        estimated_completion_at: '2026-12-04T15:00:00+07:00',
        delivery_schedule: 'December 4, 2026 - 16:00 WIB',
      });
    expect(scheduleRes.status).toBe(200);
  });
});
