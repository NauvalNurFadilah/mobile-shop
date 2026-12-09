const sequelize = require('../config/database');
const Role = require('./Role');
const User = require('./User');
const RefreshToken = require('./RefreshToken');
const Service = require('./Service');
const ClothingItem = require('./ClothingItem');
const Order = require('./Order');
const OrderItem = require('./OrderItem');
const OrderStatusLog = require('./OrderStatusLog');
const PaymentMethod = require('./PaymentMethod');
const PaymentQR = require('./PaymentQR');
const Payment = require('./Payment');
const PaymentProof = require('./PaymentProof');
const Refund = require('./Refund');
const Post = require('./Post');
const PostImage = require('./PostImage');
const Comment = require('./Comment');
const CommentImage = require('./CommentImage');
const PostLike = require('./PostLike');
const CommentLike = require('./CommentLike');
const Follow = require('./Follow');
const Notification = require('./Notification');
const Setting = require('./Setting');
const Address = require('./Address');
const LaundryLocation = require('./LaundryLocation');
const Review = require('./Review');
const Report = require('./Report');

// Role <-> User
Role.hasMany(User, { foreignKey: 'role_id', as: 'users' });
User.belongsTo(Role, { foreignKey: 'role_id', as: 'role' });

// User <-> RefreshToken
User.hasMany(RefreshToken, { foreignKey: 'user_id', as: 'refreshTokens', onDelete: 'CASCADE' });
RefreshToken.belongsTo(User, { foreignKey: 'user_id', as: 'user' });

// User <-> Address
User.hasMany(Address, { foreignKey: 'user_id', as: 'addresses', onDelete: 'CASCADE' });
Address.belongsTo(User, { foreignKey: 'user_id', as: 'user' });

// User <-> Order
User.hasMany(Order, { foreignKey: 'user_id', as: 'orders' });
Order.belongsTo(User, { foreignKey: 'user_id', as: 'user' });

// Service <-> Order
Service.hasMany(Order, { foreignKey: 'service_id', as: 'orders' });
Order.belongsTo(Service, { foreignKey: 'service_id', as: 'service' });

// Order <-> OrderItem
Order.hasMany(OrderItem, { foreignKey: 'order_id', as: 'items', onDelete: 'CASCADE' });
OrderItem.belongsTo(Order, { foreignKey: 'order_id', as: 'order' });

ClothingItem.hasMany(OrderItem, { foreignKey: 'clothing_item_id', as: 'orderItems' });
OrderItem.belongsTo(ClothingItem, { foreignKey: 'clothing_item_id', as: 'clothingItem' });

// Order <-> OrderStatusLog
Order.hasMany(OrderStatusLog, { foreignKey: 'order_id', as: 'statusLogs', onDelete: 'CASCADE' });
OrderStatusLog.belongsTo(Order, { foreignKey: 'order_id', as: 'order' });
OrderStatusLog.belongsTo(User, { foreignKey: 'changed_by', as: 'changedByUser' });

// PaymentMethod <-> PaymentQR
PaymentMethod.hasMany(PaymentQR, { foreignKey: 'payment_method_id', as: 'qrCodes' });
PaymentQR.belongsTo(PaymentMethod, { foreignKey: 'payment_method_id', as: 'paymentMethod' });

// Order <-> Payment
Order.hasMany(Payment, { foreignKey: 'order_id', as: 'payments' });
Payment.belongsTo(Order, { foreignKey: 'order_id', as: 'order' });

User.hasMany(Payment, { foreignKey: 'user_id', as: 'payments' });
Payment.belongsTo(User, { foreignKey: 'user_id', as: 'user' });

PaymentMethod.hasMany(Payment, { foreignKey: 'payment_method_id', as: 'payments' });
Payment.belongsTo(PaymentMethod, { foreignKey: 'payment_method_id', as: 'paymentMethod' });

// Payment <-> PaymentProof
Payment.hasMany(PaymentProof, { foreignKey: 'payment_id', as: 'proofs', onDelete: 'CASCADE' });
PaymentProof.belongsTo(Payment, { foreignKey: 'payment_id', as: 'payment' });
PaymentProof.belongsTo(User, { foreignKey: 'user_id', as: 'user' });

// Payment <-> Refund
Payment.hasMany(Refund, { foreignKey: 'payment_id', as: 'refunds' });
Refund.belongsTo(Payment, { foreignKey: 'payment_id', as: 'payment' });
Order.hasMany(Refund, { foreignKey: 'order_id', as: 'refunds' });
Refund.belongsTo(Order, { foreignKey: 'order_id', as: 'order' });
Refund.belongsTo(User, { foreignKey: 'processed_by', as: 'processedByAdmin' });

