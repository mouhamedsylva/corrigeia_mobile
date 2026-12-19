import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Colours that carry a meaning in the app. Like on paper: blue ink for the
/// app, pencil for what the AI proposes, red ink for the teacher's marks.
@immutable
class InkColors extends ThemeExtension<InkColors> {
  const InkColors({
    required this.paper,
    required this.rule,
    required this.pencil,
    required this.red,
    required this.redSoft,
    required this.green,
    required this.greenSoft,
    required this.amber,
    required this.amberSoft,
  });

  /// Page background, behind the cards.
  final Color paper;

  /// Lines of the ruled paper.
  final Color rule;

  /// The AI's proposals, not yet validated.
  final Color pencil;
  final Color red, redSoft;
  final Color green, greenSoft;
  final Color amber, amberSoft;

  static const light = InkColors(
    paper: Color(0xFFF3F6FC),
    rule: Color(0xFFC9D6F2),
    pencil: Color(0xFF56617A),
    red: Color(0xFFC0182B),
    redSoft: Color(0xFFFDE8EA),
    green: Color(0xFF12663D),
    greenSoft: Color(0xFFDCF3E5),
    amber: Color(0xFF7E4A00),
    amberSoft: Color(0xFFFFEDC7),
  );

  static const dark = InkColors(
    paper: Color(0xFF0D1322),
    rule: Color(0xFF26345A),
    pencil: Color(0xFFAEB9D2),
    red: Color(0xFFFF8F97),
    redSoft: Color(0xFF45151C),
    green: Color(0xFF82DBA9),
    greenSoft: Color(0xFF10382A),
    amber: Color(0xFFFFCB70),
    amberSoft: Color(0xFF422D06),
  );

  @override
  InkColors copyWith() => this;

  @override
  InkColors lerp(InkColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return InkColors(
      paper: mix(paper, other.paper),
      rule: mix(rule, other.rule),
      pencil: mix(pencil, other.pencil),
      red: mix(red, other.red),
      redSoft: mix(redSoft, other.redSoft),
      green: mix(green, other.green),
      greenSoft: mix(greenSoft, other.greenSoft),
      amber: mix(amber, other.amber),
      amberSoft: mix(amberSoft, other.amberSoft),
    );
  }
}

extension ThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  InkColors get ink => Theme.of(this).extension<InkColors>()!;
}

const _light = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF1F3FB8),
  onPrimary: Colors.white,
  primaryContainer: Color(0xFFE1E8FD),
  onPrimaryContainer: Color(0xFF142A80),
  secondary: Color(0xFF43506B),
  onSecondary: Colors.white,
  secondaryContainer: Color(0xFFE1E8FD),
  onSecondaryContainer: Color(0xFF142A80),
  error: Color(0xFFC0182B),
  onError: Colors.white,
  errorContainer: Color(0xFFFDE8EA),
  onErrorContainer: Color(0xFF7D0C19),
  surface: Colors.white,
  onSurface: Color(0xFF121C33),
  onSurfaceVariant: Color(0xFF48546E),
  surfaceContainerLowest: Colors.white,
  surfaceContainerLow: Color(0xFFF8FAFE),
  surfaceContainer: Color(0xFFF3F6FC),
  surfaceContainerHigh: Color(0xFFEBF0F9),
  surfaceContainerHighest: Color(0xFFE2E9F5),
  outline: Color(0xFF77839D),
  outlineVariant: Color(0xFFD5DDEB),
  inverseSurface: Color(0xFF1B2744),
  onInverseSurface: Colors.white,
  inversePrimary: Color(0xFFA9BCFF),
);

const _dark = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFA9BCFF),
  onPrimary: Color(0xFF0B1C60),
  primaryContainer: Color(0xFF253875),
  onPrimaryContainer: Color(0xFFDEE5FF),
  secondary: Color(0xFFB8C3DC),
  onSecondary: Color(0xFF1B2744),
  secondaryContainer: Color(0xFF253875),
  onSecondaryContainer: Color(0xFFDEE5FF),
  error: Color(0xFFFF8F97),
  onError: Color(0xFF4A0710),
  errorContainer: Color(0xFF45151C),
  onErrorContainer: Color(0xFFFFD9DB),
  surface: Color(0xFF161F36),
  onSurface: Color(0xFFEAEFFC),
  onSurfaceVariant: Color(0xFFB4BFD8),
  surfaceContainerLowest: Color(0xFF0A101D),
  surfaceContainerLow: Color(0xFF121A2E),
  surfaceContainer: Color(0xFF161F36),
  surfaceContainerHigh: Color(0xFF1E2945),
  surfaceContainerHighest: Color(0xFF273454),
  outline: Color(0xFF8996B5),
  outlineVariant: Color(0xFF2D3A5C),
  inverseSurface: Color(0xFFEAEFFC),
  onInverseSurface: Color(0xFF121C33),
  inversePrimary: Color(0xFF1F3FB8),
);

