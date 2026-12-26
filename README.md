# MoneyMate

Personal and small-business money tracking application built with Flutter, Riverpod, `go_router`, and Firebase.

## MVP Features Implemented (Phases 1–5)

- **Authentication & Security**: Email/Password sign-in, registration (creating `users/{userId}`), password reset, logout confirmation, and strict user-scoped [firestore.rules](firestore.rules).
- **Dashboard**: Live summary cards (`Total Receivable`, `Total Payable`, `Customer Due`, `Today's Expenses`, `Month Expenses`, `Other Income`), quick actions, and recent transactions.
- **Contacts (`People`)**: Unified contact records supporting both `customer` and `friend` roles without duplicates.
- **Money Given (Lending) & Money Borrowed**: Principal tracking, partial repayments with validation (`<= remaining`), status badges (`Unpaid`, `Partially Paid`, `Settled`), and atomic Firestore transactions.
- **Customers & Orders**: Customer CRUD, itemized or simple orders, previous due display before saving, immediate or later payment collection with **FIFO (oldest order first)** and manual order allocation, and customer statements.
- **Daily Expenses & Other Income**: Default and custom expense categories, daily/monthly expense history, and separate Other Income tracking (preventing double-counting of repayments or customer payments).
- **Unified Transaction History & Reports**: Type-filtered transaction feed, date-ranged reports (`Today`, `This Week`, `This Month`, `Previous Month`, `Custom`), expense category breakdown, customer outstanding report, and CSV export to clipboard.

## Prerequisites

- Flutter SDK (Dart `^3.9.2`)
- Android Studio / Android SDK (Android-first target)
- A Firebase project with **Authentication (Email/Password)** and **Cloud Firestore** enabled
- FlutterFire CLI (`dart pub global activate flutterfire_cli`)

## Setup Instructions

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```

2. **Configure Firebase:**
   Run the FlutterFire CLI from the project root and select your Firebase project and Android platform:
   ```bash
   flutterfire configure
   ```
   Then update `lib/core/services/firebase_service.dart` to pass `options: DefaultFirebaseOptions.currentPlatform` to `Firebase.initializeApp(...)`.

   In the Firebase Console:
   - Enable **Email/Password** sign-in under **Authentication -> Sign-in method**.
   - Create a **Cloud Firestore** database.
   - Deploy `firestore.rules` to your Firebase project (`firebase deploy --only firestore:rules`).

3. **Run static analysis and tests:**
   ```bash
   flutter analyze
   flutter test
   ```

4. **Run the app:**
   ```bash
   flutter run
   ```
