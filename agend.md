

Act as a junor Flutter Developer and Firebase Architect.

Build a production-ready Flutter application using Firebase Authentication and Cloud Firestore. The initial development scope includes user authentication, product management, QR/Barcode scanning, and basic sales/billing.

Do not implement PDF generation, Bluetooth printing, or receipt printing in this phase. Bills are stored and viewed in the app; printable/PDF invoices are out of scope.

## 1. Technology Stack

Frontend:
- Flutter
- Dart
- Material 3
- Provider for state management
- Feature-based architecture

Backend:
- Firebase Authentication
- Cloud Firestore
- Firebase App Check
- Firebase Security Rules

Dependencies:
- firebase_core
- firebase_auth
- cloud_firestore
- firebase_app_check
- mobile_scanner
- provider
- permission_handler
- shared_preferences
- intl

Use compatible stable package versions.

## 2. Firebase Authentication

Implement:

- User Registration
- Email and Password Login
- Forgot Password
- Email Verification
- Logout
- Authentication State Management
- Persistent Login
- Protected Routes
- User Profile

After successful registration, create the user document in Firestore.

User fields:
- uid
- fullName
- email
- companyId
- role
- createdAt
- isActive

Support multiple companies.

Roles:
- Admin
- Manager
- Staff

Users must not be allowed to assign themselves Admin roles.

## 3. Product Management

Implement complete Product CRUD.

Product fields:
- productId
- companyId
- productName
- barcode
- qrCode
- category
- purchasePrice
- sellingPrice
- stockQuantity
- unit
- description
- imageUrl
- createdAt
- updatedAt

Features:
- Add Product
- Scan QR/barcode from the mobile camera while adding or editing a product and fill the matching code field
- Check scanned barcode for duplicates within the company before saving
- Add stock by scanning an existing product and entering the quantity received
- If a scanned stock-add code does not match a product, offer to create the product manually and enter its opening stock
- Edit Product
- Delete Product
- View Product Details
- Search Products
- Filter by Category
- Generate QR Code
- Generate Barcode
- Search product by scanned code

Barcode must be unique within each company.

## 4. QR and Barcode Scanner

Use the `mobile_scanner` package.

Scanner must support:
- QR Code
- EAN-13
- EAN-8
- UPC-A
- UPC-E
- Code 128
- Code 39

Scanner features:
- Open Camera
- Camera Permission Handling
- Torch On/Off
- Switch Camera
- Scanning Overlay
- Scan Detection
- Duplicate Scan Prevention
- Continuous Scanning
- Scanner Error Handling

### Scanner Workflow

1. User opens Scanner screen.
2. Camera starts automatically.
3. User scans a product QR or Barcode.
4. Scanner extracts raw barcode value.
5. Search product in Cloud Firestore.
6. If product exists, display product information.
7. If product does not exist, display Product Not Found.
8. Provide an option to add the unknown product manually.
9. When the same product is scanned repeatedly, display the existing product details without creating duplicates.

Do not automatically create products from unknown barcode values.

### Mobile Scanner for Product Setup and Stock Addition

- Provide a scan action in the add/edit product form that opens the device camera and reads QR codes and supported barcodes.
- After a scan, populate the matching code field with the raw scanned value.
- Check whether the barcode already belongs to another product in the same company; show the existing product and prevent duplicate creation.
- Provide a separate Add Stock flow that opens the mobile camera, looks up the scanned product in the user's company, displays its details and current stock, and asks for the quantity received.
- Save a stock addition as an inventory adjustment with productId, companyId, quantity change, resulting quantity, createdBy, and createdAt.
- If the scanned code is unknown, offer to open the manual Add Product form with the scanned code prefilled. Do not create a product or change stock from the scan alone.
- Prevent invalid quantities and concurrent updates from producing an incorrect stock total.

## 5. Scanner UI/UX

Create a professional scanner interface.

Design:
- Full-screen camera preview
- Dark transparent overlay
- Green scanning frame
- Scanning instruction
- Flashlight button
- Camera switching button
- Back navigation
- Scan result bottom sheet

After scanning, display:
- Product Name
- Barcode
- Selling Price
- Purchase Price
- Available Stock
- Category
- Product Image

Include:
- Product Found state
- Product Not Found state
- Loading state
- Camera Permission Denied state
- Scanner Error state

## 6. Sales and Billing

Implement basic sales and billing in the initial scope.

