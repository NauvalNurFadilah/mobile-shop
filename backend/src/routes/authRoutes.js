const express = require('express');
const { body } = require('express-validator');
const authController = require('../controllers/authController');
const { authenticate } = require('../middleware/authMiddleware');
const { validateRequest } = require('../middleware/validationMiddleware');
const { authLimiter } = require('../middleware/rateLimitMiddleware');

const router = express.Router();

router.post(
  '/register',
  authLimiter,
  [
    body('full_name').trim().notEmpty().withMessage('Full name is required.'),
    body('username').trim().isLength({ min: 3, max: 50 }).withMessage('Username must be 3-50 characters.'),
    body('email').isEmail().withMessage('Valid email address is required.'),
    body('phone_number').trim().notEmpty().withMessage('Phone number is required.'),
    body('password').isLength({ min: 6 }).withMessage('Password must be at least 6 characters.'),
    body('confirm_password')
      .optional()
      .custom((val, { req }) => val === req.body.password)
      .withMessage('Passwords do not match.'),
  ],
  validateRequest,
  authController.register
);

router.post(
  '/login',
  authLimiter,
  [body('password').notEmpty().withMessage('Password is required.')],
  validateRequest,
  authController.login
);

router.post('/logout', authController.logout);
router.post('/refresh', authController.refresh);

router.post(
  '/forgot-password',
  authLimiter,
  [body('email').isEmail().withMessage('Valid email is required.')],
  validateRequest,
  authController.forgotPassword
);

router.post(
  '/reset-password',
  authLimiter,
  [
    body('token').notEmpty().withMessage('Reset token is required.'),
    body('new_password').isLength({ min: 6 }).withMessage('New password must be at least 6 characters.'),
  ],
  validateRequest,
  authController.resetPassword
);

router.post('/verify-email', authController.verifyEmail);
router.get('/me', authenticate, authController.me);

module.exports = router;
