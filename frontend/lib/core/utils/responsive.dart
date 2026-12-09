import 'package:flutter/material.dart';

enum DeviceScreenType { mobile, tablet, desktop }

class Responsive {
  Responsive._();

  static DeviceScreenType getType(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1100) return DeviceScreenType.desktop;
    if (width >= 700) return DeviceScreenType.tablet;
    return DeviceScreenType.mobile;
  }

  static bool isMobile(BuildContext context) => getType(context) == DeviceScreenType.mobile;
  static bool isTablet(BuildContext context) => getType(context) == DeviceScreenType.tablet;
  static bool isDesktop(BuildContext context) => getType(context) == DeviceScreenType.desktop;

  static int gridColumns(BuildContext context, {int mobile = 1, int tablet = 2, int desktop = 4}) {
    switch (getType(context)) {
      case DeviceScreenType.desktop:
        return desktop;
      case DeviceScreenType.tablet:
        return tablet;
      case DeviceScreenType.mobile:
        return mobile;
    }
  }
}