Features:
- Create a bill by scanning a product code with the mobile camera or searching/selecting a product.
- Each successful scan adds the matching product to the current bill; scanning the same product again increases its quantity.
- Show a clear Product Not Found state for unknown codes and allow the user to add the product manually; do not add unknown products to the bill.
- Add multiple products, change quantities, and remove items before checkout.
- Show product name, unit price, quantity, line total, subtotal, discount, tax (when configured), and final total.
- Validate available stock before completing a sale; do not allow negative stock.
- Complete a sale, reduce product stock, and save a sale record in Firestore.
- View sale details and searchable bill history for the user's company.
- Generate a unique bill/sale number within the company.
- Restrict billing actions to authenticated, active company users with an allowed role.

Sale record fields:
- saleId
- companyId
- billNumber
- items (productId, productName, barcode, quantity, unitPrice, lineTotal)
- subtotal
- discount
- tax
- total
- createdBy
- createdAt

For both stock additions and sales, update product stock atomically and retain an auditable inventory adjustment or sale record. Sale checkout must prevent duplicate submissions and handle insufficient-stock or network errors without partially saving a sale.

Use a Firestore transaction or equivalent atomic operation to save the sale and update stock together.

## 7. Firestore Database Structure

Use multi-tenant architecture.

Collections:

companies/
  companyId/
    name
    createdAt

users/
  uid/
    fullName
    email
    companyId
    role
    createdAt
    isActive

products/
  productId/
    companyId
    productName
    barcode
    qrCode
    category
    purchasePrice
    sellingPrice
    stockQuantity
    unit
    imageUrl
    createdAt
    updatedAt

sales/
  saleId/
    companyId
    billNumber
    items
    subtotal
    discount
    tax
    total
    createdBy
    createdAt

inventoryAdjustments/
  adjustmentId/
    companyId
    productId
    type (stockAddition)
    quantityChange
    resultingQuantity
    createdBy
    createdAt

categories/
  categoryId/
    companyId
    name

Use Firestore queries with companyId filtering and appropriate indexes.

## 8. Firebase Security Rules

Implement secure Firestore rules.

Requirements:
- Authentication required.
- Company-based data isolation.
- Only authorized users can create or update products.
- Only Admin can delete products.
- Users cannot change their own role.
- Users cannot change their companyId.
- Validate document fields and data types.
- Prevent unauthorized access to other companies' data.
- Restrict sale creation and history access to authenticated users in the same company; validate sale fields and prevent clients from changing another company's stock or sale records.
- Never use unrestricted public read/write rules.

## 9. Architecture

Use feature-based architecture.

lib/
  core/
    constants/
    theme/
    services/
    utils/
    widgets/

  features/
    auth/
      models/
      services/
      providers/
      screens/
      widgets/

    dashboard/
      screens/
      widgets/

    products/
      models/
      repositories/
      providers/
      screens/
      widgets/

    inventory/
      models/
      repositories/
      providers/
      screens/
      widgets/

    sales/
      models/
      repositories/
      providers/
      screens/
      widgets/

    scanner/
      screens/
      widgets/
      providers/

    categories/
      models/
      repositories/
      providers/
      screens/

  main.dart

## 10. Development Standards

- Clean and maintainable Dart code.
- Null safety.
- SOLID principles.
- Repository pattern.
- Separate UI and business logic.
- Reusable widgets.
- Proper loading and error states.
- Avoid unnecessary widget rebuilds.
- Handle Firestore network errors.
- Avoid duplicate scanner events.
- Keep sale creation and stock deduction atomic.
- Keep stock additions atomic and record who made each adjustment.
- Implement proper permission handling.
- Use meaningful file names.
- Do not put Firebase queries directly inside UI widgets.

## 11. Development Phases

Phase 1: Flutter project setup and Firebase configuration.

Phase 2: Firebase Authentication.

Phase 3: Firestore database structure and security rules.

Phase 4: Product CRUD operations.

Phase 5: QR and Barcode Scanner integration.

Phase 6: Scanner-to-Firestore product lookup.

Phase 7: Mobile scanner flows for stock addition and billing, with atomic stock updates.

Phase 8: Testing, debugging, and optimization.

For each phase:
1. Explain the implementation.
2. Show the complete folder structure.
3. Provide complete copy-paste-ready files.
4. Provide dependencies and setup commands.
5. Explain Firebase configuration.
6. Provide testing instructions.
7. Fix errors before moving to the next phase.

Do not skip phases or generate incomplete placeholder code.

## FINAL SCOPE

Initially implement ONLY:

1. Firebase Authentication
2. Firestore Database
3. User Management
4. Product Management
5. QR Code Scanner
6. Barcode Scanner
7. Product Lookup using scanned codes
8. Mobile QR/barcode scanning in the add/edit product form
9. Add stock by mobile scanning an existing product and recording received quantity
10. Sales and billing by mobile scanning products, with stock deduction and bill history

Do not implement:
- PDF creation
- Invoice generation
- Bluetooth printing
- Receipt printing
- Payment gateway

Keep the architecture extensible so these features can be added in future development phases.
