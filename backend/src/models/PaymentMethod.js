const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const PaymentMethod = sequelize.define(
  'PaymentMethod',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    code: {
      type: DataTypes.STRING(50),
      allowNull: false,
      unique: true,
    },
    name: {
      type: DataTypes.STRING(100),
      allowNull: false,
    },
    category: {
      type: DataTypes.ENUM('qris', 'ewallet', 'bank_transfer', 'marketplace', 'gateway'),
      allowNull: false,
      defaultValue: 'ewallet',
    },
    provider_type: {
      type: DataTypes.ENUM('manual', 'midtrans', 'xendit'),
      allowNull: false,
      defaultValue: 'manual',
    },
    account_name: {
      type: DataTypes.STRING(120),
      allowNull: true,
    },
    account_number: {
      type: DataTypes.STRING(80),
      allowNull: true,
    },
    instructions: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
    icon_name: {
      type: DataTypes.STRING(60),
      allowNull: true,
    },
    is_active: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: true,
    },
  },
  {
    tableName: 'payment_methods',
    timestamps: true,
  }
);

module.exports = PaymentMethod;
