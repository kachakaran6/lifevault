import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'app/providers.dart';
import 'app/router.dart';
import 'core/config/app_config.dart';
import 'core/errors/app_failure.dart';
import 'core/security/key_manager.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/common_widgets.dart';
import 'data/database/local_database.dart';
import 'data/file_vault/encrypted_file_vault.dart';
import 'domain/entities/entities.dart';
import 'features/settings/app_lock_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final keyManager = KeyManager();
  final fileVault = EncryptedFileVault(keyManager: keyManager);

  try {
    // Clean up any orphaned temp/staging artifacts left by interrupted imports.
    await fileVault.cleanupStaging();

    final localDb = await LocalDatabase.openEncrypted(keyManager: keyManager);
    final settingsRows = await localDb.raw.query(
      'app_settings',
      where: 'id = 1',
      limit: 1,
    );
    final initialSettings = settingsRows.isNotEmpty
        ? AppSettings.fromMap(settingsRows.first)
        : const AppSettings();

    await keyManager.setSecureScreenEnabled(
      initialSettings.secureScreenEnabled,
    );

    final startLocked =
        initialSettings.appLockEnabled && await keyManager.hasPin();

    runApp(
      ProviderScope(
        overrides: [
          keyManagerProvider.overrideWithValue(keyManager),
          encryptedFileVaultProvider.overrideWithValue(fileVault),
          localDatabaseProvider.overrideWithValue(localDb),
        ],
        child: LifeVaultApp(
          initialSettings: initialSettings,
          startLocked: startLocked,
        ),
      ),
    );
  } on AppFailure catch (e) {
    runApp(_BootstrapErrorApp(message: e.message, hint: e.recoveryHint));
  } catch (_) {
    runApp(
      const _BootstrapErrorApp(
        message: 'LifeVault could not initialize its encrypted local storage.',
        hint:
            'Restart the app. If this persists, check device storage availability.',
      ),
    );
  }
}

class LifeVaultApp extends ConsumerStatefulWidget {
  const LifeVaultApp({
    super.key,
    required this.initialSettings,
    required this.startLocked,
  });

  final AppSettings initialSettings;
  final bool startLocked;

  @override
  ConsumerState<LifeVaultApp> createState() => _LifeVaultAppState();
}

class _LifeVaultAppState extends ConsumerState<LifeVaultApp>
    with WidgetsBindingObserver {
  late final GoRouter _router;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _router = createAppRouter(
      onboardingCompleted: widget.initialSettings.onboardingCompleted,
    );
    if (widget.startLocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(sessionLockedProvider.notifier).lock();
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final eco = ref.read(playEcosystemProvider);
      eco.checkAndStartUpdate();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final settings = ref.read(appSettingsProvider).value;
    if (settings == null || !settings.appLockEnabled) return;

    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now().toUtc();
    } else if (state == AppLifecycleState.resumed && _pausedAt != null) {
      final elapsed = DateTime.now().toUtc().difference(_pausedAt!).inSeconds;
      _pausedAt = null;
      if (elapsed >= settings.lockTimeoutSeconds) {
        ref.read(sessionLockedProvider.notifier).lock();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings =
        ref.watch(appSettingsProvider).value ?? widget.initialSettings;
    final isLocked = ref.watch(sessionLockedProvider);
    final accent = AppAccentId.fromId(settings.accentId);
    final themeMode = AppThemePreference.fromId(
      settings.themeMode,
    ).toThemeMode();

    final lightTheme = AppTheme.build(
      brightness: Brightness.light,
      accent: accent,
    );
    final darkTheme = AppTheme.build(
      brightness: Brightness.dark,
      accent: accent,
    );

    if (isLocked) {
      return MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: themeMode,
        home: AppLockScreen(
          onUnlocked: () => ref.read(sessionLockedProvider.notifier).unlock(),
        ),
      );
    }

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      routerConfig: _router,
    );
  }
}

class _BootstrapErrorApp extends StatelessWidget {
  const _BootstrapErrorApp({required this.message, this.hint});

  final String message;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(
        brightness: Brightness.light,
        accent: AppAccentId.ocean,
      ),
      home: Scaffold(
        body: ErrorStateView(message: message, recoveryHint: hint),
      ),
    );
  }
}
