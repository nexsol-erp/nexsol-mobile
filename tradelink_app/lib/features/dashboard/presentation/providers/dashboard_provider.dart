import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/constants.dart';
import '../../../../router/app_router.dart';
import '../../../../shared/widgets/permission_guard.dart';
import '../../domain/models/dashboard_menu_item.dart';

/// Full ordered list of all possible dashboard tiles.
const _allMenuItems = <DashboardMenuItem>[
  DashboardMenuItem(
    id: 'pos',
    title: 'POS Billing',
    subtitle: 'Create sales bills',
    icon: Icons.point_of_sale_rounded,
    route: AppRoutes.pos,
    color: Color(0xFF1565C0),
    permission: Permissions.posBilling,
  ),
  DashboardMenuItem(
    id: 'reports',
    title: 'Reports',
    subtitle: 'Sales, stock & more',
    icon: Icons.bar_chart_rounded,
    route: AppRoutes.reportsMenu,
    color: Color(0xFF2E7D32),
    permission: Permissions.salesReport,
  ),
  DashboardMenuItem(
    id: 'physical_stock',
    title: 'Physical Stock',
    subtitle: 'Count & correct stock',
    icon: Icons.fact_check_rounded,
    route: AppRoutes.physicalStock,
    color: Color(0xFF00695C),
    permission: Permissions.physicalStock,
  ),
  DashboardMenuItem(
    id: 'expiry_scanner',
    title: 'AI Scanner',
    subtitle: 'Scan batch & expiry',
    icon: Icons.document_scanner_rounded,
    route: AppRoutes.expiryScanner,
    color: Color(0xFF6A1B9A),
    permission: Permissions.physicalStock,
  ),
  DashboardMenuItem(
    id: 'printer',
    title: 'Printer',
    subtitle: 'Bluetooth settings',
    icon: Icons.print_rounded,
    route: AppRoutes.printerSettings,
    color: Color(0xFF00838F),
    permission: null,
  ),
  DashboardMenuItem(
    id: 'settings',
    title: 'Settings',
    subtitle: 'App preferences',
    icon: Icons.settings_rounded,
    route: AppRoutes.settings,
    color: Color(0xFF455A64),
    permission: null,
  ),
];

/// Returns only the menu items the current user is allowed to see.
final visibleMenuItemsProvider = Provider<List<DashboardMenuItem>>((ref) {
  final checker = ref.watch(permissionCheckerProvider);
  return _allMenuItems.where((item) {
    if (item.permission == null) return true;
    return checker.has(item.permission!);
  }).toList();
});
