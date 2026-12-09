const crypto = require('crypto');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { Op } = require('sequelize');
const env = require('../config/environment');
const { User, Role, RefreshToken } = require('../models');
const { successResponse, errorResponse } = require('../utils/responseHandler');

const hashToken = (token) => crypto.createHash('sha256').update(token).digest('hex');

const signAccessToken = (user, roleName) =>
  jwt.sign({ userId: user.id, role: roleName }, env.jwt.secret, {
    expiresIn: env.jwt.expiresIn,
  });

const signRefreshToken = (user) =>
  jwt.sign({ userId: user.id, jti: crypto.randomUUID() }, env.jwt.refreshSecret, {
    expiresIn: env.jwt.refreshExpiresIn,
  });

const sanitizeUser = (user, roleName) => ({
  id: user.id,
  role_id: user.role_id,
  role: roleName,
  full_name: user.full_name,
  username: user.username,
  email: user.email,
  phone_number: user.phone_number,
  address: user.address,
  location: user.location,
  bio: user.bio,
  profile_photo: user.profile_photo,
  cover_photo: user.cover_photo,
  is_active: user.is_active,
  email_verified: user.email_verified,
  created_at: user.created_at,
});

const register = async (req, res, next) => {
  try {
    const { full_name, username, email, phone_number, password, address } = req.body;

    const normalizedEmail = email.trim().toLowerCase();
    const normalizedUsername = username.trim().toLowerCase().replace(/^@/, '');

    const existing = await User.unscoped().findOne({
      where: {
        [Op.or]: [{ email: normalizedEmail }, { username: normalizedUsername }],
      },
    });

    if (existing) {
      return errorResponse(res, 'Email or username is already registered.', 409);
    }

    // Normal users can NEVER create Admin or Super Admin accounts
    const [userRole] = await Role.findOrCreate({
      where: { name: 'user' },
      defaults: { id: 3, name: 'user', description: 'Customer' },
    });

    const passwordHash = await bcrypt.hash(password, 12);
    const verificationToken = crypto.randomBytes(24).toString('hex');

    const user = await User.create({
      role_id: userRole.id,
      full_name: full_name.trim(),
      username: normalizedUsername,
      email: normalizedEmail,
      phone_number: phone_number.trim(),
      password_hash: passwordHash,
      address: address ? address.trim() : null,
      location: address ? address.trim() : 'Jakarta, Indonesia',
      is_active: true,
      email_verified: false,
      email_verification_token: verificationToken,
    });

    const accessToken = signAccessToken(user, userRole.name);
    const refreshToken = signRefreshToken(user);

    await RefreshToken.create({
      user_id: user.id,
      token_hash: hashToken(refreshToken),
      device_info: req.headers['user-agent'] || 'unknown',
      expires_at: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
    });

    return successResponse(
      res,
      'Registration successful.',
      {
        user: sanitizeUser(user, userRole.name),
        accessToken,
        refreshToken,
        verificationToken: env.nodeEnv !== 'production' ? verificationToken : undefined,
      },
      201
    );
  } catch (err) {
    return next(err);
  }
};

const login = async (req, res, next) => {
  try {
    const identifier = (req.body.identifier || req.body.email || req.body.username || '').trim().toLowerCase().replace(/^@/, '');
    const { password } = req.body;

    if (!identifier || !password) {
      return errorResponse(res, 'Email/Username and password are required.', 422);
    }

    const user = await User.scope('withSecrets').findOne({
      where: {
        [Op.or]: [{ email: identifier }, { username: identifier }],
      },
      include: [{ model: Role, as: 'role', attributes: ['id', 'name'] }],
    });

    if (!user) {
      return errorResponse(res, 'Invalid credentials.', 401);
    }
    if (!user.is_active) {
      return errorResponse(res, 'Account is deactivated. Contact administrator.', 403);
    }

    const validPassword = await bcrypt.compare(password, user.password_hash);
    if (!validPassword) {
      return errorResponse(res, 'Invalid credentials.', 401);
    }

    await user.update({ last_login_at: new Date() });

    const roleName = user.role ? user.role.name : 'user';
    const accessToken = signAccessToken(user, roleName);
    const refreshToken = signRefreshToken(user);

    await RefreshToken.create({
      user_id: user.id,
      token_hash: hashToken(refreshToken),
      device_info: req.headers['user-agent'] || 'unknown',
      expires_at: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
    });

    return successResponse(res, 'Login successful.', {
      user: sanitizeUser(user, roleName),
      accessToken,
      refreshToken,
    });
  } catch (err) {
    return next(err);
  }
};

