/// Application-wide constants and Firestore collection paths.
class AppConstants {
  AppConstants._();

  static const String appName = 'MoneyMate';
  static const String currencySymbol = '₹';
  static const String currencyLocale = 'en_IN';

  // Firestore collections
  static const String usersCollection = 'users';
  static const String contactsCollection = 'contacts';
  static const String lendingCollection = 'lending';
  static const String borrowingCollection = 'borrowing';
  static const String repaymentsSubcollection = 'repayments';
  static const String ordersCollection = 'orders';
  static const String orderItemsSubcollection = 'items';
  static const String customerPaymentsCollection = 'customerPayments';
  static const String paymentAllocationsCollection = 'paymentAllocations';
  static const String expensesCollection = 'expenses';
  static const String incomesCollection = 'incomes';
  static const String transactionsCollection = 'transactions';
  static const String categoriesCollection = 'categories';
}
