const express = require('express');
const { body } = require('express-validator');
const adminController = require('../controllers/adminController');
const serviceController = require('../controllers/serviceController');
const orderController = require('../controllers/orderController');
const paymentController = require('../controllers/paymentController');
const qrController = require('../controllers/qrController');
const locationController = require('../controllers/locationController');
const { authenticate } = require('../middleware/authMiddleware');
const { requireAdmin, requireSuperAdmin } = require('../middleware/roleMiddleware');
const { createUploader } = require('../middleware/uploadMiddleware');
const { validateRequest } = require('../middleware/validationMiddleware');

const router = express.Router();
const uploadServiceImg = createUploader('services', 5);
const uploadQrImg = createUploader('payment-qr', 5);

router.use(authenticate, requireAdmin);

// Dashboard & Analytics
router.get('/dashboard', adminController.getAdminDashboard);

// User Management
router.get('/users', adminController.listUsers);
router.get('/users/:id', adminController.getUserDetail);
router.put('/users/:id', adminController.updateUser);

// Super Admin: Create Admin accounts
router.post(
  '/admins',
  requireSuperAdmin,
  [
    body('full_name').trim().notEmpty().withMessage('Full name is required.'),
    body('username').trim().notEmpty().withMessage('Username is required.'),
    body('email').isEmail().withMessage('Valid email is required.'),
    body('password').isLength({ min: 8 }).withMessage('Password must be at least 8 characters.'),
  ],
  validateRequest,
  adminController.createAdminAccount
);

// Orders Management
router.get('/orders', adminController.listAllOrders);
router.put('/orders/:id/status', orderController.updateOrderStatus);
router.put('/orders/:id/schedule', orderController.updateOrderSchedule);

// Services & Pricing Management
router.post('/services', uploadServiceImg.single('image'), serviceController.createService);
router.put('/services/:id', uploadServiceImg.single('image'), serviceController.updateService);
router.delete('/services/:id', serviceController.deleteService);

// Payments & Revenue Management
router.get('/payments', adminController.listAllPayments);
router.post('/payments/:id/verify', paymentController.verifyPayment);
router.post('/payments/:id/refund', paymentController.refundPayment);
router.put('/payment-methods/:id', adminController.updatePaymentMethodConfig);
router.get('/revenue', adminController.getRevenueReport);

// QR Code Management
router.get('/payment-qr', qrController.listPaymentQRs);
router.post('/payment-qr', uploadQrImg.single('qr_image'), qrController.createPaymentQR);
router.put('/payment-qr/:id', uploadQrImg.single('qr_image'), qrController.updatePaymentQR);
router.delete('/payment-qr/:id', qrController.deletePaymentQR);

// Community Moderation & Reports
router.get('/reports', adminController.getReports);
router.put('/reports/:id/resolve', adminController.resolveReport);

// Business Location & System Settings
router.put('/location', locationController.updateBusinessLocation);
router.put('/settings', adminController.updateSystemSettings);

module.exports = router;
