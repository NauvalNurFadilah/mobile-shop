const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const PaymentQR = sequelize.define(
  'PaymentQR',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    payment_method_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: true,
    },
    provider: {
      type: DataTypes.STRING(60),
      allowNull: false,
    },
    account_name: {
      type: DataTypes.STRING(120),
      allowNull: false,
    },
    qr_image_path: {
      type: DataTypes.STRING(255),
      allowNull: false,
    },
    instructions: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
    is_active: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: true,
    },
  },
  {
    tableName: 'payment_qr',
    timestamps: true,
  }
);

module.exports = PaymentQR;