const refresh = async (req, res, next) => {
  try {
    const { refreshToken } = req.body;
    if (!refreshToken) {
      return errorResponse(res, 'Refresh token is required.', 400);
    }

    let decoded;
    try {
      decoded = jwt.verify(refreshToken, env.jwt.refreshSecret);
    } catch (_) {
      return errorResponse(res, 'Invalid or expired refresh token.', 401);
    }

    const tokenHash = hashToken(refreshToken);
    const storedToken = await RefreshToken.findOne({
      where: {
        user_id: decoded.userId,
        token_hash: tokenHash,
        revoked_at: null,
        expires_at: { [Op.gt]: new Date() },
      },
    });

    if (!storedToken) {
      return errorResponse(res, 'Refresh session has been revoked or expired.', 401);
    }

    const user = await User.findByPk(decoded.userId, {
      include: [{ model: Role, as: 'role', attributes: ['id', 'name'] }],
    });

    if (!user || !user.is_active) {
      return errorResponse(res, 'User account not active.', 401);
    }

    // Refresh token rotation
    await storedToken.update({ revoked_at: new Date() });

    const roleName = user.role ? user.role.name : 'user';
    const newAccessToken = signAccessToken(user, roleName);
    const newRefreshToken = signRefreshToken(user);

    await RefreshToken.create({
      user_id: user.id,
      token_hash: hashToken(newRefreshToken),
      device_info: req.headers['user-agent'] || 'unknown',
      expires_at: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
    });

    return successResponse(res, 'Token refreshed.', {
      accessToken: newAccessToken,
      refreshToken: newRefreshToken,
      user: sanitizeUser(user, roleName),
    });
  } catch (err) {
    return next(err);
  }
};

const logout = async (req, res, next) => {
  try {
    const { refreshToken } = req.body || {};
    if (refreshToken) {
      await RefreshToken.update(
        { revoked_at: new Date() },
        { where: { token_hash: hashToken(refreshToken) } }
      );
    } else if (req.user) {
      await RefreshToken.update(
        { revoked_at: new Date() },
        { where: { user_id: req.user.id, revoked_at: null } }
      );
    }
    return successResponse(res, 'Logged out successfully.');
  } catch (err) {
    return next(err);
  }
};

const forgotPassword = async (req, res, next) => {
  try {
    const email = (req.body.email || '').trim().toLowerCase();
    const user = await User.scope('withSecrets').findOne({ where: { email } });

    if (!user) {
      return successResponse(res, 'If the email exists, a reset instruction has been generated.');
    }

    const rawToken = crypto.randomBytes(20).toString('hex');
    const hashed = hashToken(rawToken);
    await user.update({
      reset_password_token: hashed,
      reset_password_expires: new Date(Date.now() + 60 * 60 * 1000),
    });

    return successResponse(res, 'Password reset token generated.', {
      resetToken: env.nodeEnv !== 'production' ? rawToken : undefined,
    });
  } catch (err) {
    return next(err);
  }
};

const resetPassword = async (req, res, next) => {
  try {
    const { token, new_password } = req.body;
    const hashed = hashToken(token);

    const user = await User.scope('withSecrets').findOne({
      where: {
        reset_password_token: hashed,
        reset_password_expires: { [Op.gt]: new Date() },
      },
    });

    if (!user) {
      return errorResponse(res, 'Invalid or expired reset token.', 400);
    }

    const passwordHash = await bcrypt.hash(new_password, 12);
    await user.update({
      password_hash: passwordHash,
      reset_password_token: null,
      reset_password_expires: null,
    });

    await RefreshToken.update(
      { revoked_at: new Date() },
      { where: { user_id: user.id, revoked_at: null } }
    );

    return successResponse(res, 'Password has been reset successfully.');
  } catch (err) {
    return next(err);
  }
};

const verifyEmail = async (req, res, next) => {
  try {
    const { token } = req.body;
    const user = await User.scope('withSecrets').findOne({
      where: { email_verification_token: token },
    });
    if (!user) {
      return errorResponse(res, 'Invalid verification token.', 400);
    }
    await user.update({
      email_verified: true,
      email_verification_token: null,
    });
    return successResponse(res, 'Email verified successfully.');
  } catch (err) {
    return next(err);
  }
};

const me = async (req, res) => {
  return successResponse(res, 'Authenticated user retrieved.', {
    user: sanitizeUser(req.user, req.userRole),
  });
};

module.exports = {
  register,
  login,
  refresh,
  logout,
  forgotPassword,
  resetPassword,
  verifyEmail,
  me,
};
