const { Op } = require('sequelize');
const {
  Post,
  PostImage,
  Comment,
  CommentImage,
  PostLike,
  CommentLike,
  Follow,
  User,
  Service,
  Order,
  Report,
} = require('../models');
const { createNotification } = require('./notificationService');
const { emitToPost, emitToUser } = require('../sockets/socketHandler');

const USER_PUBLIC_ATTRS = ['id', 'full_name', 'username', 'profile_photo', 'bio', 'location'];

const formatPost = (postInstance, currentUserId = null) => {
  const post = postInstance.toJSON ? postInstance.toJSON() : postInstance;
  const likes = post.likes || [];
  const comments = post.comments || [];

  const formattedComments = comments.map((c) => formatComment(c, currentUserId));

  return {
    ...post,
    likes_count: likes.length,
    comments_count: countAllComments(formattedComments),
    is_liked: currentUserId ? likes.some((l) => l.user_id === currentUserId) : false,
    comments: formattedComments,
  };
};

const formatComment = (c, currentUserId = null) => {
  const likes = c.likes || [];
  const replies = (c.replies || []).map((r) => formatComment(r, currentUserId));
  return {
    ...c,
    likes_count: likes.length,
    is_liked: currentUserId ? likes.some((l) => l.user_id === currentUserId) : false,
    // Comment images belong strictly to this comment (never to the post!)
    images: c.images || [],
    replies,
  };
};

const countAllComments = (comments) => {
  let count = 0;
  for (const c of comments) {
    count += 1 + countAllComments(c.replies || []);
  }
  return count;
};

const listPosts = async ({ sort = 'recent', search = '', page = 1, limit = 20, currentUserId = null, includeHidden = false }) => {
  const where = includeHidden ? {} : { is_hidden: false };
  if (search) {
    where[Op.or] = [
      { title: { [Op.like]: `%${search}%` } },
      { description: { [Op.like]: `%${search}%` } },
      { service_name: { [Op.like]: `%${search}%` } },
    ];
  }

  let order = [['created_at', 'DESC']];
  if (sort === 'highest_rated') {
    order = [['rating', 'DESC'], ['created_at', 'DESC']];
  }

  const offset = (page - 1) * limit;
  const { count, rows } = await Post.findAndCountAll({
    where,
    include: [
      { model: User, as: 'author', attributes: USER_PUBLIC_ATTRS },
      { model: Service, as: 'service', attributes: ['id', 'name', 'slug'] },
      { model: Order, as: 'verifiedOrder', attributes: ['id', 'order_code', 'status'] },
      { model: PostImage, as: 'images', attributes: ['id', 'post_id', 'image_path', 'caption'] },
      { model: PostLike, as: 'likes', attributes: ['id', 'user_id'] },
      {
        model: Comment,
        as: 'comments',
        where: { parent_id: null, ...(includeHidden ? {} : { is_hidden: false }) },
        required: false,
        include: [
          { model: User, as: 'author', attributes: USER_PUBLIC_ATTRS },
          { model: CommentImage, as: 'images', attributes: ['id', 'comment_id', 'image_path'] },
          { model: CommentLike, as: 'likes', attributes: ['id', 'user_id'] },
          {
            model: Comment,
            as: 'replies',
            where: includeHidden ? {} : { is_hidden: false },
            required: false,
            include: [
              { model: User, as: 'author', attributes: USER_PUBLIC_ATTRS },
              { model: CommentImage, as: 'images', attributes: ['id', 'comment_id', 'image_path'] },
              { model: CommentLike, as: 'likes', attributes: ['id', 'user_id'] },
            ],
          },
        ],
      },
    ],
    order,
    limit,
    offset,
    distinct: true,
  });

  let formatted = rows.map((p) => formatPost(p, currentUserId));
  if (sort === 'popular') {
    formatted = formatted.sort((a, b) => (b.likes_count + b.comments_count) - (a.likes_count + a.comments_count));
  }

  return {
    posts: formatted,
    meta: { total: count, page, limit, totalPages: Math.ceil(count / limit) },
  };
};

const getPostById = async (postId, currentUserId = null) => {
  const post = await Post.findByPk(postId, {
    include: [
      { model: User, as: 'author', attributes: USER_PUBLIC_ATTRS },
      { model: Service, as: 'service', attributes: ['id', 'name', 'slug'] },
      { model: Order, as: 'verifiedOrder', attributes: ['id', 'order_code', 'status'] },
      { model: PostImage, as: 'images', attributes: ['id', 'post_id', 'image_path', 'caption'] },
      { model: PostLike, as: 'likes', attributes: ['id', 'user_id'] },
      {
        model: Comment,
        as: 'comments',
        where: { parent_id: null, is_hidden: false },
        required: false,
        order: [['created_at', 'ASC']],
        include: [
          { model: User, as: 'author', attributes: USER_PUBLIC_ATTRS },
          { model: CommentImage, as: 'images', attributes: ['id', 'comment_id', 'image_path'] },
          { model: CommentLike, as: 'likes', attributes: ['id', 'user_id'] },
          {
            model: Comment,
            as: 'replies',
            where: { is_hidden: false },
            required: false,
            include: [
              { model: User, as: 'author', attributes: USER_PUBLIC_ATTRS },
              { model: CommentImage, as: 'images', attributes: ['id', 'comment_id', 'image_path'] },
              { model: CommentLike, as: 'likes', attributes: ['id', 'user_id'] },
            ],
          },
        ],
      },
    ],
  });

  if (!post) return null;
  return formatPost(post, currentUserId);
};

