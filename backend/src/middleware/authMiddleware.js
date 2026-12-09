const jwt = require('jsonwebtoken');
const env = require('../config/environment');
const { User, Role } = require('../models');
const { errorResponse } = require('../utils/responseHandler');

const authenticate = async (req, res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return errorResponse(res, 'Authentication token is required.', 401);
    }

    const token = authHeader.split(' ')[1];
    const decoded = jwt.verify(token, env.jwt.secret);

    const user = await User.findByPk(decoded.userId, {
      include: [{ model: Role, as: 'role', attributes: ['id', 'name'] }],
    });

    if (!user) {
      return errorResponse(res, 'User account not found.', 401);
    }
    if (!user.is_active) {
      return errorResponse(res, 'Account has been deactivated. Please contact support.', 403);
    }

    req.user = user;
    req.userRole = user.role ? user.role.name : 'user';
    return next();
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      return errorResponse(res, 'Access token expired.', 401);
    }
    return errorResponse(res, 'Invalid authentication token.', 401);
  }
};

const optionalAuth = async (req, _res, next) => {
  try {
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return next();
    }
    const token = authHeader.split(' ')[1];
    const decoded = jwt.verify(token, env.jwt.secret);
    const user = await User.findByPk(decoded.userId, {
      include: [{ model: Role, as: 'role', attributes: ['id', 'name'] }],
    });
    if (user && user.is_active) {
      req.user = user;
      req.userRole = user.role ? user.role.name : 'user';
    }
  } catch (_) {
    // Ignore invalid optional token
  }
  return next();
};

module.exports = {
  authenticate,
  optionalAuth,
};
