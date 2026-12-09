const { PaymentQR, PaymentMethod } = require('../models');
const { successResponse, errorResponse } = require('../utils/responseHandler');
const { toPublicUploadPath, removeUploadFile } = require('../middleware/uploadMiddleware');

const listPaymentQRs = async (req, res, next) => {
  try {
    const isAdmin = req.userRole === 'admin' || req.userRole === 'super_admin';
    const where = isAdmin && req.query.all === 'true' ? {} : { is_active: true };
    if (req.query.provider) {
      where.provider = req.query.provider.toUpperCase();
    }

    const qrs = await PaymentQR.findAll({
      where,
      include: [{ model: PaymentMethod, as: 'paymentMethod' }],
      order: [['updated_at', 'DESC']],
    });
    return successResponse(res, 'Payment QR codes retrieved.', qrs);
  } catch (err) {
    return next(err);
  }
};

const createPaymentQR = async (req, res, next) => {
  try {
    if (!req.file) {
      return errorResponse(res, 'QR code image file (PNG, JPG, JPEG, WebP) is required.', 400);
    }
    const { provider, account_name, instructions, payment_method_id, is_active } = req.body;
    if (!provider || !account_name) {
      return errorResponse(res, 'Provider and account_name are required.', 422);
    }

    let resolvedMethodId = payment_method_id ? Number(payment_method_id) : null;
    if (!resolvedMethodId) {
      const pm = await PaymentMethod.findOne({ where: { code: provider.trim().toUpperCase() } });
      if (pm) resolvedMethodId = pm.id;
    }

    const qrImagePath = toPublicUploadPath('payment-qr', req.file.filename);
    const qr = await PaymentQR.create({
      payment_method_id: resolvedMethodId,
      provider: provider.trim().toUpperCase(),
      account_name: account_name.trim(),
      qr_image_path: qrImagePath,
      instructions: instructions || null,
      is_active: is_active !== undefined ? String(is_active) !== 'false' : true,
    });

    return successResponse(res, 'Payment QR code uploaded.', qr, 201);
  } catch (err) {
    return next(err);
  }
};

const updatePaymentQR = async (req, res, next) => {
  try {
    const qr = await PaymentQR.findByPk(req.params.id);
    if (!qr) {
      return errorResponse(res, 'Payment QR code not found.', 404);
    }

    const updates = {};
    if (req.body.provider !== undefined) updates.provider = req.body.provider.trim().toUpperCase();
    if (req.body.account_name !== undefined) updates.account_name = req.body.account_name.trim();
    if (req.body.instructions !== undefined) updates.instructions = req.body.instructions;
    if (req.body.payment_method_id !== undefined) updates.payment_method_id = req.body.payment_method_id || null;
    if (req.body.is_active !== undefined) {
      updates.is_active = typeof req.body.is_active === 'boolean' ? req.body.is_active : req.body.is_active !== 'false';
    }

    if (req.file) {
      if (qr.qr_image_path) removeUploadFile(qr.qr_image_path);
      updates.qr_image_path = toPublicUploadPath('payment-qr', req.file.filename);
    }

    await qr.update(updates);
    return successResponse(res, 'Payment QR code updated.', qr);
  } catch (err) {
    return next(err);
  }
};

const deletePaymentQR = async (req, res, next) => {
  try {
    const qr = await PaymentQR.findByPk(req.params.id);
    if (!qr) {
      return errorResponse(res, 'Payment QR code not found.', 404);
    }
    if (qr.qr_image_path) removeUploadFile(qr.qr_image_path);
    await qr.destroy();
    return successResponse(res, 'Payment QR code deleted.');
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  listPaymentQRs,
  createPaymentQR,
  updatePaymentQR,
  deletePaymentQR,
};
