const bcrypt = require('bcryptjs');
const { Op } = require('sequelize');
const {
  User,
  Role,
  Order,
  Service,
  Payment,
  PaymentMethod,
  PaymentProof,
  Refund,
  Post,
  Comment,
  Report,
  Setting,
} = require('../models');
const { successResponse, errorResponse } = require('../utils/responseHandler');
const { sanitizePagination } = require('../utils/validators');

const getAdminDashboard = async (_req, res, next) => {
  try {
    const [
      totalUsers,
      orders,
      paidPayments,
      pendingPayments,
      services,
    ] = await Promise.all([
      User.count(),
      Order.findAll({
        include: [{ model: Service, as: 'service', attributes: ['id', 'name'] }],
        order: [['created_at', 'DESC']],
      }),
      Payment.findAll({ where: { status: 'Paid' }, order: [['paid_at', 'ASC']] }),
      Payment.count({ where: { status: { [Op.in]: ['Unpaid', 'Pending'] } } }),
      Service.findAll({ attributes: ['id', 'name'] }),
    ]);

    const totalOrders = orders.length;
    const pendingOrders = orders.filter((o) => o.status === 'Pending').length;
    const completedOrders = orders.filter((o) => o.status === 'Completed').length;
    const cancelledOrders = orders.filter((o) => o.status === 'Cancelled').length;
    const processingOrders = totalOrders - pendingOrders - completedOrders - cancelledOrders;

    const totalRevenue = paidPayments.reduce((sum, p) => sum + parseFloat(p.amount || 0), 0);

    // Build daily revenue (last 7 days)
    const now = new Date();
    const dailyRevenue = [];
    for (let i = 6; i >= 0; i--) {
      const d = new Date(now);
      d.setDate(d.getDate() - i);
      const key = d.toISOString().slice(0, 10);
      const dayTotal = paidPayments
        .filter((p) => (p.paid_at || p.created_at).toISOString().slice(0, 10) === key)
        .reduce((sum, p) => sum + parseFloat(p.amount || 0), 0);
      dailyRevenue.push({ date: key, revenue: Number(dayTotal.toFixed(2)) });
    }

    // Weekly revenue (last 4 weeks)
    const weeklyRevenue = [];
    for (let w = 3; w >= 0; w--) {
      const end = new Date(now);
      end.setDate(end.getDate() - w * 7);
      const start = new Date(end);
      start.setDate(start.getDate() - 7);
      const weekTotal = paidPayments
        .filter((p) => {
          const dt = new Date(p.paid_at || p.created_at);
          return dt >= start && dt <= end;
        })
        .reduce((sum, p) => sum + parseFloat(p.amount || 0), 0);
      weeklyRevenue.push({ label: `W-${w === 0 ? 'Current' : w}`, revenue: Number(weekTotal.toFixed(2)) });
    }

    // Monthly revenue (last 6 months)
    const monthlyRevenue = [];
    for (let m = 5; m >= 0; m--) {
      const dt = new Date(now.getFullYear(), now.getMonth() - m, 1);
      const ym = dt.toISOString().slice(0, 7);
      const monthTotal = paidPayments
        .filter((p) => (p.paid_at || p.created_at).toISOString().slice(0, 7) === ym)
        .reduce((sum, p) => sum + parseFloat(p.amount || 0), 0);
      monthlyRevenue.push({ month: ym, revenue: Number(monthTotal.toFixed(2)) });
    }

    // Popular services
    const serviceCounts = {};
    for (const s of services) {
      serviceCounts[s.name] = 0;
    }
    for (const o of orders) {
      const name = o.service ? o.service.name : 'Other';
      serviceCounts[name] = (serviceCounts[name] || 0) + 1;
    }
    const popularServices = Object.entries(serviceCounts)
      .map(([name, count]) => ({ name, count }))
      .sort((a, b) => b.count - a.count);

    return successResponse(res, 'Admin dashboard retrieved.', {
      statistics: {
        total_users: totalUsers,
        total_orders: totalOrders,
        pending_orders: pendingOrders,
        processing_orders: processingOrders,
        completed_orders: completedOrders,
        cancelled_orders: cancelledOrders,
        total_revenue: Number(totalRevenue.toFixed(2)),
        pending_payments: pendingPayments,
      },
      charts: {
        daily_revenue: dailyRevenue,
        weekly_revenue: weeklyRevenue,
        monthly_revenue: monthlyRevenue,
        popular_services: popularServices,
        order_status_breakdown: {
          pending: pendingOrders,
          processing: processingOrders,
          completed: completedOrders,
          cancelled: cancelledOrders,
        },
      },
      recent_orders: orders.slice(0, 8),
    });
  } catch (err) {
    return next(err);
  }
};

