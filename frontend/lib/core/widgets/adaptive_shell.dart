import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../utils/responsive.dart';
import 'cinax_logo.dart';

class NavDestinationItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;

  const NavDestinationItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
  });
}

class AdaptiveShell extends StatelessWidget {
  final String title;
  final int currentIndex;
  final List<NavDestinationItem> destinations;
  final ValueChanged<int> onSelectIndex;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final int unreadNotifications;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onLogout;
  final String? userLabel;
  final VoidCallback? onCenterActionTap;

  const AdaptiveShell({
    super.key,
    required this.title,
    required this.currentIndex,
    required this.destinations,
    required this.onSelectIndex,
    required this.body,
    this.actions,
    this.floatingActionButton,
    this.unreadNotifications = 0,
    this.onNotificationTap,
    this.onLogout,
    this.userLabel,
    this.onCenterActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenType = Responsive.getType(context);

        if (screenType == DeviceScreenType.desktop) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Row(
              children: [
                _DesktopSidebar(
                  destinations: destinations,
                  currentIndex: currentIndex,
                  onSelectIndex: onSelectIndex,
                  onLogout: onLogout,
                  userLabel: userLabel,
                ),
                Expanded(
                  child: Column(
                    children: [
                      _TopBar(
                        title: title,
                        actions: actions,
                        unreadNotifications: unreadNotifications,
                        onNotificationTap: onNotificationTap,
                      ),
                      Expanded(child: body),
                    ],
                  ),
                ),
              ],
            ),
            floatingActionButton: floatingActionButton,
          );
        }

        if (screenType == DeviceScreenType.tablet) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              title: Text(title),
              actions: _buildAppBarActions(),
            ),
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: currentIndex.clamp(0, destinations.length - 1),
                  onDestinationSelected: onSelectIndex,
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: AppColors.white,
                  indicatorColor: AppColors.softPurple,
                  selectedIconTheme: const IconThemeData(color: AppColors.primaryPurple),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppColors.primaryPurple,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                  destinations: destinations
                      .map(
                        (d) => NavigationRailDestination(
                          icon: Icon(d.icon),
                          selectedIcon: Icon(d.activeIcon),
                          label: Text(d.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1, color: AppColors.borderLight),
                Expanded(child: body),
              ],
            ),
            floatingActionButton: floatingActionButton,
          );
        }

        // Mobile layout with sleek bottom navigation bar (4 tabs + centered purple action button when available)
        final mobileItems = destinations.take(5).toList();
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(title),
            actions: _buildAppBarActions(),
          ),
          drawer: destinations.length > 5
              ? Drawer(
                  backgroundColor: AppColors.white,
                  child: SafeArea(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              const CinaxLogo(size: 42),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'DEMO CINAX',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.darkText,
                                      ),
                                    ),
                                    if (userLabel != null)
                                      Text(
                                        userLabel!,
                                        style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: ListView.builder(
                            itemCount: destinations.length,
                            itemBuilder: (ctx, i) {
                              final item = destinations[i];
                              final selected = i == currentIndex;
                              return ListTile(
                                leading: Icon(
                                  selected ? item.activeIcon : item.icon,
                                  color: selected ? AppColors.primaryPurple : AppColors.mutedText,
                                ),
                                title: Text(
                                  item.label,
                                  style: TextStyle(
                                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                    color: selected ? AppColors.primaryPurple : AppColors.darkText,
                                  ),
                                ),
                                selected: selected,
                                selectedTileColor: AppColors.softPurple.withValues(alpha: 0.45),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  onSelectIndex(i);
                                },
                              );
                            },
                          ),
                        ),
                        if (onLogout != null) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
                            title: const Text('Logout', style: TextStyle(color: AppColors.danger)),
                            onTap: () {
                              Navigator.pop(context);
                              onLogout!();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : null,
          body: body,
          floatingActionButton: onCenterActionTap != null
              ? FloatingActionButton(
                  elevation: 4,
                  shape: const CircleBorder(),
                  backgroundColor: AppColors.primaryPurple,
                  foregroundColor: AppColors.white,
                  onPressed: onCenterActionTap,
                  child: const Icon(Icons.add_rounded, size: 28),
                )
              : floatingActionButton,
          floatingActionButtonLocation:
              onCenterActionTap != null ? FloatingActionButtonLocation.centerDocked : null,
          bottomNavigationBar: NavigationBar(
            backgroundColor: AppColors.white,
            elevation: 6,
            indicatorColor: AppColors.softPurple,
            selectedIndex: currentIndex < mobileItems.length ? currentIndex : 0,
            onDestinationSelected: onSelectIndex,
            destinations: mobileItems
                .map(
                  (d) => NavigationDestination(
                    icon: Icon(d.icon, color: AppColors.mutedText),
                    selectedIcon: Icon(d.activeIcon, color: AppColors.primaryPurple),
                    label: d.label,
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }

  List<Widget> _buildAppBarActions() {
    return [
      if (onNotificationTap != null)
        IconButton(
          onPressed: onNotificationTap,
          icon: Badge(
            isLabelVisible: unreadNotifications > 0,
            label: Text('$unreadNotifications'),
            backgroundColor: AppColors.danger,
            child: const Icon(Icons.notifications_outlined),
          ),
        ),
      if (actions != null) ...actions!,
    ];
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final List<Widget>? actions;
  final int unreadNotifications;
  final VoidCallback? onNotificationTap;

  const _TopBar({
    required this.title,
    this.actions,
    this.unreadNotifications = 0,
    this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFEEEEF6))),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.darkText,
            ),
          ),
          const Spacer(),
          if (onNotificationTap != null)
            Container(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: IconButton(
                onPressed: onNotificationTap,
                icon: Badge(
                  isLabelVisible: unreadNotifications > 0,
                  label: Text('$unreadNotifications'),
                  backgroundColor: AppColors.danger,
                  child: const Icon(Icons.notifications_outlined, color: AppColors.darkText),
                ),
              ),
            ),
          if (actions != null) ...actions!,
        ],
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  final List<NavDestinationItem> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback? onLogout;
  final String? userLabel;

  const _DesktopSidebar({
    required this.destinations,
    required this.currentIndex,
    required this.onSelectIndex,
    this.onLogout,
    this.userLabel,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 256,
      child: Material(
        color: AppColors.white,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(right: BorderSide(color: Color(0xFFEEEEF6))),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                child: Row(
                  children: [
                    const CinaxLogo(size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'DEMO CINAX',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkText,
                            ),
                          ),
                          if (userLabel != null)
                            Text(
                              userLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: AppColors.mutedText),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFEEEEF6)),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  itemCount: destinations.length,
                  itemBuilder: (context, index) {
                    final item = destinations[index];
                    final selected = index == currentIndex;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        selected: selected,
                        selectedTileColor: AppColors.softPurple.withValues(alpha: 0.7),
                        leading: Icon(
                          selected ? item.activeIcon : item.icon,
                          color: selected ? AppColors.primaryPurple : AppColors.mutedText,
                          size: 20,
                        ),
                        title: Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? AppColors.primaryPurple : AppColors.darkText,
                          ),
                        ),
                        onTap: () => onSelectIndex(index),
                      ),
                    );
                  },
                ),
              ),
              if (onLogout != null) ...[
                const Divider(height: 1, color: Color(0xFFEEEEF6)),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    leading: const Icon(Icons.logout_rounded, color: AppColors.danger, size: 20),
                    title: const Text(
                      'Logout',
                      style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
                    ),
                    onTap: onLogout,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
