const { Comment, CommentImage, CommentLike } = require('../models');
const communityService = require('../services/communityService');
const { successResponse, errorResponse } = require('../utils/responseHandler');
const { toPublicUploadPath } = require('../middleware/uploadMiddleware');

const createComment = async (req, res, next) => {
  try {
    const { comment_text, parent_id } = req.body;
    if (!comment_text || !comment_text.trim()) {
      return errorResponse(res, 'Comment text is required.', 422);
    }

    const files = req.files || (req.file ? [req.file] : []);
    const imagePaths = files.map((f) => toPublicUploadPath('comments', f.filename));

    const comment = await communityService.createComment({
      postId: req.params.id,
      userId: req.user.id,
      parentId: parent_id ? Number(parent_id) : null,
      commentText: comment_text.trim(),
      imagePaths,
    });

    return successResponse(res, 'Comment added.', comment, 201);
  } catch (err) {
    return next(err);
  }
};

const updateComment = async (req, res, next) => {
  try {
    const comment = await Comment.findByPk(req.params.id);
    if (!comment) {
      return errorResponse(res, 'Comment not found.', 404);
    }
    if (comment.user_id !== req.user.id) {
      return errorResponse(res, 'Only the comment owner can edit this comment.', 403);
    }
    if (!req.body.comment_text || !req.body.comment_text.trim()) {
      return errorResponse(res, 'Comment text is required.', 422);
    }
    await comment.update({ comment_text: req.body.comment_text.trim() });
    return successResponse(res, 'Comment updated.', comment);
  } catch (err) {
    return next(err);
  }
};

const deleteComment = async (req, res, next) => {
  try {
    const comment = await Comment.findByPk(req.params.id);
    if (!comment) {
      return errorResponse(res, 'Comment not found.', 404);
    }
    const isAdmin = req.userRole === 'admin' || req.userRole === 'super_admin';
    if (comment.user_id !== req.user.id && !isAdmin) {
      return errorResponse(res, 'Only the comment owner or an admin can delete this comment.', 403);
    }
    await comment.destroy();
    return successResponse(res, 'Comment deleted.');
  } catch (err) {
    return next(err);
  }
};

const uploadCommentImages = async (req, res, next) => {
  try {
    const comment = await Comment.findByPk(req.params.id);
    if (!comment) {
      return errorResponse(res, 'Comment not found.', 404);
    }
    if (comment.user_id !== req.user.id) {
      return errorResponse(res, 'Only the comment owner can attach photos to this comment.', 403);
    }

    const files = req.files || (req.file ? [req.file] : []);
    if (files.length === 0) {
      return errorResponse(res, 'At least one image file is required.', 400);
    }

    const createdImages = await CommentImage.bulkCreate(
      files.map((f) => ({
        comment_id: comment.id,
        image_path: toPublicUploadPath('comments', f.filename),
      }))
    );

    return successResponse(res, 'Comment photos attached.', createdImages, 201);
  } catch (err) {
    return next(err);
  }
};

const toggleLikeComment = async (req, res, next) => {
  try {
    const comment = await Comment.findByPk(req.params.id);
    if (!comment) {
      return errorResponse(res, 'Comment not found.', 404);
    }
    const existing = await CommentLike.findOne({
      where: { comment_id: comment.id, user_id: req.user.id },
    });
    let liked = false;
    if (existing) {
      await existing.destroy();
    } else {
      await CommentLike.create({ comment_id: comment.id, user_id: req.user.id });
      liked = true;
    }
    const likesCount = await CommentLike.count({ where: { comment_id: comment.id } });
    return successResponse(res, liked ? 'Comment liked.' : 'Comment unliked.', {
      liked,
      likes_count: likesCount,
    });
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  createComment,
  updateComment,
  deleteComment,
  uploadCommentImages,
  toggleLikeComment,
};
