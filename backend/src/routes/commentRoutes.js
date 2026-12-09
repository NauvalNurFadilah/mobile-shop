const express = require('express');
const commentController = require('../controllers/commentController');
const communityController = require('../controllers/communityController');
const { authenticate } = require('../middleware/authMiddleware');
const { createUploader } = require('../middleware/uploadMiddleware');

const router = express.Router();
const uploadCommentImages = createUploader('comments', 5);

router.post('/posts/:id/comments', authenticate, uploadCommentImages.array('images', 3), commentController.createComment);
router.put('/comments/:id', authenticate, commentController.updateComment);
router.delete('/comments/:id', authenticate, commentController.deleteComment);
router.post('/comments/:id/images', authenticate, uploadCommentImages.array('images', 3), commentController.uploadCommentImages);
router.post('/comments/:id/like', authenticate, commentController.toggleLikeComment);
router.post('/comments/:id/report', authenticate, communityController.reportComment);

module.exports = router;
