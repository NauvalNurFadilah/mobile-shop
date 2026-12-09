const bcrypt = require('bcryptjs');
const { Op } = require('sequelize');
const { User, Role, Follow, Post, PostImage, Order } = require('../models');
const { successResponse, errorResponse } = require('../utils/responseHandler');
const { toPublicUploadPath, removeUploadFile } = require('../middleware/uploadMiddleware');

const getProfile = async (req, res, next) => {
  try {
    const user = await User.findByPk(req.user.id, {
      include: [{ model: Role, as: 'role', attributes: ['id', 'name'] }],
    });
    const [followersCount, followingCount, postsCount, ordersCount] = await Promise.all([
      Follow.count({ where: { following_id: user.id } }),
      Follow.count({ where: { follower_id: user.id } }),
      Post.count({ where: { user_id: user.id, is_hidden: false } }),
      Order.count({ where: { user_id: user.id } }),
    ]);

    return successResponse(res, 'Profile retrieved.', {
      ...user.toJSON(),
      role: user.role ? user.role.name : 'user',
      followers_count: followersCount,
      following_count: followingCount,
      posts_count: postsCount,
      orders_count: ordersCount,
    });
  } catch (err) {
    return next(err);
  }
};

const updateProfile = async (req, res, next) => {
  try {
    const { full_name, username, email, phone_number, bio, location, address } = req.body;
    const user = await User.findByPk(req.user.id);

    if (username && username.trim().toLowerCase() !== user.username) {
      const normalizedUsername = username.trim().toLowerCase().replace(/^@/, '');
      const exists = await User.unscoped().findOne({
        where: { username: normalizedUsername, id: { [Op.ne]: user.id } },
      });
      if (exists) {
        return errorResponse(res, 'Username is already taken.', 409);
      }
      user.username = normalizedUsername;
    }

    if (email && email.trim().toLowerCase() !== user.email) {
      const normalizedEmail = email.trim().toLowerCase();
      const exists = await User.unscoped().findOne({
        where: { email: normalizedEmail, id: { [Op.ne]: user.id } },
      });
      if (exists) {
        return errorResponse(res, 'Email is already in use.', 409);
      }
      user.email = normalizedEmail;
    }

    if (full_name !== undefined) user.full_name = full_name.trim();
    if (phone_number !== undefined) user.phone_number = phone_number.trim();
    if (bio !== undefined) user.bio = bio;
    if (location !== undefined) user.location = location;
    if (address !== undefined) user.address = address;

    await user.save();

    return successResponse(res, 'Profile updated successfully.', {
      ...user.toJSON(),
      role: req.userRole,
    });
  } catch (err) {
    return next(err);
  }
};

const uploadProfilePhoto = async (req, res, next) => {
  try {
    if (!req.file) {
      return errorResponse(res, 'Profile photo file is required.', 400);
    }
    const user = await User.findByPk(req.user.id);
    const oldPath = user.profile_photo;
    const newPath = toPublicUploadPath('profiles', req.file.filename);
    await user.update({ profile_photo: newPath });
    if (oldPath) removeUploadFile(oldPath);

    return successResponse(res, 'Profile photo updated.', { profile_photo: newPath });
  } catch (err) {
    return next(err);
  }
};

const deleteProfilePhoto = async (req, res, next) => {
  try {
    const user = await User.findByPk(req.user.id);
    if (user.profile_photo) {
      removeUploadFile(user.profile_photo);
      await user.update({ profile_photo: null });
    }
    return successResponse(res, 'Profile photo removed.');
  } catch (err) {
    return next(err);
  }
};

const uploadCoverPhoto = async (req, res, next) => {
  try {
    if (!req.file) {
      return errorResponse(res, 'Cover photo file is required.', 400);
    }
    const user = await User.findByPk(req.user.id);
    const oldPath = user.cover_photo;
    const newPath = toPublicUploadPath('covers', req.file.filename);
    await user.update({ cover_photo: newPath });
    if (oldPath) removeUploadFile(oldPath);

    return successResponse(res, 'Cover photo updated.', { cover_photo: newPath });
  } catch (err) {
    return next(err);
  }
};

const deleteCoverPhoto = async (req, res, next) => {
  try {
    const user = await User.findByPk(req.user.id);
    if (user.cover_photo) {
      removeUploadFile(user.cover_photo);
      await user.update({ cover_photo: null });
    }
    return successResponse(res, 'Cover photo removed.');
  } catch (err) {
    return next(err);
  }
};

const changePassword = async (req, res, next) => {
  try {
    const { current_password, new_password } = req.body;
    const user = await User.scope('withSecrets').findByPk(req.user.id);

    const valid = await bcrypt.compare(current_password, user.password_hash);
    if (!valid) {
      return errorResponse(res, 'Current password is incorrect.', 400);
    }

    const passwordHash = await bcrypt.hash(new_password, 12);
    await user.update({ password_hash: passwordHash });

    return successResponse(res, 'Password changed successfully.');
  } catch (err) {
    return next(err);
  }
};

const getPublicProfile = async (req, res, next) => {
  try {
    const identifier = req.params.identifier;
    const where = /^\d+$/.test(identifier)
      ? { id: Number(identifier) }
      : { username: identifier.toLowerCase().replace(/^@/, '') };

    const user = await User.findOne({
      where,
      attributes: ['id', 'full_name', 'username', 'bio', 'location', 'profile_photo', 'cover_photo', 'created_at'],
    });
    if (!user) {
      return errorResponse(res, 'User profile not found.', 404);
    }

    const [followersCount, followingCount, posts, isFollowing] = await Promise.all([
      Follow.count({ where: { following_id: user.id } }),
      Follow.count({ where: { follower_id: user.id } }),
      Post.findAll({
        where: { user_id: user.id, is_hidden: false },
        include: [{ model: PostImage, as: 'images' }],
        order: [['created_at', 'DESC']],
        limit: 20,
      }),
      req.user
        ? Follow.findOne({ where: { follower_id: req.user.id, following_id: user.id } })
        : null,
    ]);

    return successResponse(res, 'Public profile retrieved.', {
      ...user.toJSON(),
      followers_count: followersCount,
      following_count: followingCount,
      is_following: Boolean(isFollowing),
      posts,
    });
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  getProfile,
  updateProfile,
  uploadProfilePhoto,
  deleteProfilePhoto,
  uploadCoverPhoto,
  deleteCoverPhoto,
  changePassword,
  getPublicProfile,
};
