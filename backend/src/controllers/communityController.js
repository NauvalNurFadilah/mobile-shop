const { Post, PostImage, Order, Service } = require('../models');
const communityService = require('../services/communityService');
const { successResponse, errorResponse } = require('../utils/responseHandler');
const { toPublicUploadPath } = require('../middleware/uploadMiddleware');
const { sanitizePagination } = require('../utils/validators');

const getPosts = async (req, res, next) => {
  try {
    const { page, limit } = sanitizePagination(req.query);
    const sort = req.query.sort || 'recent';
    const search = req.query.search || '';
    const isAdmin = req.userRole === 'admin' || req.userRole === 'super_admin';
    const includeHidden = isAdmin && req.query.include_hidden === 'true';

    const result = await communityService.listPosts({
      sort,
      search,
      page,
      limit,
      currentUserId: req.user ? req.user.id : null,
      includeHidden,
    });

    return successResponse(res, 'Community posts retrieved.', result.posts, 200, result.meta);
  } catch (err) {
    return next(err);
  }
};

const createPost = async (req, res, next) => {
  try {
    const { title, description, rating, duration_minutes, service_id, service_name, order_id } = req.body;
    if (!title || !description) {
      return errorResponse(res, 'Post title and description are required.', 422);
    }

    let isVerifiedOrder = false;
    let resolvedOrderId = null;
    let resolvedServiceId = service_id ? Number(service_id) : null;
    let resolvedServiceName = service_name || null;

    if (order_id) {
      const order = await Order.findOne({ where: { id: order_id, user_id: req.user.id } });
      if (order) {
        isVerifiedOrder = true;
        resolvedOrderId = order.id;
        resolvedServiceId = resolvedServiceId || order.service_id;
      }
    }

    if (resolvedServiceId && !resolvedServiceName) {
      const srv = await Service.findByPk(resolvedServiceId);
      if (srv) resolvedServiceName = srv.name;
    }

    const post = await Post.create({
      user_id: req.user.id,
      service_id: resolvedServiceId,
      order_id: resolvedOrderId,
      title: title.trim(),
      description: description.trim(),
      service_name: resolvedServiceName,
      rating: Math.min(5, Math.max(1, parseInt(rating || '5', 10) || 5)),
      duration_minutes: duration_minutes ? parseInt(duration_minutes, 10) : null,
      is_verified_order: isVerifiedOrder,
    });

    const files = req.files || (req.file ? [req.file] : []);
    if (files.length > 0) {
      await PostImage.bulkCreate(
        files.map((f) => ({
          post_id: post.id,
          image_path: toPublicUploadPath('community', f.filename),
        }))
      );
    }

    const fullPost = await communityService.getPostById(post.id, req.user.id);
    return successResponse(res, 'Post published.', fullPost, 201);
  } catch (err) {
    return next(err);
  }
};

const getPost = async (req, res, next) => {
  try {
    const post = await communityService.getPostById(req.params.id, req.user ? req.user.id : null);
    if (!post) {
      return errorResponse(res, 'Post not found.', 404);
    }
    return successResponse(res, 'Post retrieved.', post);
  } catch (err) {
    return next(err);
  }
};

const updatePost = async (req, res, next) => {
  try {
    const post = await Post.findByPk(req.params.id);
    if (!post) {
      return errorResponse(res, 'Post not found.', 404);
    }
    if (post.user_id !== req.user.id) {
      return errorResponse(res, 'Only the post owner can edit this post.', 403);
    }

    const updates = {};
    if (req.body.title !== undefined) updates.title = req.body.title.trim();
    if (req.body.description !== undefined) updates.description = req.body.description.trim();
    if (req.body.rating !== undefined) {
      updates.rating = Math.min(5, Math.max(1, parseInt(req.body.rating, 10) || 5));
    }
    if (req.body.duration_minutes !== undefined) {
      updates.duration_minutes = req.body.duration_minutes ? parseInt(req.body.duration_minutes, 10) : null;
    }
    if (req.body.service_name !== undefined) updates.service_name = req.body.service_name;

    await post.update(updates);
    const fullPost = await communityService.getPostById(post.id, req.user.id);
    return successResponse(res, 'Post updated.', fullPost);
  } catch (err) {
    return next(err);
  }
};

const deletePost = async (req, res, next) => {
  try {
    const post = await Post.findByPk(req.params.id);
    if (!post) {
      return errorResponse(res, 'Post not found.', 404);
    }
    const isAdmin = req.userRole === 'admin' || req.userRole === 'super_admin';
    if (post.user_id !== req.user.id && !isAdmin) {
      return errorResponse(res, 'Only the post owner or an admin can delete this post.', 403);
    }

    await post.destroy();
    return successResponse(res, 'Post deleted.');
  } catch (err) {
    return next(err);
  }
};

const toggleLikePost = async (req, res, next) => {
  try {
    const result = await communityService.togglePostLike({
      postId: req.params.id,
      userId: req.user.id,
    });
    return successResponse(res, result.liked ? 'Post liked.' : 'Post unliked.', result);
  } catch (err) {
    return next(err);
  }
};

const toggleFollow = async (req, res, next) => {
  try {
    const result = await communityService.toggleFollowUser({
      followerId: req.user.id,
      followingId: req.params.id,
    });
    return successResponse(res, result.following ? 'User followed.' : 'User unfollowed.', result);
  } catch (err) {
    return next(err);
  }
};

const reportPost = async (req, res, next) => {
  try {
    const { reason, details } = req.body;
    if (!reason) {
      return errorResponse(res, 'Report reason is required.', 422);
    }
    const report = await communityService.reportTarget({
      reporterId: req.user.id,
      targetType: 'post',
      targetId: req.params.id,
      reason,
      details,
    });
    return successResponse(res, 'Post reported to moderators.', report, 201);
  } catch (err) {
    return next(err);
  }
};

const reportComment = async (req, res, next) => {
  try {
    const { reason, details } = req.body;
    if (!reason) {
      return errorResponse(res, 'Report reason is required.', 422);
    }
    const report = await communityService.reportTarget({
      reporterId: req.user.id,
      targetType: 'comment',
      targetId: req.params.id,
      reason,
      details,
    });
    return successResponse(res, 'Comment reported to moderators.', report, 201);
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  getPosts,
  createPost,
  getPost,
  updatePost,
  deletePost,
  toggleLikePost,
  toggleFollow,
  reportPost,
  reportComment,
};
