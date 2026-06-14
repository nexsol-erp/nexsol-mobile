/// Nexsol ERP API endpoint builders.
/// All tenant-scoped paths embed tenantId from the login response.
class ApiEndpoints {
  const ApiEndpoints._();

  // ─── Auth ──────────────────────────────────────────────────────────────────
  static const login = '/api/login';
  static const signup = '/api/signup';
  static const sendOtp = '/api/send-otp';
  static const verifyOtp = '/api/verify-otp';

  // ─── Roles (shared DB — no tenantId) ──────────────────────────────────────
  static const roles = '/api/roles';
  static String deleteRole(String roleId) => '/api/roles/$roleId';

  // ─── Branches ──────────────────────────────────────────────────────────────
  static String branches(String tenantId) => '/api/$tenantId/branches';
  static String createBranch(String tenantId) => '/api/$tenantId/createbranch';
  static String updateBranch(String tenantId, String branchCode) =>
      '/api/$tenantId/branches/$branchCode';

  // ─── Users ─────────────────────────────────────────────────────────────────
  static String users(String tenantId) => '/api/$tenantId/users';
  static String userRoles(String tenantId, String userId) =>
      '/api/$tenantId/users/$userId/roles';

  // ─── Customers ─────────────────────────────────────────────────────────────
  static String customers(String tenantId) => '/api/$tenantId/customers';

  // ─── Items ─────────────────────────────────────────────────────────────────
  static String itemSearch(String tenantId) => '/api/$tenantId/items-search';
  static String itemSearchWithStock(String tenantId) =>
      '/api/$tenantId/items-search-with-stock';
  static String createItem(String tenantId) => '/api/$tenantId/items';
  static String itemBatchUpload(String tenantId, String branchCode) =>
      '/api/$tenantId/item-batch-upload/$branchCode';

  // ─── Receipt modes ─────────────────────────────────────────────────────────
  static String receiptModes(String tenantId) =>
      '/api/$tenantId/receipt-modes';

  // ─── Sales ─────────────────────────────────────────────────────────────────
  static String sales(String tenantId) => '/api/$tenantId/sales';
  static String branchwiseToday(String tenantId) =>
      '/api/$tenantId/sales/branchwise-today';
  static String salesSummaryTransaction(String tenantId) =>
      '/api/$tenantId/sales/summary-transaction';
  static String salesSummary(String tenantId) =>
      '/api/$tenantId/sales/summary';
  static String salesInvoice(String tenantId, String voucherNumber) =>
      '/api/$tenantId/sales/invoices/$voucherNumber';
  static String reprintVoucher(String tenantId) =>
      '/api/$tenantId/sales/reprintvoucher';
  static String salesData(String tenantId) => '/api/$tenantId/sales/salesdata';

  // ─── Inventory ─────────────────────────────────────────────────────────────
  static String stockReport(String tenantId) =>
      '/api/$tenantId/inventory/stock-report';
  static String branchStock(String tenantId) =>
      '/api/$tenantId/inventory/branch-stock';
  static String branchInventoryLedger(String tenantId) =>
      '/api/$tenantId/inventory/branch-inventory';
  static String stockCorrection(String tenantId) =>
      '/api/$tenantId/inventory/stock-correction';
  static String physicalStockEntries(String tenantId) =>
      '/api/$tenantId/physical-stock-entries';
  static String inventorySync(String tenantId, String branchCode) =>
      '/api/$tenantId/inventory/inventory-sync/$branchCode';

  // ─── Reports ───────────────────────────────────────────────────────────────
  static String itemSalesReport(String tenantId) =>
      '/api/$tenantId/reports/itemsales';
  static String stockTurnoverReport(String tenantId) =>
      '/api/$tenantId/reports/stock-turnover';
  static String hsnPurchaseReport(String tenantId) =>
      '/api/$tenantId/reports/purchase/hsn';
  static String salesPivotReport(String tenantId) =>
      '/api/$tenantId/reports/sales-report/pivot';

  // ─── Stock Transfer ────────────────────────────────────────────────────────
  static String stockTransfer(String tenantId) =>
      '/api/$tenantId/stock-transfer';
  static String stockTransferForBranch(String tenantId, String branchCode) =>
      '/api/$tenantId/stock-transfer/$branchCode';
}
