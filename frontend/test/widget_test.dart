import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/core/utils/formatters.dart';
import 'package:frontend/core/widgets/adaptive_shell.dart';
import 'package:frontend/core/widgets/cinax_logo.dart';
import 'package:frontend/features/onboarding/onboarding_screen.dart';
import 'package:frontend/models/community_model.dart';
import 'package:frontend/models/order_model.dart';

void main() {
  test('AppFormatters formats Indonesian Rupiah and Jakarta DateTime', () {
    expect(AppFormatters.rupiah(60000), contains('60.000'));
    final formatted = AppFormatters.formatJakartaDateTime('2026-12-04T08:00:00.000Z');
    expect(formatted, contains('15:00 WIB'));
  });

  test('OrderModel and PostModel parse comment images strictly under comments', () {
    final order = OrderModel.fromJson({
      'id': 1,
      'order_code': 'CINAX-00001',
      'user_id': 2,
      'service_id': 1,
      'customer_name': 'Alex Johnson',
      'phone_number': '08123456',
      'total_clothes': 12,
      'weight_kg': '5.00',
      'price_per_kg': '10000.00',
      'laundry_subtotal': '50000.00',
      'additional_service_fee': '5000.00',
      'delivery_fee': '5000.00',
      'total_price': '60000.00',
      'status': 'Washing',
      'pickup_address': 'Jakarta',
      'delivery_address': 'Jakarta',
    });
    expect(order.orderCode, 'CINAX-00001');
    expect(order.totalPrice, 60000);

    final post = PostModel.fromJson({
      'id': 10,
      'user_id': 1,
      'title': 'Super Fast Laundry Service!',
      'description': 'My clothes were cleaned beautifully!',
      'rating': 5,
      'images': [
        {'id': 1, 'post_id': 10, 'image_path': '/uploads/community/user1.png'}
      ],
      'comments': [
        {
          'id': 20,
          'post_id': 10,
          'user_id': 2,
          'comment_text': 'Mine looks amazing too!',
          'images': [
            {'id': 2, 'comment_id': 20, 'image_path': '/uploads/comments/user2.png'}
          ],
        }
      ],
    });
    expect(post.images.single.imagePath, '/uploads/community/user1.png');
    expect(post.comments.single.images.single.imagePath, '/uploads/comments/user2.png');
  });

  testWidgets('OnboardingScreen renders 4 slides and Skip/Next buttons', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const OnboardingScreen(),
      ),
    );
    expect(find.text('Professional Laundry Service'), findsOneWidget);
    expect(find.text('SKIP'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Track Your Laundry Anytime'), findsOneWidget);
  });

  testWidgets('AdaptiveShell switches between Bottom Navigation on mobile and Sidebar on desktop', (tester) async {
    const destinations = [
      NavDestinationItem(label: 'Home', icon: Icons.home_outlined, activeIcon: Icons.home, route: '/'),
      NavDestinationItem(label: 'Orders', icon: Icons.list_alt, activeIcon: Icons.list, route: '/orders'),
    ];

    // Mobile width (400px)
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: AdaptiveShell(
          title: 'Home',
          currentIndex: 0,
          destinations: destinations,
          onSelectIndex: (_) {},
          body: const Center(child: CinaxLogo()),
        ),
      ),
    );
    expect(find.byType(NavigationBar), findsOneWidget);

    // Desktop width (1280px)
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpWidget(
      MaterialApp(
        home: AdaptiveShell(
          title: 'Home',
          currentIndex: 0,
          destinations: destinations,
          onSelectIndex: (_) {},
          body: const Center(child: CinaxLogo()),
        ),
      ),
    );
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('DEMO CINAX'), findsOneWidget);
    expect(AppColors.primaryPurple.value, 0xFF7055E8);
  });
}
