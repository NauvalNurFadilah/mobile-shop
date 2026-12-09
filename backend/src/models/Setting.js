const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const Setting = sequelize.define(
  'Setting',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    user_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: true,
    },
    setting_key: {
      type: DataTypes.STRING(100),
      allowNull: false,
    },
    setting_value: {
      type: DataTypes.TEXT,
      allowNull: true,
    },
    scope: {
      type: DataTypes.ENUM('system', 'user'),
      allowNull: false,
      defaultValue: 'user',
    },
  },
  {
    tableName: 'settings',
    timestamps: true,
    indexes: [
      {
        unique: true,
        fields: ['user_id', 'setting_key', 'scope'],
      },
    ],
  }
);

module.exports = Setting;
