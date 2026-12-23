import 'package:lenco_flutter/src/ui/material.dart';

/// Look of the checkout.
///
/// By default everything comes from your app's [ThemeData]. To change it, add
/// this to [ThemeData.extensions]:
///
/// ```dart
/// theme.copyWith(
///   extensions: [LencoCheckoutTheme.from(theme).copyWith(gap: 12)],
/// )
/// ```
///
/// Text fields follow [ThemeData.inputDecorationTheme].
@immutable
class LencoCheckoutTheme extends ThemeExtension<LencoCheckoutTheme> {
  /// Creates a look from scratch. Usually [LencoCheckoutTheme.from] is easier.
  const LencoCheckoutTheme({
    required this.accent,
    required this.outline,
    required this.success,
    required this.error,
    required this.amountStyle,
    required this.titleStyle,
    required this.labelStyle,
    required this.bodyStyle,
    this.primaryButtonStyle,
    this.secondaryButtonStyle,
    this.radius = const BorderRadius.all(Radius.circular(8)),
    this.tilePadding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.gap = 16,
    this.iconSize = 24,
    this.maxWidth = 480,
  });

  /// Derives a look from [theme].
  factory LencoCheckoutTheme.from(ThemeData theme) {
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final muted = TextStyle(color: colors.onSurfaceVariant);
    return LencoCheckoutTheme(
      accent: colors.primary,
      outline: colors.outlineVariant,
      success: colors.primary,
      error: colors.error,
      amountStyle: (text.headlineMedium ?? const TextStyle()).copyWith(
        color: colors.onSurface,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      titleStyle: (text.titleLarge ?? const TextStyle()).copyWith(
        color: colors.onSurface,
      ),
      labelStyle: (text.labelLarge ?? const TextStyle()).merge(muted),
      bodyStyle: (text.bodyLarge ?? const TextStyle()).copyWith(
        color: colors.onSurface,
      ),
      primaryButtonStyle: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
      ),
      secondaryButtonStyle: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
      ),
    );
  }

  /// The look for [context]: your extension if there is one, or the default.
  static LencoCheckoutTheme of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<LencoCheckoutTheme>() ??
        LencoCheckoutTheme.from(theme);
  }

  /// Marks the selected method.
  final Color accent;

  /// Border of methods that are not selected.
  final Color outline;

  /// Icon after a successful payment.
  final Color success;

  /// Error text and the icon after a failed payment.
  final Color error;

  /// The amount.
  final TextStyle amountStyle;

  /// Titles.
  final TextStyle titleStyle;

  /// Small labels.
  final TextStyle labelStyle;

  /// Messages and method names.
  final TextStyle bodyStyle;

  /// Buttons that move the payment forward.
  final ButtonStyle? primaryButtonStyle;

  /// Other buttons.
  final ButtonStyle? secondaryButtonStyle;

  /// Corners of the payment methods.
  final BorderRadius radius;

  /// Space inside a payment method.
  final EdgeInsetsGeometry tilePadding;

  /// Space between parts. Related items use half of it.
  final double gap;

  /// Size of method icons. Result icons are twice as large.
  final double iconSize;

  /// Widest the checkout gets on large screens.
  final double maxWidth;

  @override
  LencoCheckoutTheme copyWith({
    Color? accent,
    Color? outline,
    Color? success,
    Color? error,
    TextStyle? amountStyle,
    TextStyle? titleStyle,
    TextStyle? labelStyle,
    TextStyle? bodyStyle,
    ButtonStyle? primaryButtonStyle,
    ButtonStyle? secondaryButtonStyle,
    BorderRadius? radius,
    EdgeInsetsGeometry? tilePadding,
    double? gap,
    double? iconSize,
    double? maxWidth,
  }) => LencoCheckoutTheme(
    accent: accent ?? this.accent,
    outline: outline ?? this.outline,
    success: success ?? this.success,
    error: error ?? this.error,
    amountStyle: amountStyle ?? this.amountStyle,
    titleStyle: titleStyle ?? this.titleStyle,
    labelStyle: labelStyle ?? this.labelStyle,
    bodyStyle: bodyStyle ?? this.bodyStyle,
    primaryButtonStyle: primaryButtonStyle ?? this.primaryButtonStyle,
    secondaryButtonStyle: secondaryButtonStyle ?? this.secondaryButtonStyle,
    radius: radius ?? this.radius,
    tilePadding: tilePadding ?? this.tilePadding,
    gap: gap ?? this.gap,
    iconSize: iconSize ?? this.iconSize,
    maxWidth: maxWidth ?? this.maxWidth,
  );

  /// Switches halfway: a checkout does not need to blend between themes.
  @override
  LencoCheckoutTheme lerp(LencoCheckoutTheme? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
