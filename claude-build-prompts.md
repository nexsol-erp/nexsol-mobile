# 10-claude-build-prompts.md

# Mobile ERP Application - Claude Development Prompt Package

## How To Use

Do NOT ask Claude to build the entire application in one prompt.

Execute the phases below one by one.

At the end of each phase:

1. Review generated code.
2. Build and run application.
3. Fix issues.
4. Commit to Git.
5. Then start next phase.

---

# Global Prompt

Use this prompt before every phase.

```text
You are a senior mobile architect and developer.

Build a production-ready ERP mobile application.

Technology Stack:

- React Native
- TypeScript
- React Navigation
- React Query
- Zustand
- Axios
- SQLite
- React Native Vision Camera
- Bluetooth ESC/POS Printing
- Secure Storage

Architecture Requirements:

- Feature-based folder structure
- Clean Architecture
- Service Layer
- Repository Layer
- DTO Models
- API Client Layer
- Reusable Components
- Permission-Based Access Control
- Dark Mode Support
- Production Ready Code

Important:

- Do not generate mock code unless necessary.
- Create complete TypeScript types.
- Use best practices.
- Add proper error handling.
- Add loading states.
- Add comments only where useful.
- Keep code maintainable.

Always explain:
1. Folder structure.
2. Files created.
3. Commands to install.
4. Commands to run.
5. Testing steps.
```

---

# Phase 1

## Project Foundation

Prompt:

```text
Create the initial React Native project architecture.

Requirements:

1. TypeScript.
2. React Navigation.
3. React Query.
4. Zustand.
5. Axios.
6. Secure Storage.
7. Environment configuration.
8. Theme support.
9. API client setup.
10. Error handling framework.

Create:

- Folder structure
- Navigation structure
- Theme system
- API layer
- Global state management
- Secure token storage service

Do not create POS screens yet.

Generate complete source code.
```

Expected Output:

```text
App starts
Navigation works
Theme works
Secure storage works
```

Commit:

```text
git commit -m "Phase 1 foundation"
```

---

# Phase 2

## Login Module

Prompt:

```text
Build Login Module.

Requirements:

1. Login screen.
2. Username/password.
3. JWT authentication.
4. Secure token storage.
5. Role caching.
6. Permission caching.
7. Branch caching.
8. Auto login.
9. Logout.

Create:

- Login Screen
- Authentication Service
- Auth Store
- Secure Storage Layer

After successful login:

Store:

- Token
- User Profile
- Roles
- Permissions
- Branches

Dashboard should open after login.
```

Expected Output:

```text
Login works
Logout works
Auto login works
Permissions cached
```

Commit:

```text
git commit -m "Phase 2 authentication"
```

---

# Phase 3

## Dashboard Module

Prompt:

```text
Build Dashboard.

Requirements:

Dashboard menus should be shown based on permissions.

Examples:

POS Billing
Sales Reports
Stock Reports
Printer Settings
Settings

Menu visibility must come from cached permissions.

Create:

- Dashboard Screen
- Permission Guard
- Dynamic Menu System

Hide unauthorized menus.
```

Expected Output:

```text
Permission-based dashboard
Dynamic menus
```

Commit:

```text
git commit -m "Phase 3 dashboard"
```

---

# Phase 4

## POS Billing Screen

Prompt:

```text
Build POS Billing Module.

Requirements:

1. Item Search.
2. Item Selection.
3. Cart.
4. Quantity Change.
5. Remove Item.
6. Discount Support.
7. Tax Calculation.
8. Grand Total Calculation.

Create:

- POS Screen
- Cart Components
- Item Search Component
- Cart Store

No barcode scanner yet.
No printing yet.

Use backend APIs for:

- Search Item
- Get Item Details
```

Expected Output:

```text
POS billing works
Cart management works
```

Commit:

```text
git commit -m "Phase 4 POS billing"
```

---

# Phase 5

## Barcode Scanning

Prompt:

```text
Add barcode scanning.

Requirements:

Use mobile camera.

Supported formats:

- EAN13
- EAN8
- Code128
- QR

Behaviour:

Scan barcode.
Call barcode API.
Add item to cart.

If item already exists:

Increase quantity.

Create:

- Barcode Scanner Screen
- Camera Permissions
- Barcode Service

Integrate with POS billing screen.
```

Expected Output:

```text
Camera scanner works
Barcode adds item
```

Commit:

```text
git commit -m "Phase 5 barcode scanning"
```

---

# Phase 6

## Save Bill

Prompt:

```text
Implement Save Bill.

Requirements:

Call ERP save bill API.

Send:

- Header
- Detail lines
- Payment mode
- Totals

Handle:

- Success
- Failure
- Retry

Show generated voucher number returned by backend.

Create:

- Save Bill Service
- DTO Models
- API Integration

After save:

Open bill preview screen.
```

Expected Output:

```text
Bill saved successfully
Voucher number shown
```

Commit:

```text
git commit -m "Phase 6 bill save"
```

---

# Phase 7

## Bluetooth Printing

Prompt:

```text
Implement Bluetooth Printing.

Requirements:

1. Discover Bluetooth printers.
2. Select default printer.
3. Save printer settings locally.
4. ESC/POS printing.
5. Support 58mm and 80mm printers.

Create:

- Printer Settings Screen
- Printer Service
- Print Preview

After bill save:

Print automatically if enabled.

Handle:

- Printer unavailable
- Bluetooth disabled
- Print failure
```

Expected Output:

```text
Bluetooth printer works
Bill prints successfully
```

Commit:

```text
git commit -m "Phase 7 bluetooth printing"
```

---

# Phase 8

## Reports Module

Prompt:

```text
Build Reports Module.

Requirements:

Reports visible only if permission exists.

Create:

1. Sales Report
2. Stock Report
3. Cash Collection Report

Features:

- Date filter
- Branch filter
- Pagination
- Search

Use backend report APIs.
```

Expected Output:

```text
Reports working
Permissions respected
```

Commit:

```text
git commit -m "Phase 8 reports"
```

---

# Phase 9

## Settings Module

Prompt:

```text
Build Settings Module.

Create:

1. Theme settings
2. Printer settings
3. Branch selection
4. App information
5. Logout

Store settings locally.
```

Commit:

```text
git commit -m "Phase 9 settings"
```

---

# Phase 10

## Production Hardening

Prompt:

```text
Perform production hardening.

Requirements:

1. Error boundaries.
2. API retry strategy.
3. Network detection.
4. Crash protection.
5. Logging.
6. Performance optimization.
7. Security review.
8. Accessibility review.

Generate:

- Testing Checklist
- Deployment Guide
- Build Guide
- Release Checklist
```

Expected Output:

```text
Production-ready application
```

Commit:

```text
git commit -m "Phase 10 production hardening"
```

---

# Final Prompt

After completing all phases:

```text
Review the entire application.

Identify:

- Security issues
- Performance issues
- Architecture issues
- UX issues
- Missing edge cases

Refactor where required.

Generate:

1. Architecture diagram
2. API integration document
3. Deployment guide
4. Build guide
5. User manual
6. Test plan

Ensure the application is production ready.
```
