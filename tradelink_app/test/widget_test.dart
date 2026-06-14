import 'package:flutter_test/flutter_test.dart';
import 'package:tradelink_app/config/constants.dart';
import 'package:tradelink_app/features/reports/presentation/screens/reports_menu_screen.dart';

void main() {
  test('Phase 1 placeholder test', () {
    expect(1 + 1, 2);
  });

  test('reports menu is visible when purchase report access is granted', () {
    final entries = visibleReportEntries((permission) =>
        permission == Permissions.purchaseReport);

    expect(entries.length, 3);
    expect(entries.map((e) => e.title).toList(),
        containsAll(['Sales Report', 'Stock Report', 'Cash Collection']));
  });

  test('reports menu is hidden when no report permission is granted', () {
    final entries = visibleReportEntries((_) => false);

    expect(entries, isEmpty);
  });
}
