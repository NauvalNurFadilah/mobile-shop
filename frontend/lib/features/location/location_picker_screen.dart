import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/toast_helper.dart';
import '../../providers/laundry_provider.dart';

class PickedLocationResult {
  final String address;
  final double? latitude;
  final double? longitude;
  PickedLocationResult({required this.address, this.latitude, this.longitude});
}

class LocationPickerScreen extends StatefulWidget {
  final String title;
  final String? initialAddress;
  final double? initialLat;
  final double? initialLng;

  const LocationPickerScreen({
    super.key,
    this.title = 'Select Location',
    this.initialAddress,
    this.initialLat,
    this.initialLng,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final MapController _mapController = MapController();
  late final TextEditingController _addressCtrl;
  late LatLng _selectedPoint;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _addressCtrl = TextEditingController(text: widget.initialAddress ?? '');
    _selectedPoint = LatLng(widget.initialLat ?? -6.2246, widget.initialLng ?? 106.8097);
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestGpsLocation() async {
    final allow = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Allow Location Access'),
        content: const Text(
          'DEMO CINAX requests your GPS coordinates to automatically pin your pickup and delivery point on the map.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Manual Entry')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Allow Location Access')),
        ],
      ),
    );

    if (allow != true || !mounted) return;

    setState(() => _locating = true);
    try {
      final pos = await context.read<LaundryProvider>().locationService.requestAndGetCurrentPosition();
      if (!mounted) return;
      if (pos == null) {
        ToastHelper.showError(context, 'GPS unavailable or permission denied. You can tap the map or enter your address manually.');
      } else {
        setState(() {
          _selectedPoint = LatLng(pos.latitude, pos.longitude);
        });
        _mapController.move(_selectedPoint, 15.5);
        if (_addressCtrl.text.trim().isEmpty) {
          _addressCtrl.text =
              'Lat ${pos.latitude.toStringAsFixed(5)}, Lng ${pos.longitude.toStringAsFixed(5)}';
        }
        ToastHelper.showSuccess(context, 'GPS coordinates captured!');
      }
    } catch (e) {
      if (mounted) ToastHelper.showError(context, 'Location error: $e');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          TextButton.icon(
            onPressed: _locating ? null : _requestGpsLocation,
            icon: _locating
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location_rounded),
            label: const Text('Use GPS'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _selectedPoint,
                initialZoom: 14.0,
                onTap: (_, latLng) => setState(() => _selectedPoint = latLng),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.democinax.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selectedPoint,
                      width: 48,
                      height: 48,
                      child: const Icon(
                        Icons.location_pin,
                        color: AppColors.primaryPurple,
                        size: 44,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 12)],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Coordinates: ${_selectedPoint.latitude.toStringAsFixed(5)}, ${_selectedPoint.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _addressCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Full Street Address / Landmark',
                    hintText: 'Enter street address, building, floor, or notes',
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () {
                    final addr = _addressCtrl.text.trim();
                    if (addr.isEmpty) {
                      ToastHelper.showError(context, 'Please enter an address description.');
                      return;
                    }
                    Navigator.pop(
                      context,
                      PickedLocationResult(
                        address: addr,
                        latitude: _selectedPoint.latitude,
                        longitude: _selectedPoint.longitude,
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('Confirm Location'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
