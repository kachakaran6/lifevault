import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common_widgets.dart';

/// Local app lock screen supporting PIN (with rate limiting) and optional biometrics.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  final _pinController = TextEditingController();
  final _localAuth = LocalAuthentication();
  String? _error;
  bool _busy = false;
  bool _obscure = true;
  DateTime? _lockoutUntil;
  Timer? _timer;
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _initLockState();
  }

  Future<void> _initLockState() async {
    final keyManager = ref.read(keyManagerProvider);
    final lockout = await keyManager.getLockoutUntil();
    final settings = await ref.read(appSettingsProvider.future);
    bool canBio = false;
    if (settings.biometricEnabled) {
      try {
        canBio =
            await _localAuth.canCheckBiometrics &&
            await _localAuth.isDeviceSupported();
      } catch (_) {
        canBio = false;
      }
    }
    if (!mounted) return;
    setState(() {
      _lockoutUntil = lockout;
      _biometricAvailable = canBio;
    });
    if (lockout != null) {
      _startLockoutTimer();
    } else if (canBio) {
      await _tryBiometric();
    }
  }

  void _startLockoutTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_lockoutUntil == null ||
          DateTime.now().toUtc().isAfter(_lockoutUntil!)) {
        _timer?.cancel();
        if (mounted) {
          setState(() {
            _lockoutUntil = null;
            _error = null;
          });
        }
      } else if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _tryBiometric() async {
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Unlock LifeVault to access your medical folder',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      if (authenticated && mounted) {
        widget.onUnlocked();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Biometric unlock unavailable. Please enter your PIN.';
        });
      }
    }
  }

  Future<void> _verifyPin() async {
    final pin = _pinController.text.trim();
    if (pin.length < 4) {
      setState(() => _error = 'Enter your 4 to 6 digit PIN.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await ref.read(keyManagerProvider).verifyPin(pin);
    if (!mounted) return;
    setState(() => _busy = false);

    if (res.isValid) {
      _pinController.clear();
      widget.onUnlocked();
      return;
    }

    _pinController.clear();
    if (res.isLockedOut && res.lockoutUntil != null) {
      setState(() {
        _lockoutUntil = res.lockoutUntil;
        _error = 'Too many failed attempts. Please wait before trying again.';
      });
      _startLockoutTimer();
    } else {
      final remaining = (AppConfig.maxPinAttemptsBeforeLockout - res.attempts)
          .clamp(0, AppConfig.maxPinAttemptsBeforeLockout);
      setState(() {
        _error = remaining > 0
            ? 'Incorrect PIN. $remaining attempt(s) before temporary lockout.'
            : 'Incorrect PIN.';
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLockedOut =
        _lockoutUntil != null && _lockoutUntil!.isAfter(DateTime.now().toUtc());
    final waitSeconds = isLockedOut
        ? _lockoutUntil!.difference(DateTime.now().toUtc()).inSeconds + 1
        : 0;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.screenPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const BrandLogo(size: 52),
                    ),
                  ),
                  const SizedBox(height: AppTokens.space16),
                  Text(
                    'LifeVault is locked',
                    style: theme.textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTokens.space8),
                  Text(
                    'Enter your local PIN to unlock your medical records.',
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTokens.space24),
                  InfoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _pinController,
                          keyboardType: TextInputType.number,
                          obscureText: _obscure,
                          maxLength: 6,
                          enabled: !isLockedOut && !_busy,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 8,
                          ),
                          decoration: InputDecoration(
                            labelText: 'PIN',
                            prefixIcon: const Icon(Icons.pin_outlined),
                            suffixIcon: IconButton(
                              tooltip: _obscure ? 'Show PIN' : 'Hide PIN',
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                            counterText: '',
                          ),
                          onSubmitted: (_) => _verifyPin(),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: AppTokens.space12),
                          Container(
                            padding: const EdgeInsets.all(AppTokens.space12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(
                                AppTokens.radiusSm,
                              ),
                            ),
                            child: Text(
                              isLockedOut
                                  ? '$_error Try again in ${waitSeconds}s.'
                                  : _error!,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onErrorContainer,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppTokens.space16),
                        PrimaryButton(
                          label: _busy ? 'Checking...' : 'Unlock with PIN',
                          icon: Icons.lock_open_outlined,
                          onPressed: (isLockedOut || _busy) ? null : _verifyPin,
                        ),
                        if (_biometricAvailable) ...[
                          const SizedBox(height: AppTokens.space12),
                          SecondaryButton(
                            label: 'Use biometrics',
                            icon: Icons.fingerprint,
                            onPressed: isLockedOut ? null : _tryBiometric,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space24),
                  Text(
                    'Biometrics are never the only unlock method. Your PIN is '
                    'always stored as a salted cryptographic hash on this device.',
                    style: theme.textTheme.labelSmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
