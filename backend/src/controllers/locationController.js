const { Address, LaundryLocation } = require('../models');
const { successResponse, errorResponse } = require('../utils/responseHandler');

const getBusinessLocation = async (_req, res, next) => {
  try {
    const location = await LaundryLocation.findOne({ where: { is_active: true } });
    return successResponse(res, 'Business location retrieved.', location);
  } catch (err) {
    return next(err);
  }
};

const updateBusinessLocation = async (req, res, next) => {
  try {
    let location = await LaundryLocation.findOne({ where: { is_active: true } });
    const fields = [
      'business_name',
      'address',
      'phone_number',
      'latitude',
      'longitude',
      'pickup_radius_km',
      'delivery_radius_km',
      'base_delivery_fee',
      'business_hours',
      'pickup_area',
      'delivery_area',
    ];
    const updates = {};
    for (const f of fields) {
      if (req.body[f] !== undefined) updates[f] = req.body[f];
    }

    if (!location) {
      location = await LaundryLocation.create({
        business_name: updates.business_name || 'DEMO CINAX Laundry HQ',
        address: updates.address || 'Jakarta, Indonesia',
        latitude: updates.latitude || -6.2088,
        longitude: updates.longitude || 106.8456,
        business_hours: updates.business_hours || 'Mon - Sun: 07:00 - 21:00 WIB',
        ...updates,
      });
    } else {
      await location.update(updates);
    }

    return successResponse(res, 'Business location updated.', location);
  } catch (err) {
    return next(err);
  }
};

const getUserAddresses = async (req, res, next) => {
  try {
    const addresses = await Address.findAll({
      where: { user_id: req.user.id },
      order: [['is_default', 'DESC'], ['created_at', 'DESC']],
    });
    return successResponse(res, 'User addresses retrieved.', addresses);
  } catch (err) {
    return next(err);
  }
};

const addAddress = async (req, res, next) => {
  try {
    const { label, recipient_name, phone_number, full_address, city, latitude, longitude, notes, is_default } = req.body;
    if (is_default) {
      await Address.update({ is_default: false }, { where: { user_id: req.user.id } });
    }
    const address = await Address.create({
      user_id: req.user.id,
      label: label || 'Home',
      recipient_name: recipient_name || req.user.full_name,
      phone_number: phone_number || req.user.phone_number,
      full_address,
      city: city || null,
      latitude: latitude || null,
      longitude: longitude || null,
      notes: notes || null,
      is_default: Boolean(is_default),
    });
    return successResponse(res, 'Address saved.', address, 201);
  } catch (err) {
    return next(err);
  }
};

const deleteAddress = async (req, res, next) => {
  try {
    const address = await Address.findOne({ where: { id: req.params.id, user_id: req.user.id } });
    if (!address) {
      return errorResponse(res, 'Address not found.', 404);
    }
    await address.destroy();
    return successResponse(res, 'Address deleted.');
  } catch (err) {
    return next(err);
  }
};

const confirmPickupLocation = async (req, res, next) => {
  try {
    const { full_address, latitude, longitude, label } = req.body;
    if (!full_address) {
      return errorResponse(res, 'Pickup address is required.', 422);
    }

    const address = await Address.create({
      user_id: req.user.id,
      label: label || 'Pickup Point',
      recipient_name: req.user.full_name,
      phone_number: req.user.phone_number,
      full_address,
      latitude: latitude || null,
      longitude: longitude || null,
      is_default: false,
    });

    return successResponse(res, 'Pickup location confirmed.', address, 201);
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  getBusinessLocation,
  updateBusinessLocation,
  getUserAddresses,
  addAddress,
  deleteAddress,
  confirmPickupLocation,
};
