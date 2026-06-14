import 'package:flutter/material.dart';

/// A single tile in the dashboard grid.
class DashboardMenuItem {
  const DashboardMenuItem({
    required this.id,
    required this.title,
    required this.icon,
    required this.route,
    required this.color,
    this.permission,
    this.subtitle,
    this.badge,
  });

  final String id;
  final String title;
  final IconData icon;
  final String route;
  final Color color;

  /// Riverpod permission string. `null` means always visible.
  final String? permission;

  final String? subtitle;

  /// Optional badge text (e.g. "New", notification count).
  final String? badge;
}
