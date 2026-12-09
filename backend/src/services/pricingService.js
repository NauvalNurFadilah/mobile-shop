const { Service, ClothingItem, LaundryLocation } = require('../models');

/**
 * Server-side authoritative laundry pricing calculation.
 * Never trusts client-submitted prices.
 */
const calculateOrderPricing = async ({ serviceId, weightKg, items = [], includeDelivery = true }) => {
  const service = await Service.findOne({
    where: { id: serviceId, is_active: true },
  });

  if (!service) {
    const err = new Error('Selected laundry service is not available.');
    err.statusCode = 404;
    throw err;
  }

  const allClothingItems = await ClothingItem.findAll({ where: { is_active: true } });
  const clothingById = new Map(allClothingItems.map((c) => [c.id, c]));
  const clothingByKey = new Map(allClothingItems.map((c) => [c.category_key, c]));
  const clothingByName = new Map(allClothingItems.map((c) => [c.name.toLowerCase(), c]));

  let totalClothes = 0;
  let estimatedWeightFromItems = 0;
  let itemExtraFees = 0;
  const resolvedItems = [];

  for (const rawItem of items) {
    const qty = Math.max(0, parseInt(rawItem.quantity || 0, 10) || 0);
    if (qty <= 0) continue;

    let catalogItem = null;
    if (rawItem.clothing_item_id) {
      catalogItem = clothingById.get(Number(rawItem.clothing_item_id));
    } else if (rawItem.category_key) {
      catalogItem = clothingByKey.get(String(rawItem.category_key));
    } else if (rawItem.item_name) {
      catalogItem = clothingByName.get(String(rawItem.item_name).toLowerCase());
    }

    const itemName = catalogItem ? catalogItem.name : String(rawItem.item_name || 'Other Clothes').slice(0, 80);
    const unitWeight = catalogItem ? parseFloat(catalogItem.estimated_weight_kg) : 0.3;
    const unitExtra = catalogItem ? parseFloat(catalogItem.extra_price) : 0;

    totalClothes += qty;
    estimatedWeightFromItems += unitWeight * qty;
    itemExtraFees += unitExtra * qty;

    resolvedItems.push({
      clothing_item_id: catalogItem ? catalogItem.id : null,
      item_name: itemName,
      quantity: qty,
      estimated_weight_kg: Number((unitWeight * qty).toFixed(2)),
      extra_price: Number((unitExtra * qty).toFixed(2)),
    });
  }

  const minWeight = parseFloat(service.min_weight_kg) || 1.0;
  const requestedWeight = parseFloat(weightKg) || 0;
  const effectiveWeight = Math.max(minWeight, requestedWeight > 0 ? requestedWeight : estimatedWeightFromItems);
  const roundedWeight = Number(effectiveWeight.toFixed(2));

  const pricePerKg = parseFloat(service.price_per_kg);
  const laundrySubtotal = Number((roundedWeight * pricePerKg).toFixed(2));
  const serviceAdditionalFee = parseFloat(service.additional_fee) || 0;
  const additionalServiceFee = Number((serviceAdditionalFee + itemExtraFees).toFixed(2));

  let deliveryFee = 0;
  if (includeDelivery) {
    const location = await LaundryLocation.findOne({ where: { is_active: true } });
    deliveryFee = location ? parseFloat(location.base_delivery_fee) : 5000;
  }

  const totalPrice = Number((laundrySubtotal + additionalServiceFee + deliveryFee).toFixed(2));

  return {
    service,
    totalClothes,
    weightKg: roundedWeight,
    pricePerKg,
    laundrySubtotal,
    additionalServiceFee,
    deliveryFee,
    totalPrice,
    resolvedItems,
  };
};

module.exports = {
  calculateOrderPricing,
};
