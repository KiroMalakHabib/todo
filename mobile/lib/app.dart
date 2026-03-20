import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/network/dio_client.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/notifications/data/notification_service.dart';
import 'features/tasks/presentation/providers/tasks_provider.dart';
import 'l10n/app_localizations.dart';

class SmartTaskManagerApp extends ConsumerStatefulWidget {
  const SmartTaskManagerApp({super.key});

  @override
  ConsumerState<SmartTaskManagerApp> createState() => _SmartTaskManagerAppState();
}

class _SmartTaskManagerAppState extends ConsumerState<SmartTaskManagerApp> {
  @override
  void initState() {
    super.initState();
    NotificationService.instance.initialise(ref.read(dioProvider));
  }

  @override
  Widget build(BuildContext context) {
    // Invalidate task state whenever the signed-in user changes (sign-out,
    // account deletion + re-sign-in) so stale data from a previous session
    // is never shown.
    ref.listen(authStateProvider, (previous, next) {
      final prevUid = previous?.valueOrNull?.uid;
      final nextUid = next.valueOrNull?.uid;
      if (prevUid != nextUid) {
        ref.invalidate(tasksNotifierProvider);
      }
    });

    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final seedColor = ref.watch(primaryColorProvider);

    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'Smart Task Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(seedColor: seedColor),
      darkTheme: AppTheme.dark(seedColor: seedColor),
      themeMode: themeMode,
      locale: locale,
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('ar'),
      ],
    );
  }
}

// ── Theme mode provider ───────────────────────────────────────────────────────

const _kThemeModeKey = 'themeMode';

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_kThemeModeKey);
    if (value != null) {
      state = ThemeMode.values.firstWhere((m) => m.name == value,
          orElse: () => ThemeMode.system);
    }
  }

  void toggle() {
    setMode(state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeModeKey, mode.name);
  }
}

// ── Primary color provider ────────────────────────────────────────────────────

const _kColorKey = 'primaryColor';

/// A curated set of seed colors the user can pick from.
const List<({String name, Color color})> kPrimaryColorOptions = [
  (name: 'Indigo', color: Color(0xFF6366F1)),
  (name: 'Violet', color: Color(0xFF7C3AED)),
  (name: 'Blue', color: Color(0xFF3B82F6)),
  (name: 'Teal', color: Color(0xFF14B8A6)),
  (name: 'Green', color: Color(0xFF22C55E)),
  (name: 'Amber', color: Color(0xFFF59E0B)),
  (name: 'Rose', color: Color(0xFFF43F5E)),
  (name: 'Pink', color: Color(0xFFEC4899)),
];

final primaryColorProvider =
    StateNotifierProvider<PrimaryColorNotifier, Color>((ref) {
  return PrimaryColorNotifier();
});

class PrimaryColorNotifier extends StateNotifier<Color> {
  PrimaryColorNotifier() : super(kPrimaryColorOptions.first.color) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(_kColorKey);
    if (value != null) state = Color(value);
  }

  Future<void> setColor(Color color) async {
    state = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kColorKey, color.toARGB32());
  }
}

// ── Locale provider ───────────────────────────────────────────────────────────

const _kLocaleKey = 'locale';

/// Supported locales with their display names.
const List<({Locale locale, String name, String nativeName})> kSupportedLocales = [
  (locale: Locale('en'), name: 'English', nativeName: 'English'),
  (locale: Locale('ar'), name: 'Arabic', nativeName: 'العربية'),
];

/// `null` means follow system locale.
final localeProvider =
    StateNotifierProvider<LocaleNotifier, Locale?>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<Locale?> {
  LocaleNotifier() : super(null) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final tag = prefs.getString(_kLocaleKey);
    if (tag != null) state = Locale(tag);
  }

  Future<void> setLocale(Locale? locale) async {
    state = locale;
    final prefs = await SharedPreferences.getInstance();
    if (locale == null) {
      await prefs.remove(_kLocaleKey);
    } else {
      await prefs.setString(_kLocaleKey, locale.languageCode);
    }
  }
}
