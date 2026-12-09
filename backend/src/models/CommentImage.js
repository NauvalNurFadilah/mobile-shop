const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const CommentImage = sequelize.define(
  'CommentImage',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    comment_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
    },
    image_path: {
      type: DataTypes.STRING(255),
      allowNull: false,
    },
  },
  {
    tableName: 'comment_images',
    timestamps: true,
  }
);

module.exports = CommentImage;
