const { Op } = require('sequelize');
const {
  Order,
  Service,
  Payment,
  PaymentMethod,
  Notification,
  Post,
  Setting,
} = require('../models');
const { successResponse, errorResponse } = require('../utils/responseHandler');
const { sanitizePagination } = require('../utils/validators');

const getDashboard = async (req, res, next) => {
  try {
    const userId = req.user.id;

    const orders = await Order.findAll({
      where: { user_id: userId },
      include: [
        { model: Service, as: 'service', attributes: ['id', 'name', 'price_per_kg'] },
        { model: Payment, as: 'payments', attributes: ['id', 'status', 'amount', 'method_code'] },
      ],
      order: [['created_at', 'DESC']],
    });

    const totalOrders = orders.length;
    const completedOrders = orders.filter((o) => o.status === 'Completed').length;
    const activeOrders = orders.filter(
      (o) => !['Completed', 'Cancelled'].includes(o.status)
    ).length;
    const totalClothes = orders.reduce((sum, o) => sum + (o.total_clothes || 0), 0);
    const totalWeight = Number(
      orders.reduce((sum, o) => sum + parseFloat(o.weight_kg || 0), 0).toFixed(2)
    );

    const payments = await Payment.findAll({
      where: { user_id: userId },
      include: [{ model: Order, as: 'order', attributes: ['id', 'order_code'] }],
      order: [['created_at', 'DESC']],
    });

    const pendingPayments = payments.filter((p) => ['Unpaid', 'Pending'].includes(p.status)).length;
    const completedPayments = payments.filter((p) => p.status === 'Paid').length;

    const recentCommunity = await Post.findAll({
      where: { user_id: userId, is_hidden: false },
      order: [['created_at', 'DESC']],
      limit: 5,
    });

    const unreadNotifications = await Notification.count({
      where: { user_id: userId, is_read: false },
    });

    return successResponse(res, 'User dashboard retrieved.', {
      statistics: {
        total_orders: totalOrders,
        active_orders: activeOrders,
        completed_orders: completedOrders,
        total_clothes: totalClothes,
        total_weight_kg: totalWeight,
        pending_payments: pendingPayments,
        completed_payments: completedPayments,
        unread_notifications: unreadNotifications,
      },
      recent_orders: orders.slice(0, 5),
      recent_payments: payments.slice(0, 5),
      recent_community: recentCommunity,
    });
  } catch (err) {
    return next(err);
  }
};

const getUserOrders = async (req, res, next) => {
  try {
    const { page, limit, offset } = sanitizePagination(req.query);
    const where = { user_id: req.user.id };
    if (req.query.status) {
      where.status = req.query.status;
    }

    const { count, rows } = await Order.findAndCountAll({
      where,
      include: [
        { model: Service, as: 'service', attributes: ['id', 'name', 'price_per_kg'] },
        { model: Payment, as: 'payments' },
      ],
      order: [['created_at', 'DESC']],
      limit,
      offset,
    });

    return successResponse(res, 'User orders retrieved.', rows, 200, {
      total: count,
      page,
      limit,
      totalPages: Math.ceil(count / limit),
    });
  } catch (err) {
    return next(err);
  }
};

const getUserPayments = async (req, res, next) => {
  try {
    const payments = await Payment.findAll({
      where: { user_id: req.user.id },
      include: [
        { model: Order, as: 'order', attributes: ['id', 'order_code', 'status', 'total_price'] },
        { model: PaymentMethod, as: 'paymentMethod' },
      ],
      order: [['created_at', 'DESC']],
    });

    return successResponse(res, 'User payments retrieved.', payments);
  } catch (err) {
    return next(err);
  }
};

const getUserNotifications = async (req, res, next) => {
  try {
    const notifications = await Notification.findAll({
      where: { user_id: req.user.id },
      order: [['created_at', 'DESC']],
      limit: 50,
    });
    const unreadCount = await Notification.count({
      where: { user_id: req.user.id, is_read: false },
    });
    return successResponse(res, 'Notifications retrieved.', {
      notifications,
      unread_count: unreadCount,
    });
  } catch (err) {
    return next(err);
  }
};

