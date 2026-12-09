import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/notification_model.dart';
import '../models/order_model.dart';
import '../models/payment_model.dart';
import '../models/service_model.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../services/order_service.dart';
import '../services/payment_service.dart';

class LaundryProvider extends ChangeNotifier {
  final ApiService apiService;
  late final OrderService orderService;
  late final PaymentService paymentService;
  late final LocationService locationService;

  LaundryProvider(this.apiService) {
    orderService = OrderService(apiService);
    paymentService = PaymentService(apiService);
    locationService = LocationService(apiService);
  }

  List<LaundryServiceModel> services = [];
  List<ClothingCategoryModel> clothingItems = [];
  List<OrderModel> orders = [];
  List<PaymentMethodModel> paymentMethods = [];
  List<PaymentModel> paymentHistory = [];
  List<AddressModel> addresses = [];
  BusinessLocationModel? businessLocation;
  Map<String, dynamic> userDashboard = {};
  bool isLoading = false;
  String? error;

  Future<void> loadInitialCatalog() async {
    try {
      final results = await Future.wait([
        orderService.getServices(),
        orderService.getClothingItems(),
        paymentService.getPaymentMethods(),
        locationService.getBusinessLocation(),
      ]);
      services = results[0] as List<LaundryServiceModel>;
      clothingItems = results[1] as List<ClothingCategoryModel>;
      paymentMethods = results[2] as List<PaymentMethodModel>;
      businessLocation = results[3] as BusinessLocationModel;
      notifyListeners();
    } catch (e) {
      error = e.toString();
      notifyListeners();
    }
  }

  Future<void> loadUserDashboard() async {
    isLoading = true;
    notifyListeners();
    try {
      userDashboard = await orderService.getUserDashboard();
      orders = await orderService.getOrders();
      paymentHistory = await paymentService.getPaymentHistory();
      error = null;
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadOrders({String? status}) async {
    isLoading = true;
    notifyListeners();
    try {
      orders = await orderService.getOrders(status: status);
      error = null;
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAddresses() async {
    try {
      addresses = await locationService.getUserAddresses();
      notifyListeners();
    } catch (_) {}
  }

  Future<OrderModel?> submitOrder({
    required int serviceId,
    required String customerName,
    required String phoneNumber,
    required double weightKg,
    required List<Map<String, dynamic>> items,
    required String pickupAddress,
    double? pickupLat,
    double? pickupLng,
    String? pickupDate,
    String? pickupTime,
    required String deliveryAddress,
    double? deliveryLat,
    double? deliveryLng,
    String? deliverySchedule,
    String? specialInstructions,
    XFile? clothesPhoto,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final created = await orderService.createOrder(
        serviceId: serviceId,
        customerName: customerName,
        phoneNumber: phoneNumber,
        weightKg: weightKg,
        items: items,
        pickupAddress: pickupAddress,
        pickupLat: pickupLat,
        pickupLng: pickupLng,
        pickupDate: pickupDate,
        pickupTime: pickupTime,
        deliveryAddress: deliveryAddress,
        deliveryLat: deliveryLat,
        deliveryLng: deliveryLng,
        deliverySchedule: deliverySchedule,
        specialInstructions: specialInstructions,
        clothesPhoto: clothesPhoto,
      );
      await loadUserDashboard();
      return created;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
