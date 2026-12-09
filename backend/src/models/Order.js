const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');
const { ORDER_STATUSES } = require('../utils/validators');

const Order = sequelize.define(
  'Order',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    order_code: {
      type: DataTypes.STRING(30),
      allowNull: false,
      unique: true,
    },
    user_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
    },
    service_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
    },
    customer_name: {
      type: DataTypes.STRING(120),
      allowNull: false,
    },
    phone_number: {
      type: DataTypes.STRING(30),
      allowNull: false,
    },
    total_clothes: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
      defaultValue: 0,
    },
    weight_kg: {
      type: DataTypes.DECIMAL(8, 2),
      allowNull: false,
      defaultValue: 1.0,
    },
    price_per_kg: {
      type: DataTypes.DECIMAL(12, 2),
      allowNull: false,
      defaultValue: 0.0,
    },
    laundry_subtotal: {
      type: DataTypes.DECIMAL(12, 2),
      allowNull: false,
      defaultValue: 0.0,
    },
    additional_service_fee: {
      type: DataTypes.DECIMAL(12, 2),
      allowNull: false,
      defaultValue: 0.0,
    },
    delivery_fee: {
      type: DataTypes.DECIMAL(12, 2),
      allowNull: false,
      defaultValue: 0.0,
    },
    total_price: {
      type: DataTypes.DECIMAL(12, 2),
      allowNull: false,
      defaultValue: 0.0,
    },
    status: {
      type: DataTypes.ENUM(...ORDER_STATUSES),
      allowNull: false,
      defaultValue: 'Pending',
    },
    pickup_address: {
      type: DataTypes.TEXT,
      allowNull: false,
    },
    pickup_latitude: {
      type: DataTypes.DECIMAL(10, 7),
      allowNull: true,
    },
    pickup_longitude: {
      type: DataTypes.DECIMAL(10, 7),
      allowNull: true,
    },
    pickup_date: {
      type: DataTypes.STRING(20),
      allowNull: true,
    },
    pickup_time: {
      type: DataTypes.STRING(20),
      allowNull: true,
    },
    delivery_address: {
      type: DataTypes.TEXT,
      allowNull: false,
    },
    delivery_latitude: {
      type: DataTypes.DECIMAL(10, 7),
      allowNull: true,
    },
    delivery_longitude: {
      type: DataTypes.DECIMAL(10, 7),
      allowNull: true,
    },
    delivery_schedule: {
      type: DataTypes.STRING(100),
      allowNull: true,
    },
    estimated_completion_at: {
      type: DataTypes.DATE,
      allowNull: true,
    },
    special_instructions: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
    admin_notes: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
    clothes_photo: {
      type: DataTypes.STRING(255),
      allowNull: true,
    },
  },
  {
    tableName: 'orders',
    timestamps: true,
    paranoid: true,
  }
);

module.exports = Order;
