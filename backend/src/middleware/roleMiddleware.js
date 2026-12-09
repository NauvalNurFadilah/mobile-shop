const { errorResponse } = require('../utils/responseHandler');

const requireRole = (...allowedRoles) => {
  return (req, res, next) => {
    if (!req.user || !req.userRole) {
      return errorResponse(res, 'Authentication required.', 401);
    }
    if (!allowedRoles.includes(req.userRole)) {
      return errorResponse(res, 'Access denied. Insufficient permissions.', 403);
    }
    return next();
  };
};

const requireAdmin = requireRole('admin', 'super_admin');
const requireSuperAdmin = requireRole('super_admin');

module.exports = {
  requireRole,
  requireAdmin,
  requireSuperAdmin,
};
