const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const Follow = sequelize.define(
  'Follow',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    follower_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
    },
    following_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
    },
  },
  {
    tableName: 'follows',
    timestamps: true,
    indexes: [
      {
        unique: true,
        fields: ['follower_id', 'following_id'],
      },
    ],
  }
);

module.exports = Follow;
