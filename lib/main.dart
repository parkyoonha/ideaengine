import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/storage_service.dart';

void main() {
  runApp(const IdeaEngineApp());
}

final ValueNotifier<ThemeMode> appThemeMode =
    ValueNotifier<ThemeMode>(ThemeMode.system);

Future<void> setAppThemeMode(ThemeMode mode) async {
  appThemeMode.value = mode;
  await StorageService().setThemeMode(mode);
}

class IdeaEngineApp extends StatefulWidget {
  const IdeaEngineApp({super.key});

  @override
  State<IdeaEngineApp> createState() => _IdeaEngineAppState();
}

class _IdeaEngineAppState extends State<IdeaEngineApp> {
  @override
  void initState() {
    super.initState();
    StorageService().getThemeMode().then((mode) {
      if (!mounted) return;
      appThemeMode.value = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: '아이디어 조합 엔진',
          debugShowCheckedModeBanner: false,
          theme: _buildLightTheme(),
          darkTheme: _buildDarkTheme(),
          themeMode: mode,
          home: const HomeScreen(),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Shared design tokens
// ---------------------------------------------------------------------------

class AppRadii {
  static const double sm = 6;
  static const double md = 10;
  static const double lg = 14;
}

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 18;
  static const double xl = 24;
}

const _kFontFamilyFallbacks = <String>[
  'Inter',
  'Pretendard',
  'Apple SD Gothic Neo',
  'Noto Sans KR',
  'Segoe UI',
];

TextTheme _buildTextTheme({required Color onSurface}) {
  TextStyle base(double size,
          {FontWeight weight = FontWeight.w500,
          double height = 1.45,
          double letter = -0.1,
          Color? color}) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letter,
        color: color ?? onSurface,
        fontFamilyFallback: _kFontFamilyFallbacks,
      );
  return TextTheme(
    headlineLarge: base(32, weight: FontWeight.w600, height: 1.2, letter: -0.6),
    headlineMedium:
        base(26, weight: FontWeight.w600, height: 1.25, letter: -0.5),
    headlineSmall: base(20, weight: FontWeight.w600, height: 1.3, letter: -0.3),
    titleLarge: base(17, weight: FontWeight.w600, height: 1.35, letter: -0.2),
    titleMedium: base(15, weight: FontWeight.w600, height: 1.4),
    titleSmall: base(13, weight: FontWeight.w600, height: 1.4, letter: 0.0),
    bodyLarge: base(14.5, weight: FontWeight.w400, height: 1.6),
    bodyMedium: base(13.5, weight: FontWeight.w400, height: 1.55),
    bodySmall: base(12.5, weight: FontWeight.w400, height: 1.5),
    labelLarge: base(13, weight: FontWeight.w500, height: 1.35),
    labelMedium: base(12, weight: FontWeight.w500, height: 1.3, letter: 0.1),
    labelSmall: base(11, weight: FontWeight.w500, height: 1.3, letter: 0.3),
  );
}

// ---------------------------------------------------------------------------
// Light theme — refined, Google AI Studio inspired
// ---------------------------------------------------------------------------

ThemeData _buildLightTheme() {
  const scaffoldBg = Color(0xFFFAFAF7);
  const surface = Color(0xFFFFFFFF);
  const surfaceContainer = Color(0xFFF3F2EE);
  const onSurface = Color(0xFF1A1A1F);
  const onSurfaceMuted = Color(0xFF6B6B72);
  const outline = Color(0xFFE5E3DD);
  const primary = Color(0xFF3C3C3C);
  const secondary = Color(0xFF5C5C5C);

  final colorScheme = ColorScheme.fromSeed(
    seedColor: primary,
    brightness: Brightness.light,
    primary: primary,
    secondary: secondary,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant: onSurfaceMuted,
    surfaceContainerHighest: surfaceContainer,
    outline: outline,
    outlineVariant: const Color(0xFFEFEEEA),
  );

  return _composeTheme(
    colorScheme: colorScheme,
    scaffoldBg: scaffoldBg,
    surface: surface,
    outline: outline,
    onSurface: onSurface,
  );
}

// ---------------------------------------------------------------------------
// Dark theme — refined, less neon, more neutral
// ---------------------------------------------------------------------------

ThemeData _buildDarkTheme() {
  const scaffoldBg = Color(0xFF0E0E10);
  const surface = Color(0xFF161618);
  const surfaceContainer = Color(0xFF1D1D20);
  const onSurface = Color(0xFFE8E8EA);
  const onSurfaceMuted = Color(0xFF9A9AA0);
  const outline = Color(0xFF2A2A2E);
  const primary = Color(0xFFB8B8B8);
  const secondary = Color(0xFF8C8C8C);

  final colorScheme = ColorScheme.fromSeed(
    seedColor: primary,
    brightness: Brightness.dark,
    primary: primary,
    secondary: secondary,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant: onSurfaceMuted,
    surfaceContainerHighest: surfaceContainer,
    outline: outline,
    outlineVariant: const Color(0xFF24242A),
  );

  return _composeTheme(
    colorScheme: colorScheme,
    scaffoldBg: scaffoldBg,
    surface: surface,
    outline: outline,
    onSurface: onSurface,
  );
}

// ---------------------------------------------------------------------------
// Shared theme composition
// ---------------------------------------------------------------------------

ThemeData _composeTheme({
  required ColorScheme colorScheme,
  required Color scaffoldBg,
  required Color surface,
  required Color outline,
  required Color onSurface,
}) {
  final textTheme = _buildTextTheme(onSurface: onSurface);
  return ThemeData(
    colorScheme: colorScheme,
    useMaterial3: true,
    scaffoldBackgroundColor: scaffoldBg,
    visualDensity: VisualDensity.compact,
    splashFactory: NoSplash.splashFactory,
    fontFamilyFallback: _kFontFamilyFallbacks,
    appBarTheme: AppBarTheme(
      backgroundColor: scaffoldBg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 44,
      titleSpacing: 16,
      titleTextStyle: textTheme.titleMedium,
      iconTheme: IconThemeData(
        size: 16,
        color: onSurface.withValues(alpha: 0.7),
      ),
      shape: Border(
        bottom: BorderSide(color: outline.withValues(alpha: 0.6)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        visualDensity: VisualDensity.compact,
        minimumSize: const Size(34, 34),
        iconSize: 17,
        foregroundColor: onSurface.withValues(alpha: 0.75),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
        textStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
        visualDensity: VisualDensity.compact,
        minimumSize: const Size(0, 38),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        visualDensity: VisualDensity.compact,
        minimumSize: const Size(0, 34),
        side: BorderSide(color: outline.withValues(alpha: 0.8)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        visualDensity: VisualDensity.compact,
        minimumSize: const Size(0, 30),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: colorScheme.primary, width: 1.4),
      ),
      hintStyle: TextStyle(
        fontSize: 13,
        color: onSurface.withValues(alpha: 0.42),
      ),
    ),
    chipTheme: ChipThemeData(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      labelStyle: const TextStyle(fontSize: 12, letterSpacing: -0.1),
      side: BorderSide(color: outline),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
    ),
    dialogTheme: DialogThemeData(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      backgroundColor: surface,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colorScheme.surfaceContainerHighest,
      contentTextStyle: TextStyle(
        color: onSurface,
        fontSize: 13,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: outline.withValues(alpha: 0.6),
      thickness: 1,
      space: 1,
    ),
    textTheme: textTheme,
  );
}
