const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');
const { PAYMENT_STATUSES } = require('../utils/validators');

const Payment = sequelize.define(
  'Payment',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    transaction_ref: {
      type: DataTypes.STRING(80),
      allowNull: false,
      unique: true,
    },
    order_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
    },
    user_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
    },
    payment_method_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: true,
    },
    method_code: {
      type: DataTypes.STRING(50),
      allowNull: false,
      defaultValue: 'QRIS',
    },
    provider: {
      type: DataTypes.ENUM('manual', 'midtrans', 'xendit'),
      allowNull: false,
      defaultValue: 'manual',
    },
    amount: {
      type: DataTypes.DECIMAL(12, 2),
      allowNull: false,
      defaultValue: 0.0,
    },
    status: {
      type: DataTypes.ENUM(...PAYMENT_STATUSES),
      allowNull: false,
      defaultValue: 'Unpaid',
    },
    gateway_transaction_id: {
      type: DataTypes.STRING(150),
      allowNull: true,
    },
    dynamic_qr_string: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
    payment_url: {
      type: DataTypes.STRING(500),
      allowNull: true,
    },
    va_number: {
      type: DataTypes.STRING(100),
      allowNull: true,
    },
    expires_at: {
      type: DataTypes.DATE,
      allowNull: true,
    },
    paid_at: {
      type: DataTypes.DATE,
      allowNull: true,
    },
    verified_by: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: true,
    },
    verification_notes: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
    raw_gateway_response: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
  },
  {
    tableName: 'payments',
    timestamps: true,
  }
);

module.exports = Payment;
