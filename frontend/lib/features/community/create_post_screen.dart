import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/toast_helper.dart';
import '../../providers/community_provider.dart';
import '../../providers/laundry_provider.dart';
import '../camera/camera_capture_screen.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();
  int _rating = 5;
  int? _selectedServiceId;
  int? _selectedOrderId;
  final List<XFile> _images = [];
  final List<Uint8List> _imageBytes = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final laundry = context.read<LaundryProvider>();
      if (laundry.services.isEmpty) laundry.loadInitialCatalog();
      if (laundry.orders.isEmpty) laundry.loadOrders();
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final file = await Navigator.push<XFile>(
      context,
      MaterialPageRoute(builder: (_) => const CameraCaptureScreen(title: 'Add Clothes Photo')),
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _images.add(file);
      _imageBytes.add(bytes);
    });
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;
    final laundry = context.read<LaundryProvider>();
    final community = context.read<CommunityProvider>();
    final service = _selectedServiceId != null
        ? laundry.services.where((s) => s.id == _selectedServiceId).firstOrNull
        : null;

    final post = await community.publishPost(
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      rating: _rating,
      durationMinutes: int.tryParse(_durationCtrl.text.trim()),
      serviceId: _selectedServiceId,
      serviceName: service?.name,
      orderId: _selectedOrderId,
      images: _images,
    );

    if (!mounted) return;
    if (post != null) {
      ToastHelper.showSuccess(context, 'Post published to CINAX Community!');
      Navigator.pop(context, true);
    } else {
      ToastHelper.showError(context, community.error ?? 'Failed to publish post.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final laundry = context.watch<LaundryProvider>();
    final community = context.watch<CommunityProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Create Community Post')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Post Title',
                      hintText: 'Super Fast Laundry Service!',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Title is required' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _descCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'Share your laundry experience, tips, or review...',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Description is required' : null,
                  ),
                  const SizedBox(height: 14),
                  const Text('Star Rating', style: TextStyle(fontWeight: FontWeight.w700)),
                  Row(
                    children: List.generate(
                      5,
                      (i) => IconButton(
                        onPressed: () => setState(() => _rating = i + 1),
                        icon: Icon(
                          i < _rating ? Icons.star_rounded : Icons.star_border_rounded,
                          color: Colors.amber,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    value: _selectedServiceId,
                    decoration: const InputDecoration(labelText: 'Laundry Service (optional)'),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Select Service')),
                      ...laundry.services.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))),
                    ],
                    onChanged: (v) => setState(() => _selectedServiceId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    value: _selectedOrderId,
                    decoration: const InputDecoration(
                      labelText: 'Link Verified Order (optional)',
                      helperText: 'Links a verified order badge vs user-submitted claim',
                    ),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('None (User Experience)')),
                      ...laundry.orders.map(
                        (o) => DropdownMenuItem(value: o.id, child: Text('${o.orderCode} (${o.status})')),
                      ),
                    ],
                    onChanged: (v) => setState(() => _selectedOrderId = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _durationCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Laundry Duration (Minutes, optional)'),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _addPhoto,
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Add / Take Photo'),
                      ),
                      ...List.generate(
                        _imageBytes.length,
                        (idx) => Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(_imageBytes[idx], width: 72, height: 72, fit: BoxFit.cover),
                            ),
                            Positioned(
                              right: 0,
                              top: 0,
                              child: InkWell(
                                onTap: () => setState(() {
                                  _images.removeAt(idx);
                                  _imageBytes.removeAt(idx);
                                }),
                                child: const CircleAvatar(
                                  radius: 10,
                                  backgroundColor: AppColors.danger,
                                  child: Icon(Icons.close, size: 12, color: AppColors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: community.isLoading ? null : _publish,
                    child: community.isLoading
                        ? const CircularProgressIndicator(color: AppColors.white)
                        : const Text('Publish Post'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
