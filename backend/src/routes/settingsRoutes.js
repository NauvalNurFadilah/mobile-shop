const express = require('express');
const userController = require('../controllers/userController');
const { authenticate } = require('../middleware/authMiddleware');

const router = express.Router();

router.use(authenticate);

router.get('/', userController.getSettings);
router.put('/', userController.updateSettings);
router.get('/payment-methods', userController.getPaymentMethodPreferences);
router.post('/payment-methods', userController.updatePaymentMethodPreferences);

module.exports = router;
