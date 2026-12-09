const crypto = require('crypto');
const axios = require('axios');
const { Op } = require('sequelize');
const env = require('../config/environment');
const {
  sequelize,
  Order,
  Payment,
  PaymentMethod,
  PaymentQR,
  PaymentProof,
  Refund,
  OrderStatusLog,
} = require('../models');
const { generateTransactionRef } = require('../utils/generateOrderId');
const { createNotification, notifyAdmins } = require('./notificationService');
const { emitToUser, emitToAdmins } = require('../sockets/socketHandler');

const createPaymentTransaction = async ({ userId, orderId, methodCode, useGateway = false }) => {
  const order = await Order.findByPk(orderId);
  if (!order) {
    const err = new Error('Order not found.');
    err.statusCode = 404;
    throw err;
  }
  if (order.user_id !== userId) {
    const err = new Error('You do not have permission to pay for this order.');
    err.statusCode = 403;
    throw err;
  }

  const paidExisting = await Payment.findOne({
    where: { order_id: order.id, status: 'Paid' },
  });
  if (paidExisting) {
    const err = new Error('This order has already been paid.');
    err.statusCode = 400;
    throw err;
  }

  const method = await PaymentMethod.findOne({
    where: { code: methodCode.toUpperCase(), is_active: true },
  });
  if (!method) {
    const err = new Error('Selected payment method is not available.');
    err.statusCode = 404;
    throw err;
  }

  const amount = parseFloat(order.total_price);
  const transactionRef = generateTransactionRef('CINAXPAY');
  const expiresAt = new Date(Date.now() + 24 * 60 * 60 * 1000);

  let provider = 'manual';
  let dynamicQrString = null;
  let paymentUrl = null;
  let vaNumber = null;
  let gatewayTransactionId = null;
  let rawGatewayResponse = null;

  if (useGateway || method.provider_type !== 'manual') {
    const chosenProvider =
      method.provider_type !== 'manual' ? method.provider_type : env.payment.provider;

    if (chosenProvider === 'midtrans' && env.payment.midtransServerKey) {
      provider = 'midtrans';
      const baseUrl = env.payment.midtransIsProduction
        ? 'https://api.midtrans.com/v2/charge'
        : 'https://api.sandbox.midtrans.com/v2/charge';
      const auth = Buffer.from(`${env.payment.midtransServerKey}:`).toString('base64');

      const response = await axios.post(
        baseUrl,
        {
          payment_type: 'qris',
          transaction_details: {
            order_id: transactionRef,
            gross_amount: Math.round(amount),
          },
          custom_expiry: {
            expiry_duration: 60,
            unit: 'minute',
          },
        },
        {
          headers: {
            Authorization: `Basic ${auth}`,
            'Content-Type': 'application/json',
          },
          timeout: 15000,
        }
      );

      gatewayTransactionId = response.data.transaction_id || transactionRef;
      const qrAction = (response.data.actions || []).find((a) => a.name === 'generate-qr-code');
      dynamicQrString = response.data.qr_string || (qrAction ? qrAction.url : null);
      paymentUrl = qrAction ? qrAction.url : null;
      rawGatewayResponse = JSON.stringify(response.data);
    } else if (chosenProvider === 'xendit' && env.payment.xenditSecretKey) {
      provider = 'xendit';
      const auth = Buffer.from(`${env.payment.xenditSecretKey}:`).toString('base64');
      const response = await axios.post(
        'https://api.xendit.co/qr_codes',
        {
          external_id: transactionRef,
          type: 'DYNAMIC',
          callback_url: `${env.appUrl}/api/payments/webhook`,
          amount: Math.round(amount),
        },
        {
          headers: {
            Authorization: `Basic ${auth}`,
            'Content-Type': 'application/json',
          },
          timeout: 15000,
        }
      );

      gatewayTransactionId = response.data.id || transactionRef;
      dynamicQrString = response.data.qr_string || null;
      rawGatewayResponse = JSON.stringify(response.data);
    } else if (method.provider_type !== 'manual') {
      provider = method.provider_type;
      // Gateway credentials not configured in .env; keep pending gateway reference
      gatewayTransactionId = `CONFIG-REQUIRED-${transactionRef}`;
    }
  }

  let payment = await Payment.findOne({
    where: {
      order_id: order.id,
      status: { [Op.in]: ['Unpaid', 'Pending', 'Failed', 'Rejected'] },
    },
    order: [['created_at', 'DESC']],
  });

  if (payment) {
    await payment.update({
      transaction_ref: transactionRef,
      payment_method_id: method.id,
      method_code: method.code,
      provider,
      amount,
      status: 'Pending',
      gateway_transaction_id: gatewayTransactionId,
      dynamic_qr_string: dynamicQrString,
      payment_url: paymentUrl,
      va_number: vaNumber,
      expires_at: expiresAt,
      raw_gateway_response: rawGatewayResponse,
    });
  } else {
    payment = await Payment.create({
      transaction_ref: transactionRef,
      order_id: order.id,
      user_id: userId,
      payment_method_id: method.id,
      method_code: method.code,
      provider,
      amount,
      status: 'Pending',
      gateway_transaction_id: gatewayTransactionId,
      dynamic_qr_string: dynamicQrString,
      payment_url: paymentUrl,
      va_number: vaNumber,
      expires_at: expiresAt,
      raw_gateway_response: rawGatewayResponse,
    });
  }

  // Static QR system (strictly separated from dynamic gateway QR)
  let staticQr = await PaymentQR.findOne({
    where: {
      is_active: true,
      [Op.or]: [{ payment_method_id: method.id }, { provider: method.code }],
    },
    order: [['updated_at', 'DESC']],
  });

  if (!staticQr && provider === 'manual' && ['ewallet', 'qris'].includes(method.category)) {
    staticQr = await PaymentQR.findOne({
      where: { is_active: true, provider: 'QRIS' },
      order: [['updated_at', 'DESC']],
    });
  }

  return {
    payment,
    paymentMethod: method,
    staticQr: provider === 'manual' ? staticQr : null,
    gatewayConfigured:
      provider === 'manual'
        ? true
        : provider === 'midtrans'
          ? Boolean(env.payment.midtransServerKey)
          : Boolean(env.payment.xenditSecretKey),
  };
};

