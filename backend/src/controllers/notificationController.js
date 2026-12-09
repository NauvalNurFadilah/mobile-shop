const { Notification } = require('../models');
const { successResponse, errorResponse } = require('../utils/responseHandler');

const listNotifications = async (req, res, next) => {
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

const markRead = async (req, res, next) => {
  try {
    const notif = await Notification.findOne({
      where: { id: req.params.id, user_id: req.user.id },
    });
    if (!notif) return errorResponse(res, 'Notification not found.', 404);
    await notif.update({ is_read: true });
    return successResponse(res, 'Notification marked as read.', notif);
  } catch (err) {
    return next(err);
  }
};

const markAllRead = async (req, res, next) => {
  try {
    await Notification.update(
      { is_read: true },
      { where: { user_id: req.user.id, is_read: false } }
    );
    return successResponse(res, 'All notifications marked as read.');
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  listNotifications,
  markRead,
  markAllRead,
};
