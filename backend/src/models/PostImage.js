const { DataTypes } = require('sequelize');
const sequelize = require('../config/database');

const PostImage = sequelize.define(
  'PostImage',
  {
    id: {
      type: DataTypes.INTEGER.UNSIGNED,
      autoIncrement: true,
      primaryKey: true,
    },
    post_id: {
      type: DataTypes.INTEGER.UNSIGNED,
      allowNull: false,
    },
    image_path: {
      type: DataTypes.STRING(255),
      allowNull: false,
    },
    caption: {
      type: DataTypes.STRING(150),
      allowNull: true,
    },
  },
  {
    tableName: 'post_images',
    timestamps: true,
  }
);

module.exports = PostImage;
