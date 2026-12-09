'use strict';

const { seedCoreData } = require('../utils/seedCore');

module.exports = {
  async up() {
    await seedCoreData();
  },

  async down(queryInterface) {
    await queryInterface.bulkDelete('settings', { scope: 'system' }, {});
    await queryInterface.bulkDelete('laundry_locations', null, {});
    await queryInterface.bulkDelete('payment_methods', null, {});
    await queryInterface.bulkDelete('clothing_items', null, {});
    await queryInterface.bulkDelete('services', null, {});
    await queryInterface.bulkDelete('roles', null, {});
  },
};