const verifyMidtransSignature = (payload) => {
  const { order_id, status_code, gross_amount, signature_key } = payload;
  if (!order_id || !status_code || !gross_amount || !signature_key || !env.payment.midtransServerKey) {
    return false;
  }
  const raw = `${order_id}${status_code}${gross_amount}${env.payment.midtransServerKey}`;
  const expected = crypto.createHash('sha512').update(raw).digest('hex');
  return expected === signature_key;
};

const verifyXenditSignature = (req) => {
  const token = req.headers['x-callback-token'];
  if (!token || !env.payment.xenditWebhookToken) {
    return false;
  }
  return token === env.payment.xenditWebhookToken;
};

const processGatewayWebhook = async (req) => {
  const payload = req.body || {};

  let transactionRef = null;
  let paidAmount = 0;
  let nextStatus = null;

  if (payload.signature_key) {
    if (!verifyMidtransSignature(payload)) {
      const err = new Error('Invalid Midtrans webhook signature.');
      err.statusCode = 403;
      throw err;
    }
    transactionRef = payload.order_id;
    paidAmount = parseFloat(payload.gross_amount || 0);
    const txStatus = payload.transaction_status;
    if (txStatus === 'settlement' || txStatus === 'capture') {
      nextStatus = 'Paid';
    } else if (['deny', 'cancel', 'expire', 'failure'].includes(txStatus)) {
      nextStatus = 'Failed';
    } else if (txStatus === 'refund') {
      nextStatus = 'Refunded';
    } else {
      nextStatus = 'Pending';
    }
  } else if (req.headers['x-callback-token']) {
    if (!verifyXenditSignature(req)) {
      const err = new Error('Invalid Xendit webhook callback token.');
      err.statusCode = 403;
      throw err;
    }
    transactionRef = payload.external_id || payload.qr_code?.external_id;
    paidAmount = parseFloat(payload.amount || 0);
    const statusStr = String(payload.status || '').toUpperCase();
    if (statusStr === 'COMPLETED' || statusStr === 'PAID' || statusStr === 'SUCCEEDED') {
      nextStatus = 'Paid';
    } else if (statusStr === 'FAILED' || statusStr === 'EXPIRED') {
      nextStatus = 'Failed';
    } else {
      nextStatus = 'Pending';
    }
  } else {
    const err = new Error('Unsupported or unauthenticated webhook payload.');
    err.statusCode = 401;
    throw err;
  }

  const payment = await Payment.findOne({ where: { transaction_ref: transactionRef } });
  if (!payment) {
    const err = new Error('Payment transaction not found.');
    err.statusCode = 404;
    throw err;
  }

  // Idempotency guard: prevent duplicate processing
  if (payment.status === 'Paid' && nextStatus === 'Paid') {
    return { payment, duplicate: true };
  }

  // Validate transaction amount
  if (nextStatus === 'Paid' && Math.abs(parseFloat(payment.amount) - paidAmount) > 0.01) {
    const err = new Error('Payment amount mismatch.');
    err.statusCode = 400;
    throw err;
  }

  await sequelize.transaction(async (t) => {
    await payment.update(
      {
        status: nextStatus,
        paid_at: nextStatus === 'Paid' ? new Date() : payment.paid_at,
        raw_gateway_response: JSON.stringify(payload),
      },
      { transaction: t }
    );

    if (nextStatus === 'Paid') {
      const order = await Order.findByPk(payment.order_id, { transaction: t });
      if (order && order.status === 'Pending') {
        await order.update({ status: 'Confirmed' }, { transaction: t });
        await OrderStatusLog.create(
          {
            order_id: order.id,
            changed_by: null,
            status: 'Confirmed',
            notes: 'Payment automatically verified by payment gateway.',
            estimated_completion_at: order.estimated_completion_at,
          },
          { transaction: t }
        );
      }
    }
  });

  if (nextStatus === 'Paid') {
    await createNotification({
      userId: payment.user_id,
      type: 'payment_verified',
      title: 'Payment Verified',
      message: `Payment ${payment.transaction_ref} has been automatically verified.`,
      referenceType: 'payment',
      referenceId: payment.id,
    });
    emitToUser(payment.user_id, 'payment_verified', payment.toJSON());
    emitToAdmins('payment_verified', payment.toJSON());
  } else if (nextStatus === 'Failed') {
    await createNotification({
      userId: payment.user_id,
      type: 'payment_rejected',
      title: 'Payment Failed',
      message: `Payment ${payment.transaction_ref} failed or expired.`,
      referenceType: 'payment',
      referenceId: payment.id,
    });
    emitToUser(payment.user_id, 'payment_rejected', payment.toJSON());
  }

  return { payment, duplicate: false };
};

