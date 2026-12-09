const express = require('express');
const userController = require('../controllers/userController');
const { authenticate } = require('../middleware/authMiddleware');

const router = express.Router();

router.use(authenticate);

router.get('/dashboard', userController.getDashboard);
router.get('/orders', userController.getUserOrders);
router.get('/payments', userController.getUserPayments);
router.get('/notifications', userController.getUserNotifications);
router.put('/notifications/read-all', userController.markAllNotificationsRead);
router.put('/notifications/:id/read', userController.markNotificationRead);

module.exports = router;
