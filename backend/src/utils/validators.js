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

const PAYMENT_STATUSES = [
  'Unpaid',
  'Pending',
  'Paid',
  'Failed',
  'Rejected',
  'Refunded',
];

const CLOTHING_CATEGORIES = [
  'Shirts',
  'T-Shirts',
  'Trousers',
  'Jeans',
  'Jackets',
  'Dresses',
  'Skirts',
  'Blankets',
  'Bed Sheets',
  'Towels',
  'Other Clothes',
];

const ALLOWED_IMAGE_MIMES = [
  'image/png',
  'image/jpeg',
  'image/jpg',
  'image/webp',
];

const sanitizePagination = (query) => {
  const page = Math.max(1, parseInt(query.page || '1', 10) || 1);
  const limit = Math.min(100, Math.max(1, parseInt(query.limit || '20', 10) || 20));
  const offset = (page - 1) * limit;
  return { page, limit, offset };
};

module.exports = {
  ORDER_STATUSES,
  PAYMENT_STATUSES,
  CLOTHING_CATEGORIES,
  ALLOWED_IMAGE_MIMES,
  sanitizePagination,
};
