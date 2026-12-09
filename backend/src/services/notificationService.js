const { Notification, User, Role } = require('../models');
const { emitToUser, emitToAdmins } = require('../sockets/socketHandler');

const createNotification = async ({
  userId,
  type,
  title,
  message,
  referenceType = null,
  referenceId = null,
  transaction = null,
}) => {
  const notification = await Notification.create(
    {
      user_id: userId,
      type,
      title,
      message,
      reference_type: referenceType,
      reference_id: referenceId,
      is_read: false,
    },
    transaction ? { transaction } : {}
  );

  emitToUser(userId, 'new_notification', notification.toJSON());
  return notification;
};

const notifyAdmins = async ({ type, title, message, referenceType = null, referenceId = null }) => {
  const adminUsers = await User.findAll({
    include: [
      {
        model: Role,
        as: 'role',
        where: { name: ['admin', 'super_admin'] },
      },
    ],
    where: { is_active: true },
  });

  const created = [];
  for (const admin of adminUsers) {
    const notif = await Notification.create({
      user_id: admin.id,
      type,
      title,
      message,
      reference_type: referenceType,
      reference_id: referenceId,
      is_read: false,
    });
    emitToUser(admin.id, 'new_notification', notif.toJSON());
    created.push(notif);
  }

  emitToAdmins('admin_notification', { type, title, message, referenceType, referenceId });
  return created;
};

module.exports = {
  createNotification,
  notifyAdmins,
};
