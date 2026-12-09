import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/toast_helper.dart';
import '../../models/service_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/laundry_provider.dart';
import '../camera/camera_capture_screen.dart';
import '../location/location_picker_screen.dart';

class NewBookingScreen extends StatefulWidget {
  const NewBookingScreen({super.key});

  @override
  State<NewBookingScreen> createState() => _NewBookingScreenState();
}

class _NewBookingScreenState extends State<NewBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _pickupAddrCtrl = TextEditingController();
  final _deliveryAddrCtrl = TextEditingController();
  final _pickupDateCtrl = TextEditingController();
  final _pickupTimeCtrl = TextEditingController();
  final _deliveryScheduleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _weightCtrl = TextEditingController(text: '3');

  int? _selectedServiceId;
  final Map<String, int> _quantities = {};
  bool _includeDelivery = true;
  double? _pickupLat;
  double? _pickupLng;
  double? _deliveryLat;
  double? _deliveryLng;
  XFile? _clothesPhoto;
  Uint8List? _clothesPhotoBytes;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _nameCtrl.text = user.fullName;
      _phoneCtrl.text = user.phoneNumber;
      _pickupAddrCtrl.text = user.address ?? '';
      _deliveryAddrCtrl.text = user.address ?? '';
    }
    final now = DateTime.now().toUtc().add(const Duration(hours: 7));
    _pickupDateCtrl.text = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _pickupTimeCtrl.text = '10:00 WIB';
    _deliveryScheduleCtrl.text = 'Next Day - 15:00 WIB';

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<LaundryProvider>();
      if (provider.services.isEmpty) {
        await provider.loadInitialCatalog();
      }
      if (mounted && provider.services.isNotEmpty && _selectedServiceId == null) {
        setState(() {
          _selectedServiceId = provider.services.first.id;
        });
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _pickupAddrCtrl.dispose();
    _deliveryAddrCtrl.dispose();
    _pickupDateCtrl.dispose();
    _pickupTimeCtrl.dispose();
    _deliveryScheduleCtrl.dispose();
    _notesCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  int get _totalClothes => _quantities.values.fold(0, (a, b) => a + b);

  LaundryServiceModel? _currentService(List<LaundryServiceModel> services) {
    if (services.isEmpty) return null;
    return services.firstWhere(
      (s) => s.id == _selectedServiceId,
      orElse: () => services.first,
    );
  }

  double _previewWeight(LaundryServiceModel? service, List<ClothingCategoryModel> items) {
    final minW = service?.minWeightKg ?? 1.0;
    final manual = double.tryParse(_weightCtrl.text.trim()) ?? 0;
    double fromItems = 0;
    for (final cat in items) {
      final qty = _quantities[cat.categoryKey] ?? 0;
      fromItems += qty * cat.estimatedWeightKg;
    }
    final base = manual > 0 ? manual : fromItems;
    return base < minW ? minW : base;
  }

  double _previewExtra(LaundryServiceModel? service, List<ClothingCategoryModel> items) {
    double extra = service?.additionalFee ?? 0;
    for (final cat in items) {
      final qty = _quantities[cat.categoryKey] ?? 0;
      extra += qty * cat.extraPrice;
    }
    return extra;
  }

  Future<void> _pickLocation({required bool isPickup}) async {
    final res = await Navigator.push<PickedLocationResult>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          title: isPickup ? 'Select Pickup Location' : 'Select Delivery Location',
          initialAddress: isPickup ? _pickupAddrCtrl.text : _deliveryAddrCtrl.text,
          initialLat: isPickup ? _pickupLat : _deliveryLat,
          initialLng: isPickup ? _pickupLng : _deliveryLng,
        ),
      ),
    );
    if (res == null || !mounted) return;
    setState(() {
      if (isPickup) {
        _pickupAddrCtrl.text = res.address;
        _pickupLat = res.latitude;
        _pickupLng = res.longitude;
        if (_deliveryAddrCtrl.text.trim().isEmpty) {
          _deliveryAddrCtrl.text = res.address;
          _deliveryLat = res.latitude;
          _deliveryLng = res.longitude;
        }
      } else {
        _deliveryAddrCtrl.text = res.address;
        _deliveryLat = res.latitude;
        _deliveryLng = res.longitude;
      }
    });
  }

  Future<void> _captureClothesPhoto() async {
    final file = await Navigator.push<XFile>(
      context,
      MaterialPageRoute(builder: (_) => const CameraCaptureScreen(title: 'Clothes Photo')),
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _clothesPhoto = file;
      _clothesPhotoBytes = bytes;
    });
  }

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<LaundryProvider>();
    final service = _currentService(provider.services);
    if (service == null) {
      ToastHelper.showError(context, 'Please select a laundry service.');
      return;
    }

    final itemsPayload = <Map<String, dynamic>>[];
    for (final cat in provider.clothingItems) {
      final qty = _quantities[cat.categoryKey] ?? 0;
      if (qty > 0) {
        itemsPayload.add({
          'clothing_item_id': cat.id,
          'category_key': cat.categoryKey,
          'item_name': cat.name,
          'quantity': qty,
        });
      }
    }

    final weight = _previewWeight(service, provider.clothingItems);
    final created = await provider.submitOrder(
      serviceId: service.id,
      customerName: _nameCtrl.text.trim(),
      phoneNumber: _phoneCtrl.text.trim(),
      weightKg: weight,
      items: itemsPayload,
      pickupAddress: _pickupAddrCtrl.text.trim(),
      pickupLat: _pickupLat,
      pickupLng: _pickupLng,
      pickupDate: _pickupDateCtrl.text.trim(),
      pickupTime: _pickupTimeCtrl.text.trim(),
      deliveryAddress: _deliveryAddrCtrl.text.trim().isEmpty
          ? _pickupAddrCtrl.text.trim()
          : _deliveryAddrCtrl.text.trim(),
      deliveryLat: _deliveryLat,
      deliveryLng: _deliveryLng,
      deliverySchedule: _deliveryScheduleCtrl.text.trim(),
      specialInstructions: _notesCtrl.text.trim(),
      clothesPhoto: _clothesPhoto,
    );

    if (!mounted) return;
    if (created != null) {
      ToastHelper.showSuccess(context, 'Order ${created.orderCode} created! Proceed to payment.');
      context.push('/payment/${created.id}', extra: created);
    } else {
      ToastHelper.showError(context, provider.error ?? 'Failed to submit order.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LaundryProvider>();
    final service = _currentService(provider.services);
    final weight = _previewWeight(service, provider.clothingItems);
    final pricePerKg = service?.pricePerKg ?? 10000;
    final laundryPrice = weight * pricePerKg;
    final additionalFee = _previewExtra(service, provider.clothingItems);
    final deliveryFee = _includeDelivery ? (provider.businessLocation?.baseDeliveryFee ?? 5000) : 0.0;
    final totalPreview = laundryPrice + additionalFee + deliveryFee;

    final isWide = !Responsive.isMobile(context);

    final formColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('1. Customer & Service', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'Customer Name', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Customer name required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_outlined)),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Phone number required' : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  value: service?.id,
                  decoration: const InputDecoration(
                    labelText: 'Laundry Service',
                    prefixIcon: Icon(Icons.local_laundry_service_outlined),
                  ),
                  items: provider.services
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text('${s.name} (${AppFormatters.rupiah(s.pricePerKg)}/KG)'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _selectedServiceId = val),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('2. Clothing Quantity Calculator',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.softPurple,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$_totalClothes Pieces',
                        style: const TextStyle(color: AppColors.primaryPurple, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...provider.clothingItems.map((cat) {
                  final qty = _quantities[cat.categoryKey] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text(
                                '~${cat.estimatedWeightKg} KG/pc${cat.extraPrice > 0 ? ' • +${AppFormatters.rupiah(cat.extraPrice)}' : ''}',
                                style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: qty > 0
                              ? () => setState(() {
                                    _quantities[cat.categoryKey] = qty - 1;
                                    final est = provider.clothingItems.fold<double>(
                                      0,
                                      (sum, c) => sum + ((_quantities[c.categoryKey] ?? 0) * c.estimatedWeightKg),
                                    );
                                    if (est > 0) _weightCtrl.text = est.toStringAsFixed(1);
                                  })
                              : null,
                          icon: const Icon(Icons.remove_circle_outline, color: AppColors.primaryPurple),
                        ),
                        SizedBox(
                          width: 28,
                          child: Text(
                            '$qty',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() {
                            _quantities[cat.categoryKey] = qty + 1;
                            final est = provider.clothingItems.fold<double>(
                              0,
                              (sum, c) => sum + ((_quantities[c.categoryKey] ?? 0) * c.estimatedWeightKg),
                            );
                            if (est > 0) _weightCtrl.text = est.toStringAsFixed(1);
                          }),
                          icon: const Icon(Icons.add_circle_rounded, color: AppColors.primaryPurple),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _weightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Laundry Weight (KG)',
                    helperText: 'Minimum ${service?.minWeightKg ?? 1} KG for selected service',
                    prefixIcon: const Icon(Icons.scale_outlined),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('3. Pickup & Delivery Schedule',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _pickupAddrCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Pickup Address',
                    prefixIcon: const Icon(Icons.my_location_rounded),
                    suffixIcon: IconButton(
                      tooltip: 'Pick on Map / GPS',
                      onPressed: () => _pickLocation(isPickup: true),
                      icon: const Icon(Icons.map_rounded, color: AppColors.primaryPurple),
                    ),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Pickup address required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _pickupDateCtrl,
                        decoration: const InputDecoration(labelText: 'Pickup Date'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _pickupTimeCtrl,
                        decoration: const InputDecoration(labelText: 'Pickup Time'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _deliveryAddrCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Delivery Address',
                    prefixIcon: const Icon(Icons.local_shipping_outlined),
                    suffixIcon: IconButton(
                      tooltip: 'Pick Delivery Point on Map',
                      onPressed: () => _pickLocation(isPickup: false),
                      icon: const Icon(Icons.map_rounded, color: AppColors.primaryPurple),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _deliveryScheduleCtrl,
                  decoration: const InputDecoration(labelText: 'Preferred Delivery Schedule'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Special Instructions (e.g. gentle detergent, no fragrance)',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _captureClothesPhoto,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(_clothesPhoto == null ? 'Optional Clothes Photo' : 'Change Photo'),
                    ),
                    if (_clothesPhotoBytes != null) ...[
                      const SizedBox(width: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(_clothesPhotoBytes!, width: 52, height: 52, fit: BoxFit.cover),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );

    final summaryCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Price Preview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text(
              'Final authoritative total is verified by Express.js on submission.',
              style: TextStyle(fontSize: 12, color: AppColors.mutedText),
            ),
            const Divider(height: 24),
            _SummaryRow('Total Clothes', '$_totalClothes Pieces'),
            _SummaryRow('Laundry Weight', '${weight.toStringAsFixed(1)} KG'),
            _SummaryRow('Price Per KG', AppFormatters.rupiah(pricePerKg)),
            _SummaryRow('Laundry Price', AppFormatters.rupiah(laundryPrice)),
            _SummaryRow('Additional Service', AppFormatters.rupiah(additionalFee)),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include Pickup & Delivery', style: TextStyle(fontSize: 14)),
              value: _includeDelivery,
              onChanged: (v) => setState(() => _includeDelivery = v),
            ),
            _SummaryRow('Delivery Fee', AppFormatters.rupiah(deliveryFee)),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('TOTAL', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                Text(
                  AppFormatters.rupiah(totalPreview),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryPurple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: provider.isLoading ? null : _submitOrder,
              child: provider.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                    )
                  : const Text('Submit & Proceed to Payment'),
            ),
          ],
        ),
      ),
    );

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: formColumn),
                  const SizedBox(width: 20),
                  Expanded(flex: 2, child: summaryCard),
                ],
              )
            : Column(
                children: [
                  formColumn,
                  const SizedBox(height: 16),
                  summaryCard,
                ],
              ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.mutedText)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.darkText)),
        ],
      ),
    );
  }
}
