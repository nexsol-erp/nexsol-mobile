/// Storage keys used across the app
class StorageKeys {
  const StorageKeys._();

  // Secure storage (flutter_secure_storage)
  static const authToken = 'auth_token';

  // SharedPreferences (non-sensitive)
  static const tenantId = 'tenant_id';
  static const userProfile = 'user_profile';
  static const userRoles = 'user_roles';
  static const userBranches = 'user_branches';
  static const defaultBranch = 'default_branch';
  static const themeMode = 'theme_mode';
  static const defaultPrinter = 'default_printer';
  static const receiptModes = 'receipt_modes';
}

/// Permission role strings — must match what the backend sends
class Permissions {
  const Permissions._();

  static const posBilling = 'ROLE_POS';
  static const salesReport = 'ROLE_SALES_REPORT';
  static const stockReport = 'ROLE_STOCK_REPORT';
  static const purchaseReport = 'ROLE_PURCHASE_REPORT';
  static const printDuplicate = 'ROLE_PRINT_DUPLICATE';
  static const cancelBill = 'ROLE_CANCEL_BILL';
  static const applyDiscount = 'ROLE_DISCOUNT';
  static const changePrice = 'ROLE_CHANGE_PRICE';
  static const branchReports = 'ROLE_BRANCH_REPORT';
  static const physicalStock = 'ROLE_PHYSICAL_STOCK';
  static const admin = 'ROLE_ADMIN';
}

const int apiTimeoutSeconds = 30;
const int defaultPageSize = 20;
const String appName = 'TradeLink ERP';
