# Budget Mate — Mobile App

> **University Final Year Project (FYP)** — A modern envelope-based personal finance, cash-flow forecasting, and receipt-scanning mobile application built with **Flutter**, tailored for everyday money management in Pakistan (`PKR`).

[![Flutter](https://img.shields.io/badge/Flutter-3.x-3E52DC?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.11+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Tests](https://img.shields.io/badge/Tests-23%20Passing-059669)](#testing--quality-verification)
[![Analyze](https://img.shields.io/badge/Flutter%20Analyze-0%20Issues-059669)](#testing--quality-verification)

---

## Table of Contents

- [Project Overview](#project-overview)
- [Key Features](#key-features)
- [Brand & UI Design System](#brand--ui-design-system)
- [Architecture & Project Structure](#architecture--project-structure)
- [Tech Stack](#tech-stack)
- [Getting Started](#getting-started)
- [Testing & Quality Verification](#testing--quality-verification)
- [Backend API Integration Readiness](#backend-api-integration-readiness)
- [Project Context & Team](#project-context--team)

---

## Project Overview

Managing monthly income across household bills, groceries, personal expenses, savings, and family support is challenging when all money sits in one unorganized balance. **Budget Mate** solves this using **Zero-Based / Envelope Budgeting**, **Dual Account + Envelope Affordability Checks**, **7/14-Day Cash-Flow Forecasting**, and **OCR-Assisted Receipt Logging**.

Built as the cross-platform mobile client for our University Final Year Project (FYP), the app shares a unified visual identity and feature set with the Budget Mate web platform and is engineered for seamless REST API & OCR backend integration.

---

## Key Features

### 1. Flagship Overview Dashboard
- **Royal Indigo Hero Balance Card** with animated `RollingBalanceText`, privacy balance hide/show toggle, *Money by Purpose* segmented bar, and live **In Envelopes** vs **Unallocated** pool breakdown.
- Quick action tiles for **Record Income**, **Record Expense**, **Scan Receipt**, and **Spending Check**.
- Context-aware **Companion Guidance Banner** with four dynamic expressions (`welcome`, `guidance`, `confirmed`, `shortfall`).
- Clean 2-line **Recent Activity** feed with soft-tinted category/type badges and tabular figures.

### 2. Envelope Budgeting & Automatic Income Splitting
- Pre-configured and **unlimited custom envelopes** (`Bills & Rent`, `Food & Groceries`, `Family Support`, `Personal`, `Savings`, plus user-created categories).
- **Income Source Allocation Rules**: Configure custom split percentages per income source (enforcing `<= 100%` rules) and auto-rebalance envelopes cleanly.
- **Unallocated Pool Management**: Safely review and distribute unassigned funds into envelopes via a confirmation workflow.
- **Move Budget**: Reassign money between envelopes or the `Unallocated` pool while strictly preserving the accounting identity (`Total Accounts == In Envelopes + Unallocated`).

### 3. Multi-Account Management & Transfers
- Track multiple **Bank Accounts** and **Wallets** alongside opening balances.
- Record **Account-to-Account Transfers** without double-counting income or expenses.

### 4. Dual Pre-Spend Affordability Check (`Spending Check`)
- Before making a purchase, evaluate whether **both** the chosen payment account *and* target envelope can safely cover the proposed expense—returning a clear verdict without moving funds.

### 5. Receipt Scanning & OCR Pipeline
- Capture real receipts using the device **Camera** or **Gallery** (`image_picker`).
- Includes an editable extraction confirmation sheet and **Rule-Based Expense Auto-Categorizer** tailored for common Pakistani merchants and utilities (e.g., Metro Cash & Carry, LESCO, medical clinics, family transfers).
- Ships with Pakistani sample receipt presets for rapid emulator testing and FYP viva demonstrations.

### 6. Dynamic 7/14-Day Cash-Flow Forecast & Monthly Review
- Tracks **Cash Flow This Month** (earned income, recorded expenses, net savings change).
- Projects short-term cash-flow trends (`7-Day` / `14-Day` outlook) and flags projected shortfalls early.
- Dedicated **Family Support Ledger** for tracking recurring household remittances.

### 7. Animated Authentication & Profile Settings
- Custom **liquid-wave animated Splash, Login, and Sign Up** experience with staggered reveals and morphing pill action buttons.
- Redesigned **Profile & Account Settings Drawer** featuring account summary metrics, **Hide Balances** privacy mode, profile editing, password update, and a **Monthly Report Summary** preview sheet.

---

## Brand & UI Design System

| Token | Value | Usage |
|---|---|---|
| Primary Brand (Royal Indigo) | `#3E52DC` | Hero surfaces, primary CTAs, launcher icon, splash screen |
| Page Canvas (Cool Slate) | `#F8FAFC` | Main app background |
| Elevated Card Surface | `#FFFFFF` | Bordered ledger cards & transaction containers |
| Brand Amber Accent | `#F2B45A` | Standard **"M"** envelope flap mark |
| Income / Confirmed | `#059669` | Positive inflows & safe spending verdicts |
| Shortfall / Alert | `#B91C1C` | Projected shortfalls & over-budget warnings |
| Family Support Accent | `#0D9488` | Family support ledger highlights |

---

## Architecture & Project Structure

The app follows a clean layered structure separating **models**, **business logic/services**, **screens**, **reusable widgets**, and **theme tokens**:

```text
lib/
├── main.dart                           # App entrypoint & theme setup
├── theme/
│   └── app_theme.dart                  # Color palette, typography & spacing system
├── models/
│   └── budget_models.dart              # Accounts, Envelopes, Transactions, Rules, Decisions
├── services/
│   ├── auth_service.dart               # Auth & profile service (API-ready)
│   ├── budget_controller.dart          # Reactive financial state & SharedPreferences persistence
│   ├── cashflow_forecast_engine.dart   # 7/14-day dynamic cash-flow forecasting engine
│   ├── expense_categorizer.dart        # Keyword-based Pakistani expense auto-categorizer
│   └── receipt_ocr_service.dart        # Receipt capture & OCR extraction contract
├── screens/
│   ├── splash_screen.dart              # Animated brand splash screen
│   ├── login_screen.dart               # Animated liquid-wave login screen
│   ├── register_screen.dart            # Animated liquid-wave sign-up screen
│   ├── home_screen.dart                # Overview tab & 5-tab navigation shell
│   └── tabs/
│       ├── accounts_tab.dart           # Multi-account balances, transfers & add account
│       ├── envelopes_tab.dart          # Envelopes, allocation rules & family support
│       ├── activity_tab.dart           # Full searchable/filterable transaction history
│       └── forecasts_tab.dart          # Monthly review & 7/14-day cash-flow forecasts
└── widgets/
    ├── account_settings_drawer.dart    # Profile drawer, preferences & monthly report preview
    ├── auth_transitions.dart           # Liquid curtain route transitions
    ├── budget_action_sheets.dart       # Safe-area modal sheets for all money actions
    ├── curved_header_curtain.dart      # Custom wave header painter
    ├── directional_entrance.dart       # Staggered motion choreography
    ├── morphing_auth_button.dart       # Morphing pill button with orbiting loader
    ├── rolling_balance_text.dart       # Animated rolling currency display
    ├── slate_logo.dart                 # BudgetMateMark variants & Companion mascot expressions
    ├── slate_text_field.dart           # Branded form inputs
    ├── social_auth_row.dart            # Social auth UI row
    └── transaction_row_tile.dart       # Reusable 2-line fintech transaction tile

test/
└── widget_test.dart                    # 23 unit, engine & widget integration tests
```

---

## Tech Stack

- **Framework:** Flutter (Material 3)
- **Language:** Dart (`sdk: ^3.11.1`)
- **Local Storage:** `shared_preferences` (`^2.5.6`)
- **Media Capture:** `image_picker` (`^1.2.4`)
- **Motion & Icons:** `animate_do` (`^5.1.0`), `cupertino_icons` (`^1.0.8`)
- **Testing & Linting:** `flutter_test`, `flutter_lints` (`^6.0.0`)

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `3.11+`)
- Android Studio / VS Code with Flutter & Dart plugins
- An Android Emulator, iOS Simulator, or physical device

### Installation & Run

```bash
# 1. Clone the repository
git clone https://github.com/NAQEEB26/BudgetMate-mobileapp.git
cd BudgetMate-mobileapp

# 2. Install dependencies
flutter pub get

# 3. Run the application
flutter run
```

> **Note:** After pulling launcher icon or Android native splash changes, run `flutter clean && flutter run` for Android to refresh the cached home-screen icon.

---

## Testing & Quality Verification

Run the automated test suite and static analyzer:

```bash
# Run all 23 unit & widget tests
flutter test

# Run static code analysis
flutter analyze
```

Verified coverage includes:
- Envelope income allocation & account crediting
- Account transfers & budget moves preserving accounting identity
- Income source allocation rules (`<= 100%` validation & removal)
- Dual Account + Envelope `Spending Check` evaluation
- Pakistani merchant keyword auto-categorization
- Shortfall detection in dynamic cash-flow forecasting
- Full UI & responsive layout verification across all 5 tabs (including compact `320×568` viewports)
- Navigation, modal bottom-sheet flows, receipt scan demo flow, and Monthly Report Summary preview

---

## Backend API Integration Readiness

All data access is encapsulated inside `lib/services/` so the mobile app can switch from local persistence to live backend endpoints without changing UI widgets:

- **Authentication & Profile** (`lib/services/auth_service.dart`): Ready for JWT login/register/profile endpoints.
- **Ledger & Budgeting State** (`lib/services/budget_controller.dart`): Ready to synchronize Accounts, Envelopes, Allocation Rules, and Transactions with the backend database.
- **Receipt OCR** (`lib/services/receipt_ocr_service.dart`): Structured around a multipart upload contract (`POST /api/v1/receipts/ocr`) returning `vendor`, `amount`, `date`, and `suggestedEnvelopeId`.

---

## Project Context & Team

- **Academic Context:** University Final Year Project (FYP)
- **Mobile Application (Flutter):** Aftab (`@aftab-62`)
- **Ecosystem:** Designed to work seamlessly alongside the Budget Mate Web & Backend API platform.
