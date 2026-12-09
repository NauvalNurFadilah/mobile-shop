import 'package:geolocator/geolocator.dart';
import '../models/notification_model.dart';
import 'api_service.dart';

class LocationService {
  final ApiService _api;
  LocationService(this._api);

  Future<Position?> requestAndGetCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return null;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      return null;
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  Future<BusinessLocationModel> getBusinessLocation() async {
    final res = await _api.get('/location/business');
    return BusinessLocationModel.fromJson((res['data'] as Map<String, dynamic>?) ?? {});
  }

  Future<List<AddressModel>> getUserAddresses() async {
    final res = await _api.get('/location/address');
    return (res['data'] as List).map((e) => AddressModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<AddressModel> addAddress({
    required String label,
    required String fullAddress,
    String? recipientName,
    String? phoneNumber,
    String? city,
    double? latitude,
    double? longitude,
    bool isDefault = false,
  }) async {
    final res = await _api.post('/location/address', data: {
      'label': label,
      'full_address': fullAddress,
      if (recipientName != null) 'recipient_name': recipientName,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (city != null) 'city': city,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'is_default': isDefault,
    });
    return AddressModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteAddress(int id) => _api.delete('/location/address/$id');
}
