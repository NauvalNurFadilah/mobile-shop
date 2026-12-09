import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/routing/app_router.dart';
import 'core/storage/storage_service.dart';
import 'core/theme/app_theme.dart';
import 'providers/admin_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/community_provider.dart';
import 'providers/laundry_provider.dart';
import 'providers/notification_provider.dart';
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  await storage.init();
  final apiService = ApiService(storage);

  runApp(DemoCinaxApp(storage: storage, apiService: apiService));
}

class DemoCinaxApp extends StatefulWidget {
  final StorageService storage;
  final ApiService apiService;

  const DemoCinaxApp({super.key, required this.storage, required this.apiService});

  @override
  State<DemoCinaxApp> createState() => _DemoCinaxAppState();
}

class _DemoCinaxAppState extends State<DemoCinaxApp> {
  late final AuthProvider _authProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider(storage: widget.storage, apiService: widget.apiService);
    _router = buildAppRouter(_authProvider);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider(create: (_) => LaundryProvider(widget.apiService)),
        ChangeNotifierProvider(create: (_) => CommunityProvider(widget.apiService)),
        ChangeNotifierProvider(create: (_) => NotificationProvider(widget.apiService)),
        ChangeNotifierProvider(create: (_) => AdminProvider(widget.apiService)),
      ],
      child: MaterialApp.router(
        title: 'DEMO CINAX',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _router,
      ),
    );
  }
}
