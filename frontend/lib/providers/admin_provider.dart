import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/order_model.dart';
import '../models/payment_model.dart';
import '../models/service_model.dart';
import '../models/user_model.dart';
import '../services/admin_service.dart';
import '../services/api_service.dart';
import '../services/order_service.dart';

class AdminProvider extends ChangeNotifier {
  final ApiService apiService;
  late final AdminService _adminService;
  late final OrderService _orderService;

  AdminProvider(this.apiService) {
    _adminService = AdminService(apiService);
    _orderService = OrderService(apiService);
  }

  Map<String, dynamic> dashboard = {};
  List<UserModel> users = [];
  List<OrderModel> orders = [];
  List<LaundryServiceModel> services = [];
  List<PaymentModel> payments = [];
  List<PaymentQRModel> qrCodes = [];
  Map<String, dynamic> revenueReport = {};
  List<dynamic> communityReports = [];
  bool isLoading = false;
  String? error;

  AdminService get adminService => _adminService;

  Future<void> loadDashboard() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      dashboard = await _adminService.getDashboard();
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUsers({String search = ''}) async {
    isLoading = true;
    notifyListeners();
    try {
      users = await _adminService.getUsers(search: search);
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadOrders({String? status, String search = ''}) async {
    isLoading = true;
    notifyListeners();
    try {
      orders = await _adminService.getOrders(status: status, search: search);
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadServices() async {
    isLoading = true;
    notifyListeners();
    try {
      services = await _orderService.getServices(includeInactive: true);
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadPayments({String? status}) async {
    isLoading = true;
    notifyListeners();
    try {
      payments = await _adminService.getPayments(status: status);
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadQRCodes() async {
    isLoading = true;
    notifyListeners();
    try {
      qrCodes = await _adminService.getPaymentQRs();
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadRevenue({String? search, String? methodCode}) async {
    isLoading = true;
    notifyListeners();
    try {
      revenueReport = await _adminService.getRevenueReport(search: search, methodCode: methodCode);
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadReports() async {
    isLoading = true;
    notifyListeners();
    try {
      communityReports = await _adminService.getReports();
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadQR({
    required String provider,
    required String accountName,
    String? instructions,
    required XFile qrImage,
  }) async {
    try {
      await _adminService.createPaymentQR(
        provider: provider,
        accountName: accountName,
        instructions: instructions,
        qrImage: qrImage,
      );
      await loadQRCodes();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
