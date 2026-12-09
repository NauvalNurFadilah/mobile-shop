const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const LaundryLocation = sequelize.define(
  'LaundryLocation',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    business_name: {
      type: DataTypes.STRING(150),
      allowNull: false,
      defaultValue: 'DEMO CINAX Laundry HQ',
    },
    address: {
      type: DataTypes.TEXT,
      allowNull: false,
    },
    phone_number: {
      type: DataTypes.STRING(30),
      allowNull: true,
    },
    latitude: {
      type: DataTypes.DECIMAL(10, 7),
      allowNull: false,
      defaultValue: -6.2088,
    },
    longitude: {
      type: DataTypes.DECIMAL(10, 7),
      allowNull: false,
      defaultValue: 106.8456,
    },
    pickup_radius_km: {
      type: DataTypes.DECIMAL(5, 2),
      allowNull: false,
      defaultValue: 15.0,
    },
    delivery_radius_km: {
      type: DataTypes.DECIMAL(5, 2),
      allowNull: false,
      defaultValue: 15.0,
    },
    base_delivery_fee: {
      type: DataTypes.DECIMAL(12, 2),
      allowNull: false,
      defaultValue: 5000.0,
    },
    business_hours: {
      type: DataTypes.STRING(255),
      allowNull: false,
      defaultValue: 'Mon - Sun: 07:00 - 21:00 WIB',
    },
    pickup_area: {
      type: DataTypes.STRING(255),
      allowNull: true,
    },
    delivery_area: {
      type: DataTypes.STRING(255),
      allowNull: true,
    },
    is_active: {
      type: DataTypes.BOOLEAN,
      allowNull: false,
      defaultValue: true,
    },
  },
  {
    tableName: 'laundry_locations',
    timestamps: true,
  }
);

module.exports = LaundryLocation;
