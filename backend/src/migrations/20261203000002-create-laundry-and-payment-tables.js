'use strict';

const ORDER_STATUSES = [
  'Pending',
  'Confirmed',
  'Laundry Received',
  'Washing',
  'Drying',
  'Ironing',
  'Quality Checking',
  'Ready for Pickup',
  'Out for Delivery',
  'Completed',
  'Cancelled',
];

const PAYMENT_STATUSES = ['Unpaid', 'Pending', 'Paid', 'Failed', 'Rejected', 'Refunded'];

module.exports = {
  async up(queryInterface, Sequelize) {
    await queryInterface.createTable('services', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      name: { type: Sequelize.STRING(100), allowNull: false, unique: true },
      slug: { type: Sequelize.STRING(100), allowNull: false, unique: true },
      description: { type: Sequelize.TEXT, allowNull: true },
      price_per_kg: { type: Sequelize.DECIMAL(12, 2), allowNull: false, defaultValue: 10000.0 },
      additional_fee: { type: Sequelize.DECIMAL(12, 2), allowNull: false, defaultValue: 0.0 },
      min_weight_kg: { type: Sequelize.DECIMAL(6, 2), allowNull: false, defaultValue: 1.0 },
      duration_hours: { type: Sequelize.INTEGER.UNSIGNED, allowNull: false, defaultValue: 24 },
      image_path: { type: Sequelize.STRING(255), allowNull: true },
      is_active: { type: Sequelize.BOOLEAN, allowNull: false, defaultValue: true },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      deleted_at: { type: Sequelize.DATE, allowNull: true },
    });

    await queryInterface.createTable('clothing_items', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      name: { type: Sequelize.STRING(80), allowNull: false, unique: true },
      category_key: { type: Sequelize.STRING(50), allowNull: false, unique: true },
      estimated_weight_kg: { type: Sequelize.DECIMAL(5, 2), allowNull: false, defaultValue: 0.25 },
      extra_price: { type: Sequelize.DECIMAL(12, 2), allowNull: false, defaultValue: 0.0 },
      icon_name: { type: Sequelize.STRING(60), allowNull: true },
      is_active: { type: Sequelize.BOOLEAN, allowNull: false, defaultValue: true },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
    });

    await queryInterface.createTable('orders', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      order_code: { type: Sequelize.STRING(30), allowNull: false, unique: true },
      user_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'users', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'RESTRICT',
      },
      service_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'services', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'RESTRICT',
      },
      customer_name: { type: Sequelize.STRING(120), allowNull: false },
      phone_number: { type: Sequelize.STRING(30), allowNull: false },
      total_clothes: { type: Sequelize.INTEGER.UNSIGNED, allowNull: false, defaultValue: 0 },
      weight_kg: { type: Sequelize.DECIMAL(8, 2), allowNull: false, defaultValue: 1.0 },
      price_per_kg: { type: Sequelize.DECIMAL(12, 2), allowNull: false, defaultValue: 0.0 },
      laundry_subtotal: { type: Sequelize.DECIMAL(12, 2), allowNull: false, defaultValue: 0.0 },
      additional_service_fee: { type: Sequelize.DECIMAL(12, 2), allowNull: false, defaultValue: 0.0 },
      delivery_fee: { type: Sequelize.DECIMAL(12, 2), allowNull: false, defaultValue: 0.0 },
      total_price: { type: Sequelize.DECIMAL(12, 2), allowNull: false, defaultValue: 0.0 },
      status: { type: Sequelize.ENUM(...ORDER_STATUSES), allowNull: false, defaultValue: 'Pending' },
      pickup_address: { type: Sequelize.TEXT, allowNull: false },
      pickup_latitude: { type: Sequelize.DECIMAL(10, 7), allowNull: true },
      pickup_longitude: { type: Sequelize.DECIMAL(10, 7), allowNull: true },
      pickup_date: { type: Sequelize.STRING(20), allowNull: true },
      pickup_time: { type: Sequelize.STRING(20), allowNull: true },
      delivery_address: { type: Sequelize.TEXT, allowNull: false },
      delivery_latitude: { type: Sequelize.DECIMAL(10, 7), allowNull: true },
      delivery_longitude: { type: Sequelize.DECIMAL(10, 7), allowNull: true },
      delivery_schedule: { type: Sequelize.STRING(100), allowNull: true },
      estimated_completion_at: { type: Sequelize.DATE, allowNull: true },
      special_instructions: { type: Sequelize.TEXT, allowNull: true },
      admin_notes: { type: Sequelize.TEXT, allowNull: true },
      clothes_photo: { type: Sequelize.STRING(255), allowNull: true },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      deleted_at: { type: Sequelize.DATE, allowNull: true },
    });
    await queryInterface.addIndex('orders', ['user_id']);
    await queryInterface.addIndex('orders', ['status']);
    await queryInterface.addIndex('orders', ['created_at']);

    await queryInterface.createTable('order_items', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      order_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'orders', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'CASCADE',
      },
      clothing_item_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: true,
        references: { model: 'clothing_items', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'SET NULL',
      },
      item_name: { type: Sequelize.STRING(80), allowNull: false },
      quantity: { type: Sequelize.INTEGER.UNSIGNED, allowNull: false, defaultValue: 0 },
      estimated_weight_kg: { type: Sequelize.DECIMAL(8, 2), allowNull: false, defaultValue: 0.0 },
      extra_price: { type: Sequelize.DECIMAL(12, 2), allowNull: false, defaultValue: 0.0 },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
    });
    await queryInterface.addIndex('order_items', ['order_id']);

    await queryInterface.createTable('order_status_logs', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      order_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'orders', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'CASCADE',
      },
      changed_by: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: true,
        references: { model: 'users', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'SET NULL',
      },
      status: { type: Sequelize.ENUM(...ORDER_STATUSES), allowNull: false },
      notes: { type: Sequelize.TEXT, allowNull: true },
      estimated_completion_at: { type: Sequelize.DATE, allowNull: true },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
    });
    await queryInterface.addIndex('order_status_logs', ['order_id']);

    await queryInterface.createTable('payment_methods', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      code: { type: Sequelize.STRING(50), allowNull: false, unique: true },
      name: { type: Sequelize.STRING(100), allowNull: false },
      category: {
        type: Sequelize.ENUM('qris', 'ewallet', 'bank_transfer', 'marketplace', 'gateway'),
        allowNull: false,
        defaultValue: 'ewallet',
      },
      provider_type: {
        type: Sequelize.ENUM('manual', 'midtrans', 'xendit'),
        allowNull: false,
        defaultValue: 'manual',
      },
      account_name: { type: Sequelize.STRING(120), allowNull: true },
      account_number: { type: Sequelize.STRING(80), allowNull: true },
      instructions: { type: Sequelize.TEXT, allowNull: true },
      icon_name: { type: Sequelize.STRING(60), allowNull: true },
      is_active: { type: Sequelize.BOOLEAN, allowNull: false, defaultValue: true },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
    });

    await queryInterface.createTable('payment_qr', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      payment_method_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: true,
        references: { model: 'payment_methods', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'SET NULL',
      },
      provider: { type: Sequelize.STRING(60), allowNull: false },
      account_name: { type: Sequelize.STRING(120), allowNull: false },
      qr_image_path: { type: Sequelize.STRING(255), allowNull: false },
      instructions: { type: Sequelize.TEXT, allowNull: true },
      is_active: { type: Sequelize.BOOLEAN, allowNull: false, defaultValue: true },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
    });

    await queryInterface.createTable('payments', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      transaction_ref: { type: Sequelize.STRING(80), allowNull: false, unique: true },
      order_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'orders', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'RESTRICT',
      },
      user_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'users', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'RESTRICT',
      },
      payment_method_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: true,
        references: { model: 'payment_methods', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'SET NULL',
      },
      method_code: { type: Sequelize.STRING(50), allowNull: false, defaultValue: 'QRIS' },
      provider: {
        type: Sequelize.ENUM('manual', 'midtrans', 'xendit'),
        allowNull: false,
        defaultValue: 'manual',
      },
      amount: { type: Sequelize.DECIMAL(12, 2), allowNull: false, defaultValue: 0.0 },
      status: { type: Sequelize.ENUM(...PAYMENT_STATUSES), allowNull: false, defaultValue: 'Unpaid' },
      gateway_transaction_id: { type: Sequelize.STRING(150), allowNull: true },
      dynamic_qr_string: { type: Sequelize.TEXT, allowNull: true },
      payment_url: { type: Sequelize.STRING(500), allowNull: true },
      va_number: { type: Sequelize.STRING(100), allowNull: true },
      expires_at: { type: Sequelize.DATE, allowNull: true },
      paid_at: { type: Sequelize.DATE, allowNull: true },
      verified_by: { type: Sequelize.INTEGER.UNSIGNED, allowNull: true },
      verification_notes: { type: Sequelize.TEXT, allowNull: true },
      raw_gateway_response: { type: Sequelize.TEXT, allowNull: true },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
    });
    await queryInterface.addIndex('payments', ['order_id']);
    await queryInterface.addIndex('payments', ['user_id']);
    await queryInterface.addIndex('payments', ['status']);

    await queryInterface.createTable('payment_proofs', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      payment_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'payments', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'CASCADE',
      },
      user_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'users', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'CASCADE',
      },
      image_path: { type: Sequelize.STRING(255), allowNull: false },
      sender_name: { type: Sequelize.STRING(120), allowNull: true },
      notes: { type: Sequelize.TEXT, allowNull: true },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
    });

    await queryInterface.createTable('refunds', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      payment_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'payments', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'RESTRICT',
      },
      order_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'orders', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'RESTRICT',
      },
      processed_by: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'users', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'RESTRICT',
      },
      amount: { type: Sequelize.DECIMAL(12, 2), allowNull: false },
      reason: { type: Sequelize.TEXT, allowNull: false },
      status: { type: Sequelize.ENUM('Pending', 'Completed', 'Rejected'), allowNull: false, defaultValue: 'Completed' },
      refunded_at: { type: Sequelize.DATE, allowNull: true },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
    });

    await queryInterface.createTable('reviews', {
      id: { type: Sequelize.INTEGER.UNSIGNED, autoIncrement: true, primaryKey: true },
      user_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'users', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'CASCADE',
      },
      order_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        unique: true,
        references: { model: 'orders', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'CASCADE',
      },
      service_id: {
        type: Sequelize.INTEGER.UNSIGNED,
        allowNull: false,
        references: { model: 'services', key: 'id' },
        onUpdate: 'CASCADE',
        onDelete: 'CASCADE',
      },
      rating: { type: Sequelize.TINYINT.UNSIGNED, allowNull: false },
      review_text: { type: Sequelize.TEXT, allowNull: true },
      created_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
      updated_at: { type: Sequelize.DATE, allowNull: false, defaultValue: Sequelize.literal('CURRENT_TIMESTAMP') },
    });
  },

  async down(queryInterface) {
    await queryInterface.dropTable('reviews');
    await queryInterface.dropTable('refunds');
    await queryInterface.dropTable('payment_proofs');
    await queryInterface.dropTable('payments');
    await queryInterface.dropTable('payment_qr');
    await queryInterface.dropTable('payment_methods');
    await queryInterface.dropTable('order_status_logs');
    await queryInterface.dropTable('order_items');
    await queryInterface.dropTable('orders');
    await queryInterface.dropTable('clothing_items');
    await queryInterface.dropTable('services');
  },
};
