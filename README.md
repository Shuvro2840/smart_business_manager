# Smart Business Manager 📦
### "An All-in-One Solution for Sales, Purchase, Due & Stock Tracking"

**Capstone Project — Green University of Bangladesh**
Suvra Mazumdar · Sonali Akter Sweety · Md. Sifatul Islam

---

## 🏗️ Architecture
```
lib/
├── main.dart                          # Entry point, Splash + Login screens
├── domain/
│   └── models/models.dart             # Entities: Product, Invoice, CartItem, DueEntry, Expense
├── data/
│   ├── database/database_helper.dart  # SQLite schema (7 tables, PRAGMA foreign_keys ON)
│   └── dao/daos.dart                  # ProductDAO, InvoiceDAO, ExpenseDAO
├── repository/
│   └── business_repository.dart       # Orchestrates DAOs + FIFO logic
└── presentation/
    ├── app_theme.dart                  # Colors, typography, formatTaka()
    └── screens/
        ├── dashboard_screen.dart       # Main dashboard (Bengali UI)
        ├── product_list_screen.dart    # Product CRUD + image picker
        ├── sales_screen.dart           # Cart → FIFO deduction → invoice
        ├── purchase_screen.dart        # Purchase → batch stock-in
        └── other_screens.dart          # Due ledger, Sales/Purchase ledgers,
                                        # Expense, Stock report
```

---

## 📦 Database Schema (SQLite)
| Table | Purpose |
|---|---|
| `products` | Master product catalog |
| `inventory_batches` | FIFO stock batches (per purchase) |
| `inventory_journal` | Audit trail of all stock movements |
| `invoices` | Sales (receivable) & Purchase (payable) invoices |
| `invoice_items` | Line items per invoice |
| `expenses` | Business expense log |

---

## 🚀 Setup Instructions

### Prerequisites
- Flutter SDK 3.x: https://flutter.dev/docs/get-started/install
- Android Studio or VS Code with Flutter plugin
- Android device or emulator (API 21+)

### Step 1 — Clone / Extract
```bash
cd smart_business_manager
```

### Step 2 — Install dependencies
```bash
flutter pub get
```

### Step 3 — Create assets folder
```bash
mkdir -p assets/images
```

### Step 4 — Run on Android
```bash
flutter run
```
Or open in Android Studio → Run

### Step 5 — Build APK
```bash
flutter build apk --release
# APK at: build/app/outputs/flutter-apk/app-release.apk
```

---

## ✨ Features Implemented

| Feature | Status |
|---|---|
| Bengali UI | ✅ |
| Offline-First (SQLite) | ✅ |
| Clean Architecture (Domain/Data/Repository/Presentation) | ✅ |
| Product CRUD + Image | ✅ |
| Purchase with Batch Tracking | ✅ |
| Sales with FIFO Inventory Deduction | ✅ |
| Partial Payment / Due Management | ✅ |
| Customer Due Ledger (বাকির খাতা) | ✅ |
| Supplier Due Ledger | ✅ |
| Sales Ledger (বেচার খাতা) | ✅ |
| Purchase Ledger (কেনার খাতা) | ✅ |
| Expense Tracking (খরচের খাতা) | ✅ |
| Stock Report | ✅ |
| Dashboard with Today's Stats | ✅ |
| Day/Week/Month/Year filter | ✅ |
| Login Screen | ✅ |
| Splash Screen | ✅ |

---

## 📱 Key Screens (matches your screenshot)
- **Dashboard** — আজকের বিক্রি card, কেনা/বেচা buttons, 12-icon grid
- **Sales** — Search products → add to cart → discount/delivery toggles → confirm with partial payment
- **Purchase** — Add products to basket → supplier name → confirm with optional due
- **বাকি (Due)** — Tab view: পাবো (receivable) vs দেবো (payable)
- **কেনার খাতা** — Purchase ledger with day/week/month/year filter
- **বেচার খাতা** — Sales ledger with filter
- **স্টকের হিসাব** — Stock count + total value

---

## 🔧 Tech Stack
| Layer | Technology |
|---|---|
| Framework | Flutter 3.x |
| Language | Dart |
| Database | SQLite (via sqflite) |
| Architecture | Clean Architecture (4-layer) |
| Inventory Costing | FIFO (First-In, First-Out) |
| Localization | Bengali (bn-BD) |
| Image | image_picker |

---

## 🔮 Future Scope (from report)
- Cloud backup (Google Drive / Firebase)
- Multi-device P2P sync (Wi-Fi Direct)
- AI stockout prediction (TensorFlow Lite)
- SMS/WhatsApp digital receipts
- iOS support
- Advanced analytics charts
