const fs = require('fs');
const path = require('path');
const {
  Role,
  Service,
  ClothingItem,
  PaymentMethod,
  PaymentQR,
  LaundryLocation,
  Setting,
} = require('../models');

async function seedCoreData() {
  const roles = [
    { id: 1, name: 'super_admin', description: 'Super Administrator with full system control' },
    { id: 2, name: 'admin', description: 'Laundry Administrator managing orders, services, and payments' },
    { id: 3, name: 'user', description: 'Registered laundry customer and community member' },
  ];
  for (const r of roles) {
    await Role.findOrCreate({ where: { name: r.name }, defaults: r });
  }

  const services = [
    {
      name: 'Wash & Fold',
      slug: 'wash-and-fold',
      description: 'Everyday washing, gentle tumble drying, and neat folding.',
      price_per_kg: 10000,
      additional_fee: 0,
      min_weight_kg: 2,
      duration_hours: 24,
      is_active: true,
    },
    {
      name: 'Wash & Iron',
      slug: 'wash-and-iron',
      description: 'Deep clean wash, fragrance finish, and crisp steam ironing.',
      price_per_kg: 15000,
      additional_fee: 0,
      min_weight_kg: 2,
      duration_hours: 36,
      is_active: true,
    },
    {
      name: 'Dry Cleaning',
      slug: 'dry-cleaning',
      description: 'Delicate solvent care for suits, coats, silk, and formal wear.',
      price_per_kg: 20000,
      additional_fee: 5000,
      min_weight_kg: 1,
      duration_hours: 48,
      is_active: true,
    },
    {
      name: 'Ironing Only',
      slug: 'ironing-only',
      description: 'Professional steam press and hanger/fold finishing.',
      price_per_kg: 12000,
      additional_fee: 0,
      min_weight_kg: 1,
      duration_hours: 12,
      is_active: true,
    },
    {
      name: 'Express Laundry',
      slug: 'express-laundry',
      description: 'Priority 6-hour express wash, dry, and iron turnaround.',
      price_per_kg: 25000,
      additional_fee: 5000,
      min_weight_kg: 1,
      duration_hours: 6,
      is_active: true,
    },
    {
      name: 'Blanket Cleaning',
      slug: 'blanket-cleaning',
      description: 'Sanitized deep wash for comforters, duvets, and thick blankets.',
      price_per_kg: 30000,
      additional_fee: 5000,
      min_weight_kg: 1,
      duration_hours: 48,
      is_active: true,
    },
    {
      name: 'Bed Sheet Cleaning',
      slug: 'bed-sheet-cleaning',
      description: 'Fresh linen treatment for bed sheets, pillowcases, and covers.',
      price_per_kg: 22000,
      additional_fee: 0,
      min_weight_kg: 1,
      duration_hours: 36,
      is_active: true,
    },
    {
      name: 'Shoe Cleaning',
      slug: 'shoe-cleaning',
      description: 'Hand-brushed sneaker and footwear detailing and deodorizing.',
      price_per_kg: 35000,
      additional_fee: 5000,
      min_weight_kg: 1,
      duration_hours: 48,
      is_active: true,
    },
  ];
  for (const s of services) {
    await Service.findOrCreate({ where: { slug: s.slug }, defaults: s });
  }

  const clothingItems = [
    { name: 'Shirts', category_key: 'shirts', estimated_weight_kg: 0.25, extra_price: 0, icon_name: 'checkroom' },
    { name: 'T-Shirts', category_key: 't_shirts', estimated_weight_kg: 0.2, extra_price: 0, icon_name: 'dry_cleaning' },
    { name: 'Trousers', category_key: 'trousers', estimated_weight_kg: 0.4, extra_price: 0, icon_name: 'accessibility' },
    { name: 'Jeans', category_key: 'jeans', estimated_weight_kg: 0.6, extra_price: 0, icon_name: 'layers' },
    { name: 'Jackets', category_key: 'jackets', estimated_weight_kg: 0.75, extra_price: 2000, icon_name: 'shield' },
    { name: 'Dresses', category_key: 'dresses', estimated_weight_kg: 0.45, extra_price: 2000, icon_name: 'woman' },
    { name: 'Skirts', category_key: 'skirts', estimated_weight_kg: 0.3, extra_price: 0, icon_name: 'style' },
    { name: 'Blankets', category_key: 'blankets', estimated_weight_kg: 1.5, extra_price: 5000, icon_name: 'bed' },
    { name: 'Bed Sheets', category_key: 'bed_sheets', estimated_weight_kg: 1.0, extra_price: 3000, icon_name: 'king_bed' },
    { name: 'Towels', category_key: 'towels', estimated_weight_kg: 0.5, extra_price: 0, icon_name: 'spa' },
    { name: 'Other Clothes', category_key: 'other_clothes', estimated_weight_kg: 0.3, extra_price: 0, icon_name: 'inventory_2' },
  ];
  for (const item of clothingItems) {
    await ClothingItem.findOrCreate({ where: { category_key: item.category_key }, defaults: item });
  }

  const paymentMethods = [
    {
      code: 'QRIS',
      name: 'QRIS (All E-Wallets & Banking)',
      category: 'qris',
      provider_type: 'manual',
      account_name: 'DEMO CINAX LAUNDRY',
      account_number: 'ID1020030040050',
      instructions: 'Scan the QRIS code with any Indonesian e-wallet or mobile banking app, then upload proof or await instant confirmation.',
      icon_name: 'qr_code_2',
      is_active: true,
    },
    {
      code: 'OVO',
      name: 'OVO',
      category: 'ewallet',
      provider_type: 'manual',
      account_name: 'DEMO CINAX Official',
      account_number: '0812-8899-0011',
      instructions: 'Open OVO app, scan the OVO QR or transfer to 0812-8899-0011, and upload your receipt.',
      icon_name: 'account_balance_wallet',
      is_active: true,
    },
    {
      code: 'DANA',
      name: 'DANA',
      category: 'ewallet',
      provider_type: 'manual',
      account_name: 'DEMO CINAX Official',
      account_number: '0812-8899-0012',
      instructions: 'Open DANA app, scan the DANA QR or transfer to 0812-8899-0012, and upload your receipt.',
      icon_name: 'wallet',
      is_active: true,
    },
    {
      code: 'GOPAY',
      name: 'GoPay',
      category: 'ewallet',
      provider_type: 'manual',
      account_name: 'DEMO CINAX Official',
      account_number: '0812-8899-0013',
      instructions: 'Open Gojek/GoPay app, scan the GoPay QR or send to 0812-8899-0013.',
      icon_name: 'payments',
      is_active: true,
    },
    {
      code: 'SHOPEEPAY',
      name: 'ShopeePay',
      category: 'ewallet',
      provider_type: 'manual',
      account_name: 'DEMO CINAX Official',
      account_number: '0812-8899-0014',
      instructions: 'Open Shopee app, select ShopeePay, scan QR or transfer to 0812-8899-0014.',
      icon_name: 'shopping_bag',
      is_active: true,
    },
    {
      code: 'BANK_TRANSFER',
      name: 'Bank Transfer (BCA / Mandiri / BRI)',
      category: 'bank_transfer',
      provider_type: 'manual',
      account_name: 'PT DEMO CINAX INDONESIA',
      account_number: 'BCA 8820-1122-3344',
      instructions: 'Transfer exact total to BCA 8820-1122-3344 a/n PT DEMO CINAX INDONESIA and upload transfer slip.',
      icon_name: 'account_balance',
      is_active: true,
    },
    {
      code: 'TOKOPEDIA',
      name: 'Tokopedia Payment Channel',
      category: 'marketplace',
      provider_type: 'manual',
      account_name: 'DEMO CINAX Official Store',
      account_number: 'TOKPED-CINAX-01',
      instructions: 'Complete checkout via supported Tokopedia payment channel and enter or upload payment confirmation.',
      icon_name: 'storefront',
      is_active: true,
    },
    {
      code: 'GATEWAY_QRIS',
      name: 'Dynamic QRIS (Midtrans / Xendit)',
      category: 'gateway',
      provider_type: 'midtrans',
      account_name: 'DEMO CINAX Gateway',
      account_number: 'AUTO-VERIFY',
      instructions: 'Dynamic QRIS automatically generated and verified by payment gateway.',
      icon_name: 'qr_code_scanner',
      is_active: true,
    },
  ];
  for (const pm of paymentMethods) {
    await PaymentMethod.findOrCreate({ where: { code: pm.code }, defaults: pm });
  }

  const locCount = await LaundryLocation.count();
  if (locCount === 0) {
    await LaundryLocation.create({
      business_name: 'DEMO CINAX Laundry & Care HQ',
      address: 'Jl. Jend. Sudirman No. 52, Senayan, Jakarta Selatan, DKI Jakarta 12190',
      phone_number: '+62 21 5550 1234',
      latitude: -6.2246,
      longitude: 106.8097,
      pickup_radius_km: 15.0,
      delivery_radius_km: 15.0,
      base_delivery_fee: 5000.0,
      business_hours: 'Mon - Sun: 07:00 - 21:00 WIB',
      pickup_area: 'Jakarta Selatan, Jakarta Pusat, Jakarta Barat',
      delivery_area: 'Greater Jakarta (Jabodetabek)',
      is_active: true,
    });
  }

  const systemSettings = [
    { user_id: null, scope: 'system', setting_key: 'app_name', setting_value: 'DEMO CINAX' },
    { user_id: null, scope: 'system', setting_key: 'currency', setting_value: 'IDR' },
    { user_id: null, scope: 'system', setting_key: 'timezone', setting_value: 'Asia/Jakarta' },
    { user_id: null, scope: 'system', setting_key: 'default_delivery_fee', setting_value: '5000' },
    { user_id: null, scope: 'system', setting_key: 'payment_provider', setting_value: process.env.PAYMENT_PROVIDER || 'manual' },
  ];
  for (const st of systemSettings) {
    await Setting.findOrCreate({
      where: { user_id: st.user_id, scope: st.scope, setting_key: st.setting_key },
      defaults: st,
    });
  }

  if (process.env.NODE_ENV !== 'test') {
    const defaultQrFile = path.resolve(__dirname, '../../uploads/payment-qr/image.png');
    if (fs.existsSync(defaultQrFile)) {
      const qrisMethod = await PaymentMethod.findOne({ where: { code: 'QRIS' } });
      await PaymentQR.findOrCreate({
        where: { qr_image_path: '/uploads/payment-qr/image.png' },
        defaults: {
          payment_method_id: qrisMethod ? qrisMethod.id : null,
          provider: 'QRIS',
          account_name: 'JASAITFREELANCE - DEMO CINAX',
          qr_image_path: '/uploads/payment-qr/image.png',
          instructions: 'Scan QRIS code using OVO, DANA, GoPay, ShopeePay, or any mobile banking app, then upload payment proof.',
          is_active: true,
        },
      });
    }
  }
}

module.exports = { seedCoreData };
