const { Server } = require('socket.io');
const jwt = require('jsonwebtoken');
const env = require('../config/environment');
const { User, Role } = require('../models');

let ioInstance = null;

const initSocket = (httpServer) => {
  ioInstance = new Server(httpServer, {
    cors: {
      origin: '*',
      methods: ['GET', 'POST', 'PUT', 'DELETE'],
    },
  });

  ioInstance.use(async (socket, next) => {
    try {
      const token =
        socket.handshake.auth?.token ||
        (socket.handshake.headers?.authorization || '').replace('Bearer ', '');

      if (!token) {
        return next(new Error('Authentication error: Token required'));
      }

      const decoded = jwt.verify(token, env.jwt.secret);
      const user = await User.findByPk(decoded.userId, {
        include: [{ model: Role, as: 'role', attributes: ['name'] }],
      });

      if (!user || !user.is_active) {
        return next(new Error('Authentication error: Invalid or inactive user'));
      }

      socket.userId = user.id;
      socket.userRole = user.role ? user.role.name : 'user';
      return next();
    } catch (err) {
      return next(new Error('Authentication error: Invalid token'));
    }
  });

  ioInstance.on('connection', (socket) => {
    // Join private user room
    socket.join(`user:${socket.userId}`);

    // Join operational admin room only if authorized
    if (socket.userRole === 'admin' || socket.userRole === 'super_admin') {
      socket.join('admins');
    }

    socket.on('join_post', (postId) => {
      if (postId) {
        socket.join(`post:${postId}`);
      }
    });

    socket.on('leave_post', (postId) => {
      if (postId) {
        socket.leave(`post:${postId}`);
      }
    });
  });

  return ioInstance;
};

const getIO = () => ioInstance;

const emitToUser = (userId, event, payload) => {
  if (ioInstance && userId) {
    ioInstance.to(`user:${userId}`).emit(event, payload);
  }
};

const emitToAdmins = (event, payload) => {
  if (ioInstance) {
    ioInstance.to('admins').emit(event, payload);
  }
};

const emitToPost = (postId, event, payload) => {
  if (ioInstance && postId) {
    ioInstance.to(`post:${postId}`).emit(event, payload);
  }
};

module.exports = {
  initSocket,
  getIO,
  emitToUser,
  emitToAdmins,
  emitToPost,
};