/// Digits of equal width, so that marks line up in columns.
const tabular = [FontFeature.tabularFigures()];

/// The content goes up to the edges, under transparent system bars.
SystemUiOverlayStyle systemBars(Brightness brightness) {
  final icons = brightness == Brightness.light
      ? Brightness.dark
      : Brightness.light;
  final scheme = brightness == Brightness.light ? _light : _dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: brightness,
    statusBarIconBrightness: icons,
    systemNavigationBarColor: scheme.surface,
    systemNavigationBarIconBrightness: icons,
  );
}

ThemeData buildTheme(Brightness brightness) {
  final scheme = brightness == Brightness.light ? _light : _dark;
  final ink = brightness == Brightness.light ? InkColors.light : InkColors.dark;

  TextStyle title(double size, FontWeight weight, [double height = 1.2]) =>
      TextStyle(
        fontFamily: 'Bricolage',
        fontSize: size,
        fontVariations: [FontVariation.weight(weight.value.toDouble())],
        fontWeight: weight,
        height: height,
        letterSpacing: -0.2,
        color: scheme.onSurface,
      );
  TextStyle body(double size, FontWeight weight, {Color? color}) => TextStyle(
    fontFamily: 'Figtree',
    fontSize: size,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    fontWeight: weight,
    height: 1.4,
    letterSpacing: 0,
    color: color ?? scheme.onSurface,
  );

  final text = TextTheme(
    displaySmall: title(38, .w700, 1.08),
    headlineMedium: title(28, .w700),
    headlineSmall: title(23, .w700),
    titleLarge: title(20, .w700),
    titleMedium: body(16.5, .w600),
    titleSmall: body(14.5, .w600),
    bodyLarge: body(16, .w400),
    bodyMedium: body(15, .w400),
    bodySmall: body(13.5, .w400, color: scheme.onSurfaceVariant),
    labelLarge: body(16, .w600),
    labelMedium: body(13.5, .w600),
    labelSmall: body(12.5, .w600),
  );

  final rounded = RoundedRectangleBorder(borderRadius: .circular(14));
  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: .circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: ink.paper,
    fontFamily: 'Figtree',
    textTheme: text,
    extensions: [ink],
    appBarTheme: AppBarTheme(
      systemOverlayStyle: systemBars(brightness),
      backgroundColor: ink.paper,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: .zero,
      color: scheme.surface,
      clipBehavior: .antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: .circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const .symmetric(horizontal: 22),
        shape: rounded,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const .symmetric(horizontal: 20),
        shape: rounded,
        side: BorderSide(color: scheme.outline),
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: text.labelLarge,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      extendedTextStyle: text.labelLarge,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: .circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const .symmetric(horizontal: 16, vertical: 16),
      border: field(scheme.outline),
      enabledBorder: field(scheme.outline),
      focusedBorder: field(scheme.primary, 2),
      errorBorder: field(scheme.error),
      focusedErrorBorder: field(scheme.error, 2),
      errorMaxLines: 3,
      helperMaxLines: 3,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: .resolveWith(
        (states) => text.labelSmall!.copyWith(
          color: states.contains(WidgetState.selected)
              ? scheme.onSurface
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: .vertical(top: .circular(22)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: .circular(20)),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: .floating,
      shape: RoundedRectangleBorder(borderRadius: .circular(12)),
      contentTextStyle: text.bodyMedium!.copyWith(
        color: scheme.onInverseSurface,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      space: 1,
      thickness: 1,
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: text.titleSmall,
      unselectedLabelStyle: text.titleSmall,
      dividerColor: scheme.outlineVariant,
      indicatorSize: .tab,
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: text.titleMedium,
      subtitleTextStyle: text.bodySmall,
      iconColor: scheme.onSurfaceVariant,
    ),
  );
}
