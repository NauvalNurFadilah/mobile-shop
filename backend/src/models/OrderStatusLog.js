const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');
const { ORDER_STATUSES } = require('../utils/validators');

const OrderStatusLog = sequelize.define(
  'OrderStatusLog',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    order_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
    },
    changed_by: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: true,
    },
    status: {
      type: DataTypes.ENUM(...ORDER_STATUSES),
      allowNull: false,
    },
    notes: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
    estimated_completion_at: {
      type: DataTypes.DATE,
      allowNull: true,
    },
  },
  {
    tableName: 'order_status_logs',
    timestamps: true,
  }
);

module.exports = OrderStatusLog;
