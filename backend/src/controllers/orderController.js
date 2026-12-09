const { Order, Service, OrderStatusLog, Payment, User } = require('../models');
const orderService = require('../services/orderService');
const { calculateOrderPricing } = require('../services/pricingService');
const { successResponse, errorResponse } = require('../utils/responseHandler');
const { toPublicUploadPath } = require('../middleware/uploadMiddleware');
const { sanitizePagination } = require('../utils/validators');

const previewPricing = async (req, res, next) => {
  try {
    const { service_id, weight_kg, items, include_delivery } = req.body;
    const pricing = await calculateOrderPricing({
      serviceId: service_id,
      weightKg: weight_kg,
      items: Array.isArray(items) ? items : [],
      includeDelivery: include_delivery !== false,
    });

    return successResponse(res, 'Pricing calculated.', {
      service_id: pricing.service.id,
      service_name: pricing.service.name,
      total_clothes: pricing.totalClothes,
      weight_kg: pricing.weightKg,
      price_per_kg: pricing.pricePerKg,
      laundry_subtotal: pricing.laundrySubtotal,
      additional_service_fee: pricing.additionalServiceFee,
      delivery_fee: pricing.deliveryFee,
      total_price: pricing.totalPrice,
      items: pricing.resolvedItems,
    });
  } catch (err) {
    return next(err);
  }
};

const createOrder = async (req, res, next) => {
  try {
    let parsedItems = req.body.items || [];
    if (typeof parsedItems === 'string') {
      try {
        parsedItems = JSON.parse(parsedItems);
      } catch (_) {
        parsedItems = [];
      }
    }

    const payload = {
      ...req.body,
      items: Array.isArray(parsedItems) ? parsedItems : [],
    };

    const clothesPhotoPath = req.file ? toPublicUploadPath('orders', req.file.filename) : null;
    const result = await orderService.createOrderWithTransaction({
      userId: req.user.id,
      payload,
      clothesPhotoPath,
    });

    return successResponse(res, 'Order created successfully.', result, 201);
  } catch (err) {
    return next(err);
  }
};

const getOrders = async (req, res, next) => {
  try {
    const { page, limit, offset } = sanitizePagination(req.query);
    const isAdmin = req.userRole === 'admin' || req.userRole === 'super_admin';
    const where = isAdmin ? {} : { user_id: req.user.id };

    if (req.query.status) {
      where.status = req.query.status;
    }

    const { count, rows } = await Order.findAndCountAll({
      where,
      include: [
        { model: User, as: 'user', attributes: ['id', 'full_name', 'username', 'email', 'phone_number'] },
        { model: Service, as: 'service', attributes: ['id', 'name', 'price_per_kg'] },
        { model: Payment, as: 'payments' },
      ],
      order: [['created_at', 'DESC']],
      limit,
      offset,
    });

    return successResponse(res, 'Orders retrieved.', rows, 200, {
      total: count,
      page,
      limit,
      totalPages: Math.ceil(count / limit),
    });
  } catch (err) {
    return next(err);
  }
};

const getOrderById = async (req, res, next) => {
  try {
    const order = await orderService.getOrderDetailById(req.params.id);
    if (!order) {
      return errorResponse(res, 'Order not found.', 404);
    }
    const isAdmin = req.userRole === 'admin' || req.userRole === 'super_admin';
    if (!isAdmin && order.user_id !== req.user.id) {
      return errorResponse(res, 'Access denied to this order.', 403);
    }
    return successResponse(res, 'Order detail retrieved.', order);
  } catch (err) {
    return next(err);
  }
};

const getOrderHistory = async (req, res, next) => {
  try {
    const order = await Order.findByPk(req.params.id);
    if (!order) {
      return errorResponse(res, 'Order not found.', 404);
    }
    const isAdmin = req.userRole === 'admin' || req.userRole === 'super_admin';
    if (!isAdmin && order.user_id !== req.user.id) {
      return errorResponse(res, 'Access denied.', 403);
    }

    const logs = await OrderStatusLog.findAll({
      where: { order_id: order.id },
      include: [{ model: User, as: 'changedByUser', attributes: ['id', 'full_name', 'username'] }],
      order: [['created_at', 'ASC']],
    });

    return successResponse(res, 'Order status history retrieved.', {
      order_id: order.id,
      order_code: order.order_code,
      current_status: order.status,
      estimated_completion_at: order.estimated_completion_at,
      history: logs,
    });
  } catch (err) {
    return next(err);
  }
};

const updateOrderStatus = async (req, res, next) => {
  try {
    const { status, notes, estimated_completion_at } = req.body;
    const updated = await orderService.updateOrderStatus({
      orderId: req.params.id,
      status,
      notes,
      adminId: req.user.id,
      estimatedCompletionAt: estimated_completion_at,
    });
    return successResponse(res, 'Order status updated.', updated);
  } catch (err) {
    return next(err);
  }
};

const updateOrderSchedule = async (req, res, next) => {
  try {
    const { estimated_completion_at, delivery_schedule, processing_notes } = req.body;
    const updated = await orderService.updateOrderSchedule({
      orderId: req.params.id,
      estimatedCompletionAt: estimated_completion_at,
      deliverySchedule: delivery_schedule,
      processingNotes: processing_notes,
      adminId: req.user.id,
    });
    return successResponse(res, 'Estimated completion schedule updated.', updated);
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  previewPricing,
  createOrder,
  getOrders,
  getOrderById,
  getOrderHistory,
  updateOrderStatus,
  updateOrderSchedule,
};