const listUsers = async (req, res, next) => {
  try {
    const { page, limit, offset } = sanitizePagination(req.query);
    const where = {};
    if (req.query.search) {
      where[Op.or] = [
        { full_name: { [Op.like]: `%${req.query.search}%` } },
        { username: { [Op.like]: `%${req.query.search}%` } },
        { email: { [Op.like]: `%${req.query.search}%` } },
      ];
    }
    if (req.query.is_active !== undefined && req.query.is_active !== '') {
      where.is_active = req.query.is_active === 'true';
    }

    const { count, rows } = await User.findAndCountAll({
      where,
      include: [
        { model: Role, as: 'role', attributes: ['id', 'name'] },
        { model: Order, as: 'orders', attributes: ['id'] },
      ],
      order: [['created_at', 'DESC']],
      limit,
      offset,
      distinct: true,
    });

    const formatted = rows.map((u) => {
      const json = u.toJSON();
      return {
        ...json,
        role: json.role ? json.role.name : 'user',
        total_orders: (json.orders || []).length,
        orders: undefined,
      };
    });

    return successResponse(res, 'Users retrieved.', formatted, 200, {
      total: count,
      page,
      limit,
      totalPages: Math.ceil(count / limit),
    });
  } catch (err) {
    return next(err);
  }
};

const getUserDetail = async (req, res, next) => {
  try {
    const user = await User.findByPk(req.params.id, {
      include: [{ model: Role, as: 'role', attributes: ['id', 'name'] }],
    });
    if (!user) return errorResponse(res, 'User not found.', 404);

    const [orders, payments] = await Promise.all([
      Order.findAll({
        where: { user_id: user.id },
        include: [{ model: Service, as: 'service', attributes: ['id', 'name'] }],
        order: [['created_at', 'DESC']],
      }),
      Payment.findAll({
        where: { user_id: user.id },
        order: [['created_at', 'DESC']],
      }),
    ]);

    return successResponse(res, 'User detail retrieved.', {
      user: { ...user.toJSON(), role: user.role ? user.role.name : 'user' },
      orders,
      payments,
    });
  } catch (err) {
    return next(err);
  }
};

const updateUser = async (req, res, next) => {
  try {
    const user = await User.findByPk(req.params.id, {
      include: [{ model: Role, as: 'role', attributes: ['id', 'name'] }],
    });
    if (!user) return errorResponse(res, 'User not found.', 404);

    const updates = {};
    if (req.body.full_name !== undefined) updates.full_name = req.body.full_name;
    if (req.body.phone_number !== undefined) updates.phone_number = req.body.phone_number;
    if (req.body.address !== undefined) updates.address = req.body.address;
    if (req.body.bio !== undefined) updates.bio = req.body.bio;
    if (req.body.is_active !== undefined) updates.is_active = Boolean(req.body.is_active);

    // Only Super Admin can change roles
    if (req.body.role && req.userRole === 'super_admin') {
      const targetRole = await Role.findOne({ where: { name: req.body.role } });
      if (targetRole) updates.role_id = targetRole.id;
    }

    await user.update(updates);
    return successResponse(res, 'User updated.', user);
  } catch (err) {
    return next(err);
  }
};

const createAdminAccount = async (req, res, next) => {
  try {
    const { full_name, username, email, phone_number, password, role_name } = req.body;
    const targetRoleName = role_name === 'super_admin' ? 'super_admin' : 'admin';

    const existing = await User.unscoped().findOne({
      where: {
        [Op.or]: [
          { email: email.trim().toLowerCase() },
          { username: username.trim().toLowerCase() },
        ],
      },
    });
    if (existing) {
      return errorResponse(res, 'Email or username already exists.', 409);
    }

    const [role] = await Role.findOrCreate({
      where: { name: targetRoleName },
      defaults: { name: targetRoleName },
    });

    const passwordHash = await bcrypt.hash(password, 12);
    const admin = await User.create({
      role_id: role.id,
      full_name: full_name.trim(),
      username: username.trim().toLowerCase(),
      email: email.trim().toLowerCase(),
      phone_number: phone_number || '+628110000000',
      password_hash: passwordHash,
      is_active: true,
      email_verified: true,
    });

    return successResponse(res, 'Admin account created.', {
      id: admin.id,
      full_name: admin.full_name,
      username: admin.username,
      email: admin.email,
      role: targetRoleName,
    }, 201);
  } catch (err) {
    return next(err);
  }
};