const markNotificationRead = async (req, res, next) => {
  try {
    const notif = await Notification.findOne({
      where: { id: req.params.id, user_id: req.user.id },
    });
    if (!notif) {
      return errorResponse(res, 'Notification not found.', 404);
    }
    await notif.update({ is_read: true });
    return successResponse(res, 'Notification marked as read.', notif);
  } catch (err) {
    return next(err);
  }
};

const markAllNotificationsRead = async (req, res, next) => {
  try {
    await Notification.update({ is_read: true }, { where: { user_id: req.user.id, is_read: false } });
    return successResponse(res, 'All notifications marked as read.');
  } catch (err) {
    return next(err);
  }
};

const getSettings = async (req, res, next) => {
  try {
    const userSettings = await Setting.findAll({
      where: { user_id: req.user.id, scope: 'user' },
    });
    const systemSettings = await Setting.findAll({
      where: { scope: 'system' },
    });

    const settingsMap = {};
    for (const s of systemSettings) {
      settingsMap[s.setting_key] = s.setting_value;
    }
    for (const u of userSettings) {
      settingsMap[u.setting_key] = u.setting_value;
    }

    return successResponse(res, 'Settings retrieved.', {
      settings: settingsMap,
      user_settings: userSettings,
    });
  } catch (err) {
    return next(err);
  }
};

const updateSettings = async (req, res, next) => {
  try {
    const entries = req.body.settings || req.body;
    if (!entries || typeof entries !== 'object') {
      return errorResponse(res, 'Invalid settings payload.', 400);
    }

    for (const [key, value] of Object.entries(entries)) {
      const [setting, created] = await Setting.findOrCreate({
        where: { user_id: req.user.id, scope: 'user', setting_key: key },
        defaults: {
          user_id: req.user.id,
          scope: 'user',
          setting_key: key,
          setting_value: String(value),
        },
      });
      if (!created) {
        await setting.update({ setting_value: String(value) });
      }
    }

    return successResponse(res, 'Settings updated successfully.');
  } catch (err) {
    return next(err);
  }
};

const getPaymentMethodPreferences = async (req, res, next) => {
  try {
    const methods = await PaymentMethod.findAll({
      where: { is_active: true },
      order: [['id', 'ASC']],
    });
    const pref = await Setting.findOne({
      where: { user_id: req.user.id, scope: 'user', setting_key: 'preferred_payment_method' },
    });

    return successResponse(res, 'Payment methods retrieved.', {
      methods,
      preferred_method: pref ? pref.setting_value : 'QRIS',
    });
  } catch (err) {
    return next(err);
  }
};

const updatePaymentMethodPreferences = async (req, res, next) => {
  try {
    const { preferred_method } = req.body;
    if (!preferred_method) {
      return errorResponse(res, 'Preferred payment method code is required.', 422);
    }

    const method = await PaymentMethod.findOne({
      where: { code: preferred_method.toUpperCase(), is_active: true },
    });
    if (!method) {
      return errorResponse(res, 'Invalid payment method.', 404);
    }

    const [setting, created] = await Setting.findOrCreate({
      where: { user_id: req.user.id, scope: 'user', setting_key: 'preferred_payment_method' },
      defaults: {
        user_id: req.user.id,
        scope: 'user',
        setting_key: 'preferred_payment_method',
        setting_value: method.code,
      },
    });
    if (!created) {
      await setting.update({ setting_value: method.code });
    }

    return successResponse(res, 'Preferred payment method saved.', {
      preferred_method: method.code,
    });
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  getDashboard,
  getUserOrders,
  getUserPayments,
  getUserNotifications,
  markNotificationRead,
  markAllNotificationsRead,
  getSettings,
  updateSettings,
  getPaymentMethodPreferences,
  updatePaymentMethodPreferences,
};
