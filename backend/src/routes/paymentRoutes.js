const express = require('express');
const paymentController = require('../controllers/paymentController');
const qrController = require('../controllers/qrController');
const { authenticate } = require('../middleware/authMiddleware');
const { createUploader } = require('../middleware/uploadMiddleware');

const router = express.Router();
const uploadProof = createUploader('payment-proofs', 5);

router.get('/methods', paymentController.listPaymentMethods);
router.get('/qr', authenticate, qrController.listPaymentQRs);
router.post('/webhook', paymentController.handleWebhook);

router.post('/create', authenticate, paymentController.createPayment);
router.post('/upload-proof', authenticate, uploadProof.single('proof'), paymentController.uploadPaymentProof);
router.get('/history', authenticate, paymentController.getPaymentHistory);

module.exports = router;