// Community: Post
User.hasMany(Post, { foreignKey: 'user_id', as: 'posts' });
Post.belongsTo(User, { foreignKey: 'user_id', as: 'author' });
Service.hasMany(Post, { foreignKey: 'service_id', as: 'posts' });
Post.belongsTo(Service, { foreignKey: 'service_id', as: 'service' });
Order.hasMany(Post, { foreignKey: 'order_id', as: 'posts' });
Post.belongsTo(Order, { foreignKey: 'order_id', as: 'verifiedOrder' });

// Post <-> PostImage
Post.hasMany(PostImage, { foreignKey: 'post_id', as: 'images', onDelete: 'CASCADE' });
PostImage.belongsTo(Post, { foreignKey: 'post_id', as: 'post' });

// Post <-> Comment (with nested replies & separate CommentImage!)
Post.hasMany(Comment, { foreignKey: 'post_id', as: 'comments', onDelete: 'CASCADE' });
Comment.belongsTo(Post, { foreignKey: 'post_id', as: 'post' });
User.hasMany(Comment, { foreignKey: 'user_id', as: 'comments' });
Comment.belongsTo(User, { foreignKey: 'user_id', as: 'author' });

Comment.hasMany(Comment, { foreignKey: 'parent_id', as: 'replies', onDelete: 'CASCADE' });
Comment.belongsTo(Comment, { foreignKey: 'parent_id', as: 'parentComment' });

// Comment <-> CommentImage (strictly isolated to each comment!)
Comment.hasMany(CommentImage, { foreignKey: 'comment_id', as: 'images', onDelete: 'CASCADE' });
CommentImage.belongsTo(Comment, { foreignKey: 'comment_id', as: 'comment' });

// Likes
Post.hasMany(PostLike, { foreignKey: 'post_id', as: 'likes', onDelete: 'CASCADE' });
PostLike.belongsTo(Post, { foreignKey: 'post_id', as: 'post' });
PostLike.belongsTo(User, { foreignKey: 'user_id', as: 'user' });

Comment.hasMany(CommentLike, { foreignKey: 'comment_id', as: 'likes', onDelete: 'CASCADE' });
CommentLike.belongsTo(Comment, { foreignKey: 'comment_id', as: 'comment' });
CommentLike.belongsTo(User, { foreignKey: 'user_id', as: 'user' });

// Follows
User.hasMany(Follow, { foreignKey: 'follower_id', as: 'following' });
User.hasMany(Follow, { foreignKey: 'following_id', as: 'followers' });
Follow.belongsTo(User, { foreignKey: 'follower_id', as: 'follower' });
Follow.belongsTo(User, { foreignKey: 'following_id', as: 'followingUser' });

// Notifications
User.hasMany(Notification, { foreignKey: 'user_id', as: 'notifications', onDelete: 'CASCADE' });
Notification.belongsTo(User, { foreignKey: 'user_id', as: 'user' });

// Settings
User.hasMany(Setting, { foreignKey: 'user_id', as: 'settings', onDelete: 'CASCADE' });
Setting.belongsTo(User, { foreignKey: 'user_id', as: 'user' });

// Reviews & Reports
User.hasMany(Review, { foreignKey: 'user_id', as: 'reviews' });
Review.belongsTo(User, { foreignKey: 'user_id', as: 'user' });
Order.hasOne(Review, { foreignKey: 'order_id', as: 'review' });
Review.belongsTo(Order, { foreignKey: 'order_id', as: 'order' });
Service.hasMany(Review, { foreignKey: 'service_id', as: 'reviews' });
Review.belongsTo(Service, { foreignKey: 'service_id', as: 'service' });

User.hasMany(Report, { foreignKey: 'reporter_id', as: 'reports' });
Report.belongsTo(User, { foreignKey: 'reporter_id', as: 'reporter' });
Report.belongsTo(User, { foreignKey: 'reviewed_by', as: 'reviewer' });

module.exports = {
  sequelize,
  Role,
  User,
  RefreshToken,
  Service,
  ClothingItem,
  Order,
  OrderItem,
  OrderStatusLog,
  PaymentMethod,
  PaymentQR,
  Payment,
  PaymentProof,
  Refund,
  Post,
  PostImage,
  Comment,
  CommentImage,
  PostLike,
  CommentLike,
  Follow,
  Notification,
  Setting,
  Address,
  LaundryLocation,
  Review,
  Report,
};