const listAllOrders = async (req, res, next) => {
  try {
    const { page, limit, offset } = sanitizePagination(req.query);
    const where = {};
    if (req.query.status) where.status = req.query.status;
    if (req.query.search) {
      where[Op.or] = [
        { order_code: { [Op.like]: `%${req.query.search}%` } },
        { customer_name: { [Op.like]: `%${req.query.search}%` } },
      ];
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

    return successResponse(res, 'All orders retrieved.', rows, 200, {
      total: count,
      page,
      limit,
      totalPages: Math.ceil(count / limit),
    });
  } catch (err) {
    return next(err);
  }
};

const listAllPayments = async (req, res, next) => {
  try {
    const where = {};
    if (req.query.status) where.status = req.query.status;
    if (req.query.method_code) where.method_code = req.query.method_code.toUpperCase();

    const payments = await Payment.findAll({
      where,
      include: [
        { model: User, as: 'user', attributes: ['id', 'full_name', 'username', 'email'] },
        { model: Order, as: 'order', attributes: ['id', 'order_code', 'status', 'total_price'] },
        { model: PaymentMethod, as: 'paymentMethod' },
        { model: PaymentProof, as: 'proofs' },
      ],
      order: [['created_at', 'DESC']],
    });
    return successResponse(res, 'All payments retrieved.', payments);
  } catch (err) {
    return next(err);
  }
};

const getRevenueReport = async (req, res, next) => {
  try {
    const { search, method_code, start_date, end_date, export_csv } = req.query;

    const allPayments = await Payment.findAll({
      include: [
        { model: User, as: 'user', attributes: ['id', 'full_name', 'username'] },
        { model: Order, as: 'order', attributes: ['id', 'order_code'] },
      ],
      order: [['created_at', 'DESC']],
    });

    const refunds = await Refund.findAll({ where: { status: 'Completed' } });
    const totalRefunded = refunds.reduce((sum, r) => sum + parseFloat(r.amount || 0), 0);

    // Revenue only includes verified Paid payments
    const paidPayments = allPayments.filter((p) => p.status === 'Paid');

    const now = new Date();
    const todayKey = now.toISOString().slice(0, 10);
    const weekAgo = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
    const monthPrefix = now.toISOString().slice(0, 7);

    const totalRevenue = paidPayments.reduce((sum, p) => sum + parseFloat(p.amount || 0), 0);
    const todayRevenue = paidPayments
      .filter((p) => (p.paid_at || p.created_at).toISOString().slice(0, 10) === todayKey)
      .reduce((sum, p) => sum + parseFloat(p.amount || 0), 0);
    const weeklyRevenue = paidPayments
      .filter((p) => new Date(p.paid_at || p.created_at) >= weekAgo)
      .reduce((sum, p) => sum + parseFloat(p.amount || 0), 0);
    const monthlyRevenue = paidPayments
      .filter((p) => (p.paid_at || p.created_at).toISOString().slice(0, 7) === monthPrefix)
      .reduce((sum, p) => sum + parseFloat(p.amount || 0), 0);

    let filtered = allPayments;
    if (method_code) {
      filtered = filtered.filter((p) => p.method_code.toUpperCase() === method_code.toUpperCase());
    }
    if (search) {
      const q = search.toLowerCase();
      filtered = filtered.filter(
        (p) =>
          p.transaction_ref.toLowerCase().includes(q) ||
          (p.order && p.order.order_code.toLowerCase().includes(q)) ||
          (p.user && p.user.full_name.toLowerCase().includes(q))
      );
    }
    if (start_date) {
      const sDate = new Date(start_date);
      filtered = filtered.filter((p) => new Date(p.created_at) >= sDate);
    }
    if (end_date) {
      const eDate = new Date(end_date);
      eDate.setHours(23, 59, 59, 999);
      filtered = filtered.filter((p) => new Date(p.created_at) <= eDate);
    }

    if (export_csv === 'true') {
      const header = 'Transaction Ref,Order Code,Customer,Method,Amount,Status,Paid At\n';
      const csvRows = filtered
        .map((p) =>
          [
            p.transaction_ref,
            p.order ? p.order.order_code : '',
            p.user ? `"${p.user.full_name.replace(/"/g, '""')}"` : '',
            p.method_code,
            p.amount,
            p.status,
            p.paid_at ? p.paid_at.toISOString() : '',
          ].join(',')
        )
        .join('\n');
      res.setHeader('Content-Type', 'text/csv');
      res.setHeader('Content-Disposition', 'attachment; filename="demo-cinax-revenue.csv"');
      return res.status(200).send(header + csvRows);
    }

    return successResponse(res, 'Revenue report retrieved.', {
      summary: {
        total_revenue: Number(totalRevenue.toFixed(2)),
        today_revenue: Number(todayRevenue.toFixed(2)),
        weekly_revenue: Number(weeklyRevenue.toFixed(2)),
        monthly_revenue: Number(monthlyRevenue.toFixed(2)),
        successful_transactions: paidPayments.length,
        pending_transactions: allPayments.filter((p) => ['Unpaid', 'Pending'].includes(p.status)).length,
        failed_transactions: allPayments.filter((p) => ['Failed', 'Rejected'].includes(p.status)).length,
        refunded_transactions: allPayments.filter((p) => p.status === 'Refunded').length,
        total_refunded_amount: Number(totalRefunded.toFixed(2)),
      },
      transactions: filtered,
    });
  } catch (err) {
    return next(err);
  }
};

const getReports = async (_req, res, next) => {
  try {
    const reports = await Report.findAll({
      include: [
        { model: User, as: 'reporter', attributes: ['id', 'full_name', 'username'] },
      ],
      order: [['created_at', 'DESC']],
    });
    return successResponse(res, 'Reports retrieved.', reports);
  } catch (err) {
    return next(err);
  }
};

const resolveReport = async (req, res, next) => {
  try {
    const report = await Report.findByPk(req.params.id);
    if (!report) return errorResponse(res, 'Report not found.', 404);

    const { status, hide_content } = req.body;
    await report.update({
      status: status || 'resolved',
      reviewed_by: req.user.id,
    });

    if (hide_content) {
      if (report.target_type === 'post') {
        await Post.update({ is_hidden: true }, { where: { id: report.target_id } });
      } else {
        await Comment.update({ is_hidden: true }, { where: { id: report.target_id } });
      }
    }

    return successResponse(res, 'Report updated.', report);
  } catch (err) {
    return next(err);
  }
};

const updateSystemSettings = async (req, res, next) => {
  try {
    const entries = req.body.settings || req.body;
    for (const [key, value] of Object.entries(entries)) {
      const [setting, created] = await Setting.findOrCreate({
        where: { user_id: null, scope: 'system', setting_key: key },
        defaults: {
          user_id: null,
          scope: 'system',
          setting_key: key,
          setting_value: String(value),
        },
      });
      if (!created) {
        await setting.update({ setting_value: String(value) });
      }
    }
    return successResponse(res, 'System settings updated.');
  } catch (err) {
    return next(err);
  }
};

const updatePaymentMethodConfig = async (req, res, next) => {
  try {
    const method = await PaymentMethod.findByPk(req.params.id);
    if (!method) return errorResponse(res, 'Payment method not found.', 404);

    const updates = {};
    if (req.body.account_name !== undefined) updates.account_name = req.body.account_name;
    if (req.body.account_number !== undefined) updates.account_number = req.body.account_number;
    if (req.body.instructions !== undefined) updates.instructions = req.body.instructions;
    if (req.body.provider_type !== undefined) updates.provider_type = req.body.provider_type;
    if (req.body.is_active !== undefined) updates.is_active = Boolean(req.body.is_active);

    await method.update(updates);
    return successResponse(res, 'Payment method updated.', method);
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  getAdminDashboard,
  listUsers,
  getUserDetail,
  updateUser,
  createAdminAccount,
  listAllOrders,
  listAllPayments,
  getRevenueReport,
  getReports,
  resolveReport,
  updateSystemSettings,
  updatePaymentMethodConfig,
};
