const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const ClothingItem = sequelize.define(
  'ClothingItem',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    name: {
      type: DataTypes.STRING(80),
      allowNull: false,
      unique: true,
    },
    category_key: {
      type: DataTypes.STRING(50),
      allowNull: false,
      unique: true,
    },
    estimated_weight_kg: {
      type: DataTypes.DECIMAL(5, 2),
      allowNull: false,
      defaultValue: 0.25,
    },
    extra_price: {
      type: DataTypes.DECIMAL(12, 2),
      allowNull: false,
      defaultValue: 0.0,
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
    tableName: 'clothing_items',
    timestamps: true,
  }
);

module.exports = ClothingItem;
