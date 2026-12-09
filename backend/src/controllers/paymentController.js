const { Payment, PaymentMethod, PaymentProof, Order } = require('../models');
const paymentService = require('../services/paymentService');
const { successResponse, errorResponse } = require('../utils/responseHandler');
const { toPublicUploadPath } = require('../middleware/uploadMiddleware');

const listPaymentMethods = async (_req, res, next) => {
  try {
    const methods = await PaymentMethod.findAll({
      where: { is_active: true },
      order: [['id', 'ASC']],
    });
    return successResponse(res, 'Payment methods retrieved.', methods);
  } catch (err) {
    return next(err);
  }
};

const createPayment = async (req, res, next) => {
  try {
    const { order_id, method_code, use_gateway } = req.body;
    const result = await paymentService.createPaymentTransaction({
      userId: req.user.id,
      orderId: order_id,
      methodCode: method_code || 'QRIS',
      useGateway: Boolean(use_gateway),
    });
    return successResponse(res, 'Payment transaction created.', result, 201);
  } catch (err) {
    return next(err);
  }
};

const uploadPaymentProof = async (req, res, next) => {
  try {
    if (!req.file) {
      return errorResponse(res, 'Payment proof image is required.', 400);
    }
    const { payment_id, sender_name, notes } = req.body;
    if (!payment_id) {
      return errorResponse(res, 'payment_id is required.', 422);
    }
    const imagePath = toPublicUploadPath('payment-proofs', req.file.filename);
    const result = await paymentService.submitPaymentProof({
      paymentId: payment_id,
      userId: req.user.id,
      imagePath,
      senderName: sender_name,
      notes,
    });
    return successResponse(res, 'Payment proof uploaded.', result, 201);
  } catch (err) {
    return next(err);
  }
};

const getPaymentHistory = async (req, res, next) => {
  try {
    const isAdmin = req.userRole === 'admin' || req.userRole === 'super_admin';
    const where = isAdmin ? {} : { user_id: req.user.id };

    const payments = await Payment.findAll({
      where,
      include: [
        { model: Order, as: 'order', attributes: ['id', 'order_code', 'status', 'total_price'] },
        { model: PaymentMethod, as: 'paymentMethod' },
        { model: PaymentProof, as: 'proofs' },
      ],
      order: [['created_at', 'DESC']],
    });
    return successResponse(res, 'Payment history retrieved.', payments);
  } catch (err) {
    return next(err);
  }
};

const handleWebhook = async (req, res, next) => {
  try {
    const result = await paymentService.processGatewayWebhook(req);
    return successResponse(res, 'Webhook processed.', result);
  } catch (err) {
    return next(err);
  }
};

const verifyPayment = async (req, res, next) => {
  try {
    const approved = req.body.approved !== false && req.body.status !== 'Rejected';
    const payment = await paymentService.verifyManualPayment({
      paymentId: req.params.id,
      adminId: req.user.id,
      approved,
      notes: req.body.notes,
    });
    return successResponse(res, approved ? 'Payment verified.' : 'Payment rejected.', payment);
  } catch (err) {
    return next(err);
  }
};

const refundPayment = async (req, res, next) => {
  try {
    const refund = await paymentService.refundPayment({
      paymentId: req.params.id,
      adminId: req.user.id,
      amount: req.body.amount,
      reason: req.body.reason,
    });
    return successResponse(res, 'Refund processed.', refund);
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  listPaymentMethods,
  createPayment,
  uploadPaymentProof,
  getPaymentHistory,
  handleWebhook,
  verifyPayment,
  refundPayment,
};
