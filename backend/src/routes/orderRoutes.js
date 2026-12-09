const express = require('express');
const { body } = require('express-validator');
const orderController = require('../controllers/orderController');
const { authenticate } = require('../middleware/authMiddleware');
const { createUploader } = require('../middleware/uploadMiddleware');
const { validateRequest } = require('../middleware/validationMiddleware');

const router = express.Router();
const uploadClothes = createUploader('orders', 5);

router.use(authenticate);

router.post('/preview', orderController.previewPricing);

router.post(
  '/',
  uploadClothes.single('clothes_photo'),
  [
    body('service_id').notEmpty().withMessage('Laundry service is required.'),
    body('customer_name').trim().notEmpty().withMessage('Customer name is required.'),
    body('phone_number').trim().notEmpty().withMessage('Phone number is required.'),
    body('pickup_address').trim().notEmpty().withMessage('Pickup address is required.'),
  ],
  validateRequest,
  orderController.createOrder
);

router.get('/', orderController.getOrders);
router.get('/:id', orderController.getOrderById);
router.get('/:id/history', orderController.getOrderHistory);

module.exports = router;
