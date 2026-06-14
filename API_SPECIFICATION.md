# Nexsol Server — API Specification

**Version**: 1.0  
**Date**: 2026-06-03  
**Purpose**: Mobile Application Development Reference  
**Base URL**: `http://<host>:8080`

---

## Table of Contents

1. [Overview](#overview)
2. [Authentication](#authentication)
3. [Multi-Tenancy](#multi-tenancy)
4. [Common Conventions](#common-conventions)
5. [Endpoints](#endpoints)
   - [Auth](#1-auth)
   - [Users](#2-users)
   - [Roles](#3-roles)
   - [Branches](#4-branches)
   - [Customers](#5-customers)
   - [Suppliers](#6-suppliers)
   - [Items](#7-items)
   - [Sales](#8-sales)
   - [Purchase](#9-purchase)
   - [GRN](#10-grn)
   - [Inventory](#11-inventory)
   - [Stock Transfer](#12-stock-transfer)
   - [Menus](#13-menus)
   - [KOT](#14-kot)
   - [Production](#15-production)
   - [Reports](#16-reports)
   - [WeighBridge](#17-weighbridge)
   - [File Upload](#18-file-upload)
   - [AI Predictions](#19-ai-predictions)
   - [Admin](#20-admin)
6. [Error Handling](#error-handling)
7. [Mobile Integration Guide](#mobile-integration-guide)

---

## Overview

### Technology Stack
| Layer | Technology |
|-------|-----------|
| Framework | Spring Boot 3.1.1 |
| Java | 17 |
| Database | PostgreSQL |
| ORM | Hibernate 6 / Spring Data JPA |
| Auth | JWT (stateless) |
| Build | Maven |

### Architecture
- **Multi-tenant**: Each tenant has an isolated database; the `tenantId` in the URL path determines which database is used.
- **Stateless**: No server-side sessions. Every request must include a valid JWT.
- **CORS**: All origins allowed (`*`). Mobile clients will not encounter CORS restrictions.

---

## Authentication

### Token-Based (JWT)

All endpoints except the ones listed below require a valid JWT token.

**Public endpoints (no token required)**:
- `POST /api/login`
- `POST /api/signup`
- `POST /api/send-otp`
- `POST /api/verify-otp`
- `/api/updates/**`

**Sending the token**:

Include the JWT in the `Authorization` header for every protected request:

```
Authorization: Bearer <token>
```

The token is obtained from the login response (`LoginResponse.token`).

---

## Multi-Tenancy

Most endpoints are scoped to a tenant via a path variable:

```
/api/{tenantId}/...
```

The `tenantId` is returned by the login endpoint as `tenancyId`. Store it after login and include it in every subsequent request path.

**Exception**: `/api/roles/**` routes to the shared `nexsoldb` database and does not require `tenantId`.

---

## Common Conventions

### Date Formats
| Format | Usage |
|--------|-------|
| `yyyy-MM-dd` | Date-only parameters (`fromDate`, `toDate`) |
| `yyyy-MM-dd'T'HH:mm:ss` | Full date-time |
| `yyyy-MM-dd'T'HH:mm` | WeighBridge date-time |

### Pagination Parameters
Applicable to any endpoint that returns a `Page<T>` response.

| Parameter | Default | Description |
|-----------|---------|-------------|
| `page` | `0` | 0-indexed page number |
| `size` | `10` | Records per page |
| `sortField` | varies | Field name to sort by |
| `sortOrder` | `asc` | `asc` or `desc` |

**Paginated Response Shape**:
```json
{
  "content": [],
  "totalElements": 100,
  "totalPages": 10,
  "number": 0,
  "size": 10
}
```

### Standard Success/Error Response
```json
{
  "success": true,
  "message": "Operation completed",
  "data": {}
}
```

```json
{
  "success": false,
  "message": "Error description",
  "data": null
}
```

---

## Endpoints

---

### 1. Auth

**Base path**: `/api`

#### POST `/api/login`
Authenticate a user and receive a JWT token.

**Request Body**:
```json
{
  "username": "string",
  "password": "string"
}
```

**Response**:
```json
{
  "success": true,
  "message": "Login successful",
  "tenancyId": "string",
  "roles": ["ROLE_ADMIN", "ROLE_USER"],
  "token": "eyJhbGciOiJIUzI1NiJ9..."
}
```

> Store `tenancyId` and `token` immediately after login.

---

#### POST `/api/signup`
Register a new user.

**Request Body**:
```json
{
  "username": "string",
  "password": "string",
  "email": "string",
  "phone": "string"
}
```

**Response**:
```json
{ "success": true }
```

---

#### POST `/api/send-otp`
Send an OTP to a registered email.

**Request Body**:
```json
{ "email": "string" }
```

**Response**:
```json
{ "success": true }
```

---

#### POST `/api/verify-otp`
Verify the OTP received via email.

**Request Body**:
```json
{
  "mobileNumber": "string",
  "otp": "string"
}
```

**Response**: `true` | `false`

---

### 2. Users

**Base path**: `/api`

#### GET `/api/{tenantId}/users`
Get all users for the tenant.

**Response**: `Array<User>`
```json
[
  {
    "id": "uuid",
    "username": "string",
    "email": "string",
    "phone": "string",
    "roles": ["ROLE_ADMIN"]
  }
]
```

---

#### PUT `/api/{tenantId}/users/{userId}/roles`
Update roles for a user.

**Request Body**: `Array<String>`
```json
["ROLE_ADMIN", "ROLE_SALES"]
```

**Response**:
```json
{ "success": true, "message": "Roles updated" }
```

---

#### DELETE `/api/{tenantId}/users/{userId}`
Delete a user.

**Response**: `204 No Content`

---

### 3. Roles

**Base path**: `/api/roles`  
> Routes to shared database. Does **not** need `{tenantId}`.

#### GET `/api/roles`
List all available roles.

**Response**: `Array<Role>`
```json
[
  { "roleid": "uuid", "name": "ROLE_ADMIN" }
]
```

---

#### POST `/api/roles`
Create a new role.

**Request Body**:
```json
{ "name": "ROLE_MANAGER" }
```

**Response**: Created `Role` object.

---

#### DELETE `/api/roles/{roleId}`
Delete a role.

**Response**: `204 No Content`

---

### 4. Branches

**Base path**: `/api/{tenantId}`

#### GET `/api/{tenantId}/branches`
Get all branches for the tenant.

**Response**: JSON string (array of branch objects)
```json
[
  {
    "id": "uuid",
    "branchName": "Main Branch",
    "branchCode": "BR001",
    "branchState": "Kerala",
    "branchGst": "32XXXXX",
    "branchInvoicePrefix": "INV",
    "isControlBranch": "Y",
    "branchType": "RETAIL"
  }
]
```

---

#### POST `/api/{tenantId}/createbranch`
Create a new branch.

**Request Body**:
```json
{
  "branchName": "string",
  "branchCode": "string",
  "branchState": "string",
  "branchBuildingAddress": "string",
  "branchAddress1": "string",
  "branchAddress2": "string",
  "branchStreetAddress": "string",
  "branchCountry": "string",
  "branchGst": "string",
  "branchInvoicePrefix": "string",
  "isControlBranch": "Y|N",
  "branchType": "string"
}
```

**Response**:
```json
{ "success": true, "message": "Branch created" }
```

---

#### PUT `/api/{tenantId}/branches/{branchCode}`
Update a branch.

**Request Body**: `BranchUpdateRequest` (fields to update)

**Response**:
```json
{ "success": true, "message": "Branch updated" }
```

---

### 5. Customers

**Base path**: `/api/{tenantId}/customers`

#### GET `/api/{tenantId}/customers`
Get all customers.

**Response**: `Array<Customer>`
```json
[
  {
    "id": "uuid",
    "name": "string",
    "address": "string",
    "gst": "string",
    "mobile": "string",
    "state": "string",
    "country": "string"
  }
]
```

---

#### POST `/api/{tenantId}/customers`
Create a new customer.

**Request Body**: `Customer` object (see above, without `id`)

**Response**: Created `Customer` object with `id`.

---

### 6. Suppliers

**Base path**: `/api/{tenantId}/suppliers`

#### GET `/api/{tenantId}/suppliers`
Get all suppliers.

**Response**: `Array<Supplier>`
```json
[
  {
    "id": "uuid",
    "supplierName": "string",
    "address": "string",
    "gst": "string",
    "mobile": "string",
    "state": "string"
  }
]
```

---

#### POST `/api/{tenantId}/suppliers`
Create a supplier.

**Request Body**: `Supplier` object (without `id`)

**Response**: Created `Supplier` object.

---

#### GET `/api/{tenantId}/suppliers/{id}`
Get a single supplier by ID.

**Response**: `Supplier` object.

---

#### DELETE `/api/{tenantId}/suppliers/{id}`
Delete a supplier.

**Response**: `204 No Content`

---

### 7. Items

**Base path**: `/api/{tenancyId}`

#### GET `/api/{tenancyId}/items-search`
Search items (master, no stock levels).

**Query Parameters**:
| Param | Required | Default | Description |
|-------|----------|---------|-------------|
| `query` | Yes | — | Search text |
| `page` | No | `0` | Page number |
| `size` | No | `10` | Page size |
| `sortField` | No | `itemName` | Sort field |
| `sortOrder` | No | `asc` | Sort direction |

**Response**: `Page<Item>`
```json
{
  "content": [
    {
      "id": "uuid",
      "itemName": "string",
      "unitName": "string",
      "standardPrice": 100.0,
      "barcode": "string",
      "itemCode": "string",
      "taxRate": 18.0,
      "cessRate": 0.0,
      "hsnCode": "string"
    }
  ],
  "totalElements": 50,
  "totalPages": 5,
  "number": 0,
  "size": 10
}
```

---

#### GET `/api/{tenancyId}/items-search-with-stock`
Search items and include stock quantity for a specific branch.

**Query Parameters**:
| Param | Required | Default | Description |
|-------|----------|---------|-------------|
| `query` | Yes | — | Search text |
| `branchCode` | Yes | — | Branch to check stock |
| `page` | No | `0` | Page number |
| `size` | No | `10` | Page size |
| `sortField` | No | — | Sort field |
| `sortOrder` | No | `asc` | Sort direction |

**Response**: `Page<ItemWithStock>`
```json
{
  "content": [
    {
      "id": "uuid",
      "itemName": "string",
      "unitName": "string",
      "standardPrice": 100.0,
      "barcode": "string",
      "taxRate": 18.0,
      "stockQty": 25.0
    }
  ]
}
```

---

### 8. Sales

**Base path**: `/api/{tenantId}/sales`

#### POST `/api/{tenantId}/sales`
Create a sales entry.

**Request Body**:
```json
{
  "customer": {
    "id": "uuid"
  },
  "voucherNumber": "string",
  "salesManName": "string",
  "customerMobile": "string",
  "voucherPrefix": "string",
  "voucherDate": "2026-06-03T10:30:00",
  "salesDetails": [
    {
      "itemId": "uuid",
      "itemName": "string",
      "qty": 2.0,
      "rate": 100.0,
      "discountPct": 0.0,
      "taxRate": 18.0,
      "amount": 200.0
    }
  ]
}
```

**Response**: Created `SalesTransHdr` object.

---

#### POST `/api/{tenantId}/sales/summary-transaction`
Save a complete sales transaction (preferred for POS).

**Request Body**: `SalesTransaction` object

**Response**: Saved `SalesTransaction` object.

---

#### GET `/api/{tenantId}/sales/summary`
Get paginated sales invoice summaries.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `page` | No | Page number (default 0) |
| `size` | No | Page size (default 10) |
| `voucherNumber` | No | Filter by voucher number |
| `branchCode` | No | Filter by branch |

**Response**: `Page<SalesSummary>`
```json
{
  "content": [
    {
      "voucherNumber": "INV-001",
      "voucherDate": "2026-06-03T10:30:00",
      "customerName": "string",
      "totalAmount": 500.0,
      "branchCode": "BR001"
    }
  ]
}
```

---

#### GET `/api/{tenantId}/sales/invoices/{voucherNumber}`
Get full invoice detail.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `voucherDate` | Yes | Date of the invoice (`yyyy-MM-dd`) |

**Response**: `InvoiceDTO`
```json
{
  "voucherNumber": "INV-001",
  "voucherDate": "2026-06-03T10:30:00",
  "customer": { "id": "uuid", "name": "string", "mobile": "string" },
  "items": [
    {
      "itemName": "string",
      "qty": 2.0,
      "rate": 100.0,
      "taxRate": 18.0,
      "amount": 200.0
    }
  ],
  "totalAmount": 236.0,
  "taxAmount": 36.0
}
```

---

#### GET `/api/{tenantId}/sales/salesdata`
Get aggregated sales data for a date range.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `branch` | Yes | Branch code |
| `fromDate` | No | Start date (`yyyy-MM-dd`) |
| `toDate` | No | End date (`yyyy-MM-dd`) |

**Response**: `ObjectNode` (flexible JSON with totals and breakdowns)

---

#### GET `/api/{tenantId}/sales/salesdatahsnwise`
Get HSN-wise sales data for a date range.

**Query Parameters**: Same as `/salesdata`

**Response**: `ObjectNode` (HSN-wise breakdown)

---

#### POST `/api/{tenantId}/sales/reprintvoucher`
Regenerate a printable voucher string.

**Request Body**:
```json
{
  "voucherNumber": "INV-001",
  "voucherDate": "2026-06-03",
  "branchCode": "BR001"
}
```

**Response**: `String` (printable voucher content)

---

### 9. Purchase

**Base path**: `/api/{tenantId}`

#### GET `/api/{tenantId}/purchase-list`
Get purchase list for a date range.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `branch` | Yes | Branch code |
| `fromDate` | No | `yyyy-MM-dd` |
| `toDate` | No | `yyyy-MM-dd` |

**Response**: `Array<Map>` (purchase headers with summary)

---

#### GET `/api/{tenantId}/purchase/{purchaseId}`
Get a single purchase entry.

**Response**: `Map<String, Object>` with header and line items.

---

#### PUT `/api/{tenantId}/purchase/{purchaseId}`
Update a purchase entry.

**Headers**: `Authorization: Bearer <token>`

**Request Body**: `PurchaseEntryDTO`
```json
{
  "branchCode": "string",
  "supplierName": "string",
  "supplierId": "uuid",
  "supplierVoucherNumber": "string",
  "supplierVoucherDate": "2026-06-03T00:00:00",
  "voucherDate": "2026-06-03T00:00:00",
  "details": [
    {
      "itemId": "uuid",
      "itemName": "string",
      "qty": 10.0,
      "rate": 50.0,
      "taxRate": 18.0
    }
  ]
}
```

**Response**: Updated purchase entry.

---

#### GET `/api/{tenantId}/purchasedata`
Get aggregated purchase data for a date range.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `branch` | Yes | Branch code |
| `fromDate` | No | `yyyy-MM-dd` |
| `toDate` | No | `yyyy-MM-dd` |

**Response**: `ObjectNode`

---

### 10. GRN

**Base path**: `/api/{tenantId}/grn`

#### POST `/api/{tenantId}/grn/save`
Save a Goods Receipt Note.

**Headers**: `Authorization: Bearer <token>`

**Request Body**: `GrnEntryDTO`
```json
{
  "branchCode": "string",
  "supplierId": "uuid",
  "supplierName": "string",
  "voucherDate": "2026-06-03T00:00:00",
  "details": [
    {
      "itemId": "uuid",
      "itemName": "string",
      "qty": 10.0,
      "rate": 50.0
    }
  ]
}
```

**Response**:
```json
{
  "id": "uuid",
  "voucherNumber": "GRN-001"
}
```

---

#### GET `/api/{tenantId}/grn/list`
Get GRN list for a branch and date range.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `branch` | Yes | Branch code |
| `fromDate` | No | `yyyy-MM-dd` |
| `toDate` | No | `yyyy-MM-dd` |

**Response**: `Array<Map>` (GRN headers)

---

#### GET `/api/{tenantId}/grn/purchase-list`
Get purchase orders available for GRN.

**Query Parameters**: Same as `/grn/list`

**Response**: `Array<Map>`

---

#### GET `/api/{tenantId}/grn/purchase/{purchaseId}`
Get a specific purchase entry for GRN reference.

**Response**: `Map<String, Object>`

---

### 11. Inventory

**Base path**: `/api/{tenantId}/inventory`

#### GET `/api/{tenantId}/inventory/stock-report`
Get stock report for a specific item across all branches.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `itemName` | Yes | Item name to search |

**Response**: `Array<StockReport>`
```json
[
  {
    "itemId": "uuid",
    "itemName": "string",
    "branchCode": "string",
    "branchName": "string",
    "stockQty": 25.0,
    "unitName": "string"
  }
]
```

---

#### GET `/api/{tenantId}/inventory/branch-stock`
Get all stock for a specific branch.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `branchCode` | Yes | Branch code |

**Response**: `Array<StockReport>`

---

#### POST `/api/{tenantId}/inventory/inventory-sync/{branchCode}`
Sync inventory for a branch (typically used by POS terminal at day-end).

**Request Body**: `InventorySyncPayload`

**Response**: `InventorySyncResponse`
```json
{
  "success": true,
  "syncedItems": 50,
  "conflicts": []
}
```

---

#### POST `/api/{tenantId}/inventory/reconcile-item`
Reconcile physical stock against system stock.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `date` | No | Reconciliation date |

**Request Body**: `ReconcileItemRequest`
```json
{
  "branchCode": "string",
  "items": [
    { "itemId": "uuid", "physicalQty": 20.0 }
  ]
}
```

**Response**: `String` (result message)

---

#### DELETE `/api/{tenantId}/inventory/delete-item-from-branch`
Remove a specific item from branch stock.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `branchCode` | Yes | Branch code |
| `itemId` | Yes | Item UUID |

**Response**: `204 No Content`

---

#### DELETE `/api/{tenantId}/inventory/clear-branch-stock`
Clear all stock for a branch.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `branchCode` | Yes | Branch code |

**Response**: `204 No Content`

> **Warning**: This is a destructive operation. Use with caution.

---

### 12. Stock Transfer

**Base path**: `/api/{tenantId}/stock-transfer`

#### POST `/api/{tenantId}/stock-transfer`
Save a stock transfer from one branch to another.

**Request Body**:
```json
{
  "source_hdr_table": "string",
  "id": "uuid",
  "header": {
    "fromBranchCode": "string",
    "toBranchCode": "string",
    "transferDate": "2026-06-03T00:00:00",
    "remarks": "string"
  },
  "dtl": [
    {
      "itemId": "uuid",
      "itemName": "string",
      "qty": 5.0,
      "unitName": "string"
    }
  ]
}
```

**Response**: `String` (confirmation message)

---

#### GET `/api/{tenantId}/stock-transfer/{toBranchCode}`
Get pending stock transfers for a branch.

**Response**: `ObjectNode` (JSON with transfer headers and details)

---

### 13. Menus

**Base path**: `/api/{tenantId}/menus`  
> Used for restaurant/food-service menu management.

#### GET `/api/{tenantId}/menus/all`
Get all menu items.

**Response**: `Array<MenuItem>`
```json
[
  {
    "id": "uuid",
    "menuName": "string",
    "menuType": "string",
    "price": 150.0,
    "category": "string"
  }
]
```

---

#### GET `/api/{tenantId}/menus/by-type/{menuType}`
Get menu items filtered by type.

**Response**: `Array<MenuItem>`

---

#### POST `/api/{tenantId}/menus/add`
Add a menu item.

**Request Body**: `MenuItem` object (without `id`)

**Response**: Created `MenuItem` with `id`.

---

#### PUT `/api/{tenantId}/menus/update/{id}`
Update a menu item.

**Request Body**: `MenuItem` object (full update)

**Response**: Updated `MenuItem`.

---

#### DELETE `/api/{tenantId}/menus/delete/{id}`
Delete a menu item.

**Response**: `204 No Content`

---

### 14. KOT

**Base path**: `/api/{tenancyId}/kot`  
> Kitchen Order Ticket — for restaurant use.

#### POST `/api/{tenancyId}/kot`
Create a Kitchen Order Ticket.

**Request Body**: `KotCreateRequest`
```json
{
  "tableNumber": "string",
  "branchCode": "string",
  "items": [
    {
      "menuItemId": "uuid",
      "itemName": "string",
      "qty": 2,
      "notes": "string"
    }
  ]
}
```

**Response**: `KotResponse`
```json
{
  "kotId": "uuid",
  "kotNumber": "KOT-001",
  "status": "PENDING"
}
```

---

### 15. Production

**Base path**: `/api/{tenantId}`

#### GET `/api/{tenantId}/production-def`
Get all production definitions.

**Response**: `Array<ProductionDef>`
```json
[
  {
    "id": "uuid",
    "itemName": "string",
    "outputQty": 10.0,
    "unitName": "string"
  }
]
```

---

#### GET `/api/{tenantId}/production-def/{itemName}`
Get production definition for a specific item.

**Response**: `ProductionDef` object with raw material list.

---

#### GET `/api/{tenantId}/production-def/{itemName}/raw-materials`
Get raw material list for a production item.

**Response**: `Array<RawMaterial>`
```json
[
  {
    "id": "uuid",
    "rawMaterialId": "uuid",
    "rawMaterialName": "string",
    "qtyRequired": 2.5,
    "unitName": "string"
  }
]
```

---

#### POST `/api/{tenantId}/production-def`
Save a production definition.

**Request Body**: `ProductionDefRequest`
```json
{
  "itemName": "string",
  "outputQty": 10.0,
  "unitName": "string",
  "rawMaterials": [
    {
      "rawMaterialId": "uuid",
      "rawMaterialName": "string",
      "qtyRequired": 2.5
    }
  ]
}
```

**Response**: `Map` with created production definition details.

---

### 16. Reports

**Base path**: `/api/{tenantId}/reports`

#### GET `/api/{tenantId}/reports/itemsales`
Get item-wise sales report.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `startDate` | Yes | ISO_DATE_TIME format |
| `endDate` | Yes | ISO_DATE_TIME format |

**Response**: `Array<ItemSalesReport>`
```json
[
  {
    "itemId": "uuid",
    "itemName": "string",
    "totalQty": 50.0,
    "totalAmount": 5000.0
  }
]
```

---

#### GET `/api/{tenantId}/reports/stock-turnover`
Get stock turnover report.

**Response**: `Array<StockTurnoverReport>`
```json
[
  {
    "itemName": "string",
    "openingStock": 100.0,
    "sold": 60.0,
    "closing": 40.0,
    "turnoverRate": 0.6
  }
]
```

---

#### GET `/api/{tenantId}/reports/purchase/hsn`
Get HSN-wise purchase report.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `fromDate` | Yes | `yyyy-MM-dd` |
| `toDate` | Yes | `yyyy-MM-dd` |

**Response**: `Array<HSNPurchaseReport>`
```json
[
  {
    "hsnCode": "string",
    "taxRate": 18.0,
    "taxableAmount": 10000.0,
    "taxAmount": 1800.0,
    "totalAmount": 11800.0
  }
]
```

---

#### GET `/api/{tenantId}/reports/sales-report/pivot`
Get sales pivot report (date vs item matrix).

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `start` | Yes | `yyyy-MM-dd` |
| `end` | Yes | `yyyy-MM-dd` |

**Response**: `Object` (pivot table as nested JSON)

---

#### GET `/api/{tenantId}/reports/category-sales-report/pivot`
Get category-wise sales pivot report.

**Query Parameters**: Same as `/sales-report/pivot`

**Response**: `Object` (pivot table as nested JSON)

---

### 17. WeighBridge

**Base path**: `/api/{tenantId}`

#### GET `/api/{tenantId}/weighbridge`
Get weighbridge transactions for a branch and date range.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `branch` | Yes | Branch code |
| `fromDate` | No | `yyyy-MM-dd'T'HH:mm` |
| `toDate` | No | `yyyy-MM-dd'T'HH:mm` |

**Response**: `ObjectNode`

---

#### GET `/api/{tenantId}/weighbridge/engage`
Get weighbridge engagement records.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `branch` | Yes | Branch code |
| `fromDate` | No | ISO_DATE_TIME |
| `toDate` | No | ISO_DATE_TIME |

**Response**: `Array<WeighBridgeEngage>`

---

#### GET `/api/{tenantId}/wb-rates`
Get all weighbridge rates.

**Response**: `Array<WbRate>`
```json
[
  {
    "id": "uuid",
    "materialName": "string",
    "ratePerKg": 12.5,
    "effectiveDate": "2026-01-01"
  }
]
```

---

#### GET `/api/{tenantId}/weighbridge/vehicle/{vehicleNumber}`
Get weighing history for a vehicle.

**Response**: `Array<Map>` (weighing sessions)

---

### 18. File Upload

**Base path**: `/api/{tenancyId}`

#### POST `/api/{tenancyId}/upload`
Upload and bulk-import a file.

**Content-Type**: `multipart/form-data`

**Parameters**:
| Param | Location | Required | Description |
|-------|----------|----------|-------------|
| `file` | form-data | Yes | Excel/CSV file |
| `branch` | query | Yes | Target branch code |
| `fileType` | query | Yes | `ITEM_MASTER` \| `OPENING_STOCK` \| `SUPPLIER_MST` |

**Response**:
```json
{
  "success": true,
  "recordsProcessed": 120,
  "errors": []
}
```

---

### 19. AI Predictions

**Base path**: `/api/{tenantId}`

#### GET `/api/{tenantId}/predict-summary`
Get AI-generated daily usage prediction.

**Query Parameters**:
| Param | Required | Description |
|-------|----------|-------------|
| `from` | Yes | Start date |
| `to` | Yes | End date |

**Response**: `DailyUsageSummary`
```json
{
  "predictions": [
    {
      "itemName": "string",
      "predictedQty": 30.0,
      "confidence": 0.87
    }
  ]
}
```

---

#### POST `/api/{tenantId}/train`
Trigger AI model re-training manually.

**Response**: `String` (status message)

---

### 20. Admin

**Base path**: `/api/{tenantId}`

#### POST `/api/{tenantId}/fetchpending`
Fetch pending (unsynced) vouchers for a branch.

**Request Body**: `String` (branch code)

**Response**: `Object` (pending voucher data)

---

#### GET `/api/{tenantId}/pending-messages/{branchCode}`
Get queued/pending messages for a branch.

**Response**: `Array<String>`

---

## Error Handling

### HTTP Status Codes

| Code | Meaning |
|------|---------|
| `200 OK` | Successful GET/PUT |
| `201 Created` | Successful POST that creates a resource |
| `204 No Content` | Successful DELETE |
| `400 Bad Request` | Invalid request parameters or body |
| `401 Unauthorized` | Missing or invalid JWT token |
| `403 Forbidden` | Valid token but insufficient role |
| `404 Not Found` | Resource does not exist |
| `500 Internal Server Error` | Unexpected server error |

### Error Response Body

```json
{
  "success": false,
  "message": "Description of what went wrong",
  "data": null
}
```

---

## Mobile Integration Guide

### Recommended Flow

```
1. POST /api/login
   → store token + tenancyId

2. GET /api/{tenantId}/branches
   → show branch picker; store selected branchCode

3. GET /api/{tenancyId}/items-search-with-stock?query=...&branchCode=...
   → item search for POS / inventory screens

4. POST /api/{tenantId}/sales/summary-transaction
   → submit a sale

5. GET /api/{tenantId}/sales/summary?branchCode=...
   → list today's invoices

6. GET /api/{tenantId}/inventory/branch-stock?branchCode=...
   → show stock dashboard
```

### Token Management

- Tokens are stateless JWTs — no refresh endpoint is documented. Re-login when a `401` is received.
- Store the token securely (platform keychain / secure storage, not plain SharedPreferences or AsyncStorage).

### Tenant & Branch Context

Every API call after login needs two pieces of context:

| Context | Where it comes from | Where it goes |
|---------|---------------------|---------------|
| `tenantId` | `LoginResponse.tenancyId` | URL path: `/api/{tenantId}/...` |
| `branchCode` | User selection from `/branches` | Query param `branch` or `branchCode` |

### Offline / Sync Considerations

- Use `POST /inventory/inventory-sync/{branchCode}` to push local inventory state to the server.
- Use `GET /pending-messages/{branchCode}` to poll for server-side pending actions.
- `GET /stock-transfer/{toBranchCode}` fetches transfers awaiting receipt at a branch.

### Date Handling

- All dates from the server are in Java `LocalDateTime` format: `2026-06-03T10:30:00`.
- Send date parameters as `yyyy-MM-dd` unless the specific endpoint requires full date-time.
- Convert to the device's local timezone for display; send UTC or local time consistently per your business requirement.

### Pagination

Always page list responses. Start with `page=0&size=20` for mobile to reduce payload size. Check `totalPages` in the response before attempting to load more pages.