const verifyManualPayment = async ({ paymentId, adminId, approved, notes }) => {
  const payment = await Payment.findByPk(paymentId);
  if (!payment) {
    const err = new Error('Payment not found.');
    err.statusCode = 404;
    throw err;
  }

  if (payment.status === 'Paid' && approved) {
    const err = new Error('Payment is already verified.');
    err.statusCode = 400;
    throw err;
  }

  const nextStatus = approved ? 'Paid' : 'Rejected';

  await sequelize.transaction(async (t) => {
    await payment.update(
      {
        status: nextStatus,
        paid_at: approved ? new Date() : null,
        verified_by: adminId,
        verification_notes: notes || null,
      },
      { transaction: t }
    );

    if (approved) {
      const order = await Order.findByPk(payment.order_id, { transaction: t });
      if (order && order.status === 'Pending') {
        await order.update({ status: 'Confirmed' }, { transaction: t });
        await OrderStatusLog.create(
          {
            order_id: order.id,
            changed_by: adminId,
            status: 'Confirmed',
            notes: 'Payment verified by admin.',
            estimated_completion_at: order.estimated_completion_at,
          },
          { transaction: t }
        );
      }
    }
  });

  await createNotification({
    userId: payment.user_id,
    type: approved ? 'payment_verified' : 'payment_rejected',
    title: approved ? 'Payment Verified' : 'Payment Rejected',
    message: approved
      ? `Your payment ${payment.transaction_ref} has been verified!`
      : `Your payment ${payment.transaction_ref} was rejected. ${notes || 'Please re-upload proof.'}`,
    referenceType: 'payment',
    referenceId: payment.id,
  });

  emitToUser(payment.user_id, approved ? 'payment_verified' : 'payment_rejected', payment.toJSON());
  emitToAdmins(approved ? 'payment_verified' : 'payment_rejected', payment.toJSON());

  return payment;
};

const submitPaymentProof = async ({ paymentId, userId, imagePath, senderName, notes }) => {
  const payment = await Payment.findByPk(paymentId);
  if (!payment) {
    const err = new Error('Payment not found.');
    err.statusCode = 404;
    throw err;
  }
  if (payment.user_id !== userId) {
    const err = new Error('You cannot upload proof for another user payment.');
    err.statusCode = 403;
    throw err;
  }
  if (payment.status === 'Paid') {
    const err = new Error('Payment has already been verified.');
    err.statusCode = 400;
    throw err;
  }

  const proof = await PaymentProof.create({
    payment_id: payment.id,
    user_id: userId,
    image_path: imagePath,
    sender_name: senderName || null,
    notes: notes || null,
  });

  await payment.update({ status: 'Pending' });

  await notifyAdmins({
    type: 'payment_received',
    title: 'Payment Proof Uploaded',
    message: `Payment proof uploaded for ${payment.transaction_ref}. Please review and verify.`,
    referenceType: 'payment',
    referenceId: payment.id,
  });

  return { payment, proof };
};

const refundPayment = async ({ paymentId, adminId, amount, reason }) => {
  const payment = await Payment.findByPk(paymentId);
  if (!payment) {
    const err = new Error('Payment not found.');
    err.statusCode = 404;
    throw err;
  }
  if (payment.status !== 'Paid') {
    const err = new Error('Only verified Paid transactions can be refunded.');
    err.statusCode = 400;
    throw err;
  }

  const refundAmount = Math.min(parseFloat(payment.amount), parseFloat(amount || payment.amount));

  const refund = await sequelize.transaction(async (t) => {
    const rec = await Refund.create(
      {
        payment_id: payment.id,
        order_id: payment.order_id,
        processed_by: adminId,
        amount: refundAmount,
        reason: reason || 'Admin processed refund',
        status: 'Completed',
        refunded_at: new Date(),
      },
      { transaction: t }
    );
    await payment.update({ status: 'Refunded' }, { transaction: t });
    return rec;
  });

  await createNotification({
    userId: payment.user_id,
    type: 'payment_refunded',
    title: 'Payment Refunded',
    message: `Payment ${payment.transaction_ref} has been refunded.`,
    referenceType: 'payment',
    referenceId: payment.id,
  });

  return refund;
};

module.exports = {
  createPaymentTransaction,
  verifyMidtransSignature,
  verifyXenditSignature,
  processGatewayWebhook,
  verifyManualPayment,
  submitPaymentProof,
  refundPayment,
};
