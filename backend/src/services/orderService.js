const {
  sequelize,
  Order,
  OrderItem,
  OrderStatusLog,
  Payment,
  Service,
  User,
  PaymentMethod,
} = require('../models');
const { calculateOrderPricing } = require('./pricingService');
const { generateOrderCode, generateTransactionRef } = require('../utils/generateOrderId');
const { createNotification, notifyAdmins } = require('./notificationService');
const { emitToUser, emitToAdmins } = require('../sockets/socketHandler');
const { ORDER_STATUSES } = require('../utils/validators');

const createOrderWithTransaction = async ({ userId, payload, clothesPhotoPath = null }) => {
  const pricing = await calculateOrderPricing({
    serviceId: payload.service_id,
    weightKg: payload.weight_kg,
    items: payload.items || [],
    includeDelivery: payload.include_delivery !== false,
  });

  const result = await sequelize.transaction(async (t) => {
    const maxId = (await Order.max('id', { paranoid: false, transaction: t })) || 0;
    const orderCode = generateOrderCode(maxId + 1);

    const estimatedAt = new Date(Date.now() + pricing.service.duration_hours * 60 * 60 * 1000);

    const order = await Order.create(
      {
        order_code: orderCode,
        user_id: userId,
        service_id: pricing.service.id,
        customer_name: payload.customer_name,
        phone_number: payload.phone_number,
        total_clothes: pricing.totalClothes,
        weight_kg: pricing.weightKg,
        price_per_kg: pricing.pricePerKg,
        laundry_subtotal: pricing.laundrySubtotal,
        additional_service_fee: pricing.additionalServiceFee,
        delivery_fee: pricing.deliveryFee,
        total_price: pricing.totalPrice,
        status: 'Pending',
        pickup_address: payload.pickup_address,
        pickup_latitude: payload.pickup_latitude || null,
        pickup_longitude: payload.pickup_longitude || null,
        pickup_date: payload.pickup_date || null,
        pickup_time: payload.pickup_time || null,
        delivery_address: payload.delivery_address || payload.pickup_address,
        delivery_latitude: payload.delivery_latitude || null,
        delivery_longitude: payload.delivery_longitude || null,
        delivery_schedule: payload.delivery_schedule || null,
        estimated_completion_at: estimatedAt,
        special_instructions: payload.special_instructions || null,
        clothes_photo: clothesPhotoPath,
      },
      { transaction: t }
    );

    if (pricing.resolvedItems.length > 0) {
      await OrderItem.bulkCreate(
        pricing.resolvedItems.map((item) => ({
          ...item,
          order_id: order.id,
        })),
        { transaction: t }
      );
    }

    await OrderStatusLog.create(
      {
        order_id: order.id,
        changed_by: userId,
        status: 'Pending',
        notes: 'Order submitted by customer.',
        estimated_completion_at: estimatedAt,
      },
      { transaction: t }
    );

    const defaultMethod = await PaymentMethod.findOne({
      where: { is_active: true },
      transaction: t,
    });

    const payment = await Payment.create(
      {
        transaction_ref: generateTransactionRef('PAY'),
        order_id: order.id,
        user_id: userId,
        payment_method_id: defaultMethod ? defaultMethod.id : null,
        method_code: defaultMethod ? defaultMethod.code : 'QRIS',
        provider: 'manual',
        amount: pricing.totalPrice,
        status: 'Unpaid',
      },
      { transaction: t }
    );

    return { order, payment };
  });

  const fullOrder = await getOrderDetailById(result.order.id);

  await createNotification({
    userId,
    type: 'order_created',
    title: 'Laundry Order Created',
    message: `Order ${result.order.order_code} has been created. Please complete payment.`,
    referenceType: 'order',
    referenceId: result.order.id,
  });

  await notifyAdmins({
    type: 'new_order',
    title: 'New Laundry Order',
    message: `New order ${result.order.order_code} from ${result.order.customer_name}.`,
    referenceType: 'order',
    referenceId: result.order.id,
  });

  emitToUser(userId, 'order_created', fullOrder);
  emitToAdmins('order_created', fullOrder);

  return { order: fullOrder, payment: result.payment };
};

