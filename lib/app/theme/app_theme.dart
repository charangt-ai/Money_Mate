import 'package:flutter/material.dart';

/// Semantic finance color extension for Material 3 themes.
@immutable
class FinanceColors extends ThemeExtension<FinanceColors> {
  const FinanceColors({
    required this.received,
    required this.receivedContainer,
    required this.paidOrPayable,
    required this.paidOrPayableContainer,
    required this.pending,
    required this.pendingContainer,
    required this.neutral,
    required this.neutralContainer,
  });

  final Color received;
  final Color receivedContainer;
  final Color paidOrPayable;
  final Color paidOrPayableContainer;
  final Color pending;
  final Color pendingContainer;
  final Color neutral;
  final Color neutralContainer;

  static const FinanceColors light = FinanceColors(
    received: Color(0xFF15803D),
    receivedContainer: Color(0xFFDCFCE7),
    paidOrPayable: Color(0xFFB91C1C),
    paidOrPayableContainer: Color(0xFFFEE2E2),
    pending: Color(0xFFB45309),
    pendingContainer: Color(0xFFFEF3C7),
    neutral: Color(0xFF475569),
    neutralContainer: Color(0xFFF1F5F9),
  );

  @override
  FinanceColors copyWith({
    Color? received,
    Color? receivedContainer,
    Color? paidOrPayable,
    Color? paidOrPayableContainer,
    Color? pending,
    Color? pendingContainer,
    Color? neutral,
    Color? neutralContainer,
  }) {
    return FinanceColors(
      received: received ?? this.received,
      receivedContainer: receivedContainer ?? this.receivedContainer,
      paidOrPayable: paidOrPayable ?? this.paidOrPayable,
      paidOrPayableContainer:
          paidOrPayableContainer ?? this.paidOrPayableContainer,
      pending: pending ?? this.pending,
      pendingContainer: pendingContainer ?? this.pendingContainer,
      neutral: neutral ?? this.neutral,
      neutralContainer: neutralContainer ?? this.neutralContainer,
    );
  }

  @override
  FinanceColors lerp(ThemeExtension<FinanceColors>? other, double t) {
    if (other is! FinanceColors) return this;
    return FinanceColors(
      received: Color.lerp(received, other.received, t)!,
      receivedContainer: Color.lerp(
        receivedContainer,
        other.receivedContainer,
        t,
      )!,
      paidOrPayable: Color.lerp(paidOrPayable, other.paidOrPayable, t)!,
      paidOrPayableContainer: Color.lerp(
        paidOrPayableContainer,
        other.paidOrPayableContainer,
        t,
      )!,
      pending: Color.lerp(pending, other.pending, t)!,
      pendingContainer: Color.lerp(
        pendingContainer,
        other.pendingContainer,
        t,
      )!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      neutralContainer: Color.lerp(
        neutralContainer,
        other.neutralContainer,
        t,
      )!,
    );
  }
}

/// Material 3 light theme configuration for MoneyMate.
class AppTheme {
  AppTheme._();

  static const Color _primaryBlue = Color(0xFF1D4ED8);

  static ThemeData get lightTheme {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: _primaryBlue,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      extensions: const <ThemeExtension<dynamic>>[FinanceColors.light],
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFFF8FAFC),
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: colorScheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
