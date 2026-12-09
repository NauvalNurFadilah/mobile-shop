const { errorResponse } = require('../utils/responseHandler');

const notFoundHandler = (req, res) => {
  return errorResponse(res, `Route not found: ${req.method} ${req.originalUrl}`, 404);
};

const errorHandler = (err, _req, res, _next) => {
  if (err.name === 'MulterError') {
    return errorResponse(res, `Upload error: ${err.message}`, 400);
  }
  if (err.name === 'SequelizeValidationError' || err.name === 'SequelizeUniqueConstraintError') {
    const messages = err.errors ? err.errors.map((e) => e.message) : [err.message];
    return errorResponse(res, messages[0] || 'Database validation error.', 400, messages);
  }
  const statusCode = err.statusCode || 500;
  const message = statusCode >= 500 && process.env.NODE_ENV === 'production'
    ? 'Internal server error.'
    : err.message || 'Internal server error.';
  return errorResponse(res, message, statusCode);
};

module.exports = {
  notFoundHandler,
  errorHandler,
};
