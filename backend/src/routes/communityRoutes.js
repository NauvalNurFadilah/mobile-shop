const express = require('express');
const communityController = require('../controllers/communityController');
const { authenticate, optionalAuth } = require('../middleware/authMiddleware');
const { createUploader } = require('../middleware/uploadMiddleware');

const router = express.Router();
const uploadPostImages = createUploader('community', 6);

router.get('/posts', optionalAuth, communityController.getPosts);
router.post('/posts', authenticate, uploadPostImages.array('images', 5), communityController.createPost);
router.get('/posts/:id', optionalAuth, communityController.getPost);
router.put('/posts/:id', authenticate, communityController.updatePost);
router.delete('/posts/:id', authenticate, communityController.deletePost);

router.post('/posts/:id/like', authenticate, communityController.toggleLikePost);
router.post('/users/:id/follow', authenticate, communityController.toggleFollow);
router.post('/posts/:id/report', authenticate, communityController.reportPost);

module.exports = router;
