const { Service, ClothingItem } = require('../models');
const { successResponse, errorResponse } = require('../utils/responseHandler');
const { toPublicUploadPath, removeUploadFile } = require('../middleware/uploadMiddleware');

const listServices = async (req, res, next) => {
  try {
    const includeInactive = req.query.include_inactive === 'true' && (req.userRole === 'admin' || req.userRole === 'super_admin');
    const where = includeInactive ? {} : { is_active: true };
    const services = await Service.findAll({
      where,
      order: [['id', 'ASC']],
    });
    return successResponse(res, 'Services retrieved.', services);
  } catch (err) {
    return next(err);
  }
};

const listClothingItems = async (_req, res, next) => {
  try {
    const items = await ClothingItem.findAll({
      where: { is_active: true },
      order: [['id', 'ASC']],
    });
    return successResponse(res, 'Clothing categories retrieved.', items);
  } catch (err) {
    return next(err);
  }
};

const createService = async (req, res, next) => {
  try {
    const { name, description, price_per_kg, additional_fee, min_weight_kg, duration_hours, is_active } = req.body;
    const slug = (req.body.slug || name)
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-|-$/g, '');

    const existing = await Service.findOne({ where: { slug } });
    if (existing) {
      return errorResponse(res, 'A service with this name or slug already exists.', 409);
    }

    const imagePath = req.file ? toPublicUploadPath('services', req.file.filename) : null;

    const service = await Service.create({
      name: name.trim(),
      slug,
      description: description || null,
      price_per_kg: parseFloat(price_per_kg),
      additional_fee: additional_fee !== undefined ? parseFloat(additional_fee) : 0,
      min_weight_kg: min_weight_kg !== undefined ? parseFloat(min_weight_kg) : 1,
      duration_hours: duration_hours !== undefined ? parseInt(duration_hours, 10) : 24,
      image_path: imagePath,
      is_active: is_active !== undefined ? String(is_active) !== 'false' : true,
    });

    return successResponse(res, 'Service created.', service, 201);
  } catch (err) {
    return next(err);
  }
};

const updateService = async (req, res, next) => {
  try {
    const service = await Service.findByPk(req.params.id);
    if (!service) {
      return errorResponse(res, 'Service not found.', 404);
    }

    const updates = {};
    if (req.body.name !== undefined) updates.name = req.body.name.trim();
    if (req.body.description !== undefined) updates.description = req.body.description;
    if (req.body.price_per_kg !== undefined) updates.price_per_kg = parseFloat(req.body.price_per_kg);
    if (req.body.additional_fee !== undefined) updates.additional_fee = parseFloat(req.body.additional_fee);
    if (req.body.min_weight_kg !== undefined) updates.min_weight_kg = parseFloat(req.body.min_weight_kg);
    if (req.body.duration_hours !== undefined) updates.duration_hours = parseInt(req.body.duration_hours, 10);
    if (req.body.is_active !== undefined) {
      updates.is_active = typeof req.body.is_active === 'boolean' ? req.body.is_active : req.body.is_active !== 'false';
    }

    if (req.file) {
      if (service.image_path) removeUploadFile(service.image_path);
      updates.image_path = toPublicUploadPath('services', req.file.filename);
    }

    await service.update(updates);
    return successResponse(res, 'Service updated.', service);
  } catch (err) {
    return next(err);
  }
};

const deleteService = async (req, res, next) => {
  try {
    const service = await Service.findByPk(req.params.id);
    if (!service) {
      return errorResponse(res, 'Service not found.', 404);
    }
    await service.destroy();
    return successResponse(res, 'Service deleted.');
  } catch (err) {
    return next(err);
  }
};

module.exports = {
  listServices,
  listClothingItems,
  createService,
  updateService,
  deleteService,
};