const getOrderDetailById = async (orderId) => {
  return Order.findByPk(orderId, {
    include: [
      { model: User, as: 'user', attributes: ['id', 'full_name', 'username', 'email', 'phone_number', 'profile_photo'] },
      { model: Service, as: 'service' },
      { model: OrderItem, as: 'items' },
      {
        model: OrderStatusLog,
        as: 'statusLogs',
        include: [{ model: User, as: 'changedByUser', attributes: ['id', 'full_name', 'username'] }],
        order: [['created_at', 'DESC']],
      },
      {
        model: Payment,
        as: 'payments',
        include: [{ model: PaymentMethod, as: 'paymentMethod' }],
      },
    ],
  });
};

const updateOrderStatus = async ({ orderId, status, notes, adminId, estimatedCompletionAt }) => {
  if (!ORDER_STATUSES.includes(status)) {
    const err = new Error('Invalid order status.');
    err.statusCode = 400;
    throw err;
  }

  const order = await Order.findByPk(orderId);
  if (!order) {
    const err = new Error('Order not found.');
    err.statusCode = 404;
    throw err;
  }

  await sequelize.transaction(async (t) => {
    const updates = { status };
    if (notes !== undefined) updates.admin_notes = notes;
    if (estimatedCompletionAt) updates.estimated_completion_at = new Date(estimatedCompletionAt);

    await order.update(updates, { transaction: t });

    await OrderStatusLog.create(
      {
        order_id: order.id,
        changed_by: adminId,
        status,
        notes: notes || `Status updated to ${status}.`,
        estimated_completion_at: order.estimated_completion_at,
      },
      { transaction: t }
    );
  });

  const fullOrder = await getOrderDetailById(order.id);
  const notifType = status === 'Completed' ? 'laundry_completed' : 'order_status_updated';

  await createNotification({
    userId: order.user_id,
    type: notifType,
    title: `Order ${order.order_code}: ${status}`,
    message: notes || `Your laundry status is now "${status}".`,
    referenceType: 'order',
    referenceId: order.id,
  });

  emitToUser(order.user_id, 'order_status_updated', fullOrder);
  emitToAdmins('order_status_updated', fullOrder);

  return fullOrder;
};

const updateOrderSchedule = async ({ orderId, estimatedCompletionAt, deliverySchedule, processingNotes, adminId }) => {
  const order = await Order.findByPk(orderId);
  if (!order) {
    const err = new Error('Order not found.');
    err.statusCode = 404;
    throw err;
  }

  await sequelize.transaction(async (t) => {
    const updates = {};
    if (estimatedCompletionAt) updates.estimated_completion_at = new Date(estimatedCompletionAt);
    if (deliverySchedule !== undefined) updates.delivery_schedule = deliverySchedule;
    if (processingNotes !== undefined) updates.admin_notes = processingNotes;

    await order.update(updates, { transaction: t });

    await OrderStatusLog.create(
      {
        order_id: order.id,
        changed_by: adminId,
        status: order.status,
        notes: processingNotes || `Estimated completion schedule updated.`,
        estimated_completion_at: order.estimated_completion_at,
      },
      { transaction: t }
    );
  });

  const fullOrder = await getOrderDetailById(order.id);

  await createNotification({
    userId: order.user_id,
    type: 'order_schedule_updated',
    title: `Schedule Updated for ${order.order_code}`,
    message: `Estimated completion updated to ${order.estimated_completion_at ? new Date(order.estimated_completion_at).toLocaleString('en-US', { timeZone: 'Asia/Jakarta' }) : 'TBD'} WIB.`,
    referenceType: 'order',
    referenceId: order.id,
  });

  emitToUser(order.user_id, 'order_schedule_updated', fullOrder);
  emitToAdmins('order_schedule_updated', fullOrder);

  return fullOrder;
};

module.exports = {
  createOrderWithTransaction,
  getOrderDetailById,
  updateOrderStatus,
  updateOrderSchedule,
};