const createComment = async ({ postId, userId, parentId = null, commentText, imagePaths = [] }) => {
  const post = await Post.findByPk(postId);
  if (!post) {
    const err = new Error('Post not found.');
    err.statusCode = 404;
    throw err;
  }

  let parentComment = null;
  if (parentId) {
    parentComment = await Comment.findOne({ where: { id: parentId, post_id: postId } });
    if (!parentComment) {
      const err = new Error('Parent comment not found.');
      err.statusCode = 404;
      throw err;
    }
  }

  const comment = await Comment.create({
    post_id: postId,
    user_id: userId,
    parent_id: parentId || null,
    comment_text: commentText,
  });

  if (imagePaths.length > 0) {
    await CommentImage.bulkCreate(
      imagePaths.map((imgPath) => ({
        comment_id: comment.id,
        image_path: imgPath,
      }))
    );
  }

  const fullComment = await Comment.findByPk(comment.id, {
    include: [
      { model: User, as: 'author', attributes: USER_PUBLIC_ATTRS },
      { model: CommentImage, as: 'images', attributes: ['id', 'comment_id', 'image_path'] },
      { model: CommentLike, as: 'likes', attributes: ['id', 'user_id'] },
    ],
  });

  const formatted = formatComment(fullComment.toJSON(), userId);

  // Notify post owner (if commenter isn't post owner)
  if (post.user_id !== userId) {
    await createNotification({
      userId: post.user_id,
      type: parentId ? 'new_reply' : 'new_comment',
      title: parentId ? 'New Reply on Your Post' : 'New Comment on Your Post',
      message: commentText.slice(0, 120),
      referenceType: 'post',
      referenceId: post.id,
    });
  }

  // Notify parent comment author on reply
  if (parentComment && parentComment.user_id !== userId && parentComment.user_id !== post.user_id) {
    await createNotification({
      userId: parentComment.user_id,
      type: 'new_reply',
      title: 'New Reply to Your Comment',
      message: commentText.slice(0, 120),
      referenceType: 'post',
      referenceId: post.id,
    });
  }

  emitToPost(postId, parentId ? 'new_reply' : 'new_comment', { postId, comment: formatted });
  if (post.user_id !== userId) {
    emitToUser(post.user_id, parentId ? 'new_reply' : 'new_comment', { postId, comment: formatted });
  }

  return formatted;
};

const togglePostLike = async ({ postId, userId }) => {
  const post = await Post.findByPk(postId);
  if (!post) {
    const err = new Error('Post not found.');
    err.statusCode = 404;
    throw err;
  }

  const existing = await PostLike.findOne({ where: { post_id: postId, user_id: userId } });
  let liked = false;
  if (existing) {
    await existing.destroy();
  } else {
    await PostLike.create({ post_id: postId, user_id: userId });
    liked = true;

    if (post.user_id !== userId) {
      await createNotification({
        userId: post.user_id,
        type: 'new_like',
        title: 'Someone Liked Your Post',
        message: `Your post "${post.title}" received a new like.`,
        referenceType: 'post',
        referenceId: post.id,
      });
      emitToUser(post.user_id, 'new_like', { postId: post.id, userId });
    }
  }

  const likesCount = await PostLike.count({ where: { post_id: postId } });
  return { liked, likes_count: likesCount };
};

const toggleFollowUser = async ({ followerId, followingId }) => {
  if (Number(followerId) === Number(followingId)) {
    const err = new Error('You cannot follow yourself.');
    err.statusCode = 400;
    throw err;
  }

  const targetUser = await User.findByPk(followingId);
  if (!targetUser) {
    const err = new Error('User not found.');
    err.statusCode = 404;
    throw err;
  }

  const existing = await Follow.findOne({
    where: { follower_id: followerId, following_id: followingId },
  });

  let following = false;
  if (existing) {
    await existing.destroy();
  } else {
    await Follow.create({ follower_id: followerId, following_id: followingId });
    following = true;

    const follower = await User.findByPk(followerId, { attributes: ['username', 'full_name'] });
    await createNotification({
      userId: followingId,
      type: 'new_follower',
      title: 'New Follower',
      message: `@${follower.username} started following you.`,
      referenceType: 'user',
      referenceId: followerId,
    });
  }

  const followersCount = await Follow.count({ where: { following_id: followingId } });
  return { following, followers_count: followersCount };
};

const reportTarget = async ({ reporterId, targetType, targetId, reason, details }) => {
  if (targetType === 'post') {
    const post = await Post.findByPk(targetId);
    if (!post) {
      const err = new Error('Post not found.');
      err.statusCode = 404;
      throw err;
    }
  } else {
    const comment = await Comment.findByPk(targetId);
    if (!comment) {
      const err = new Error('Comment not found.');
      err.statusCode = 404;
      throw err;
    }
  }

  return Report.create({
    reporter_id: reporterId,
    target_type: targetType,
    target_id: targetId,
    reason,
    details: details || null,
    status: 'pending',
  });
};

module.exports = {
  listPosts,
  getPostById,
  createComment,
  togglePostLike,
  toggleFollowUser,
  reportTarget,
};
