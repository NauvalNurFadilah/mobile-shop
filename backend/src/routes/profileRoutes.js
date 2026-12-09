const express = require('express');
const { body } = require('express-validator');
const profileController = require('../controllers/profileController');
const { authenticate, optionalAuth } = require('../middleware/authMiddleware');
const { createUploader } = require('../middleware/uploadMiddleware');
const { validateRequest } = require('../middleware/validationMiddleware');

const router = express.Router();
const uploadProfilePhoto = createUploader('profiles', 5);
const uploadCoverPhoto = createUploader('covers', 8);

router.get('/', authenticate, profileController.getProfile);
router.put('/', authenticate, profileController.updateProfile);

router.post('/photo', authenticate, uploadProfilePhoto.single('photo'), profileController.uploadProfilePhoto);
router.delete('/photo', authenticate, profileController.deleteProfilePhoto);

router.post('/cover', authenticate, uploadCoverPhoto.single('cover'), profileController.uploadCoverPhoto);
router.delete('/cover', authenticate, profileController.deleteCoverPhoto);

router.put(
  '/password',
  authenticate,
  [
    body('current_password').notEmpty().withMessage('Current password is required.'),
    body('new_password').isLength({ min: 6 }).withMessage('New password must be at least 6 characters.'),
  ],
  validateRequest,
  profileController.changePassword
);

router.get('/:identifier', optionalAuth, profileController.getPublicProfile);

module.exports = router;
