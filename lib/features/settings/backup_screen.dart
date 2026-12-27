import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_failure.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/journey_widgets.dart';
import '../../l10n/app_strings.dart';

/// Backup & Restore screen: encryption status card, passphrase sheet with reveal, stacked CTAs.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;
  String? _statusMessage;

  Future<String?> _promptPassphrase({
    required String title,
    required String description,
    bool confirm = false,
  }) async {
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;
    var obscure = true;

    return showAppFormSheet<String>(
      context,
      title: title,
      subtitle: 'AES-256-GCM encrypted · never saved',
      primaryLabel: 'Continue',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(description, style: Theme.of(ctx).textTheme.bodyMedium),
          const SizedBox(height: AppTokens.space16),
          TextField(
            controller: passCtrl,
            obscureText: obscure,
            decoration: InputDecoration(
              labelText: 'Passphrase (min 6 characters)',
              prefixIcon: const Icon(Icons.password_outlined),
              suffixIcon: IconButton(
                tooltip: obscure ? 'Show passphrase' : 'Hide passphrase',
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => obscure = !obscure),
              ),
            ),
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          if (confirm) ...[
            const SizedBox(height: AppTokens.space12),
            TextField(
              controller: confirmCtrl,
              obscureText: obscure,
              decoration: const InputDecoration(
                labelText: 'Confirm passphrase',
                prefixIcon: Icon(Icons.password_outlined),
              ),
              onChanged: (_) {
                if (error != null) setState(() => error = null);
              },
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: AppTokens.space12),
            Text(
              error!,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(ctx).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
      onSubmit: (ctx, setState) => () {
        final val = passCtrl.text;
        if (val.trim().length < 6) {
          setState(() => error = 'Passphrase must be at least 6 characters.');
          return;
        }
        if (confirm && val != confirmCtrl.text) {
          setState(() => error = 'Passphrases do not match.');
          return;
        }
        Navigator.of(ctx).pop(val);
      },
    );
  }

  Future<void> _exportBackup() async {
    final acknowledged = await showBackupPassphraseReminderSheet(context);
    if (!acknowledged || !mounted) return;

    final passphrase = await _promptPassphrase(
      title: 'Create backup',
      description:
          'Choose a passphrase. It is never saved. Keep it safe with your backup.',
      confirm: true,
    );
    if (passphrase == null) return;

    setState(() {
      _busy = true;
      _statusMessage = 'Encrypting backup...';
    });

    try {
      final bytes = await ref
          .read(backupServiceProvider)
          .createEncryptedBackup(passphrase);
      final tempDir = await getTemporaryDirectory();
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;
      final fileName =
          'lifevault_backup_$stamp.${AppConfig.backupFileExtension}';
      final outFile = File(p.join(tempDir.path, fileName));
      await outFile.writeAsBytes(bytes, flush: true);

      final current = await ref.read(appSettingsProvider.future);
      await ref
          .read(appSettingsProvider.notifier)
          .updateSettings(
            current.copyWith(
              lastBackupAt: DateTime.now().toUtc().toIso8601String(),
              lastBackupSizeBytes: bytes.length,
            ),
          );

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(outFile.path, mimeType: 'application/octet-stream')],
          subject: 'LifeVault Backup',
        ),
      );

      if (mounted) {
        setState(() {
          _statusMessage =
              'Backup saved (${AppFormatters.formatBytes(bytes.length)}).';
        });
      }
      ref.read(playEcosystemProvider).maybeRequestInAppReview(hasEngaged: true);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _statusMessage = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _statusMessage = 'Could not create backup.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    final picked = await FilePicker.pickFiles(type: FileType.any);
    if (picked.isEmpty) return;
    final bytes = await picked.first.readAsBytes();
    if (bytes.isEmpty) {
      setState(() => _statusMessage = 'Could not read the selected file.');
      return;
    }

    final passphrase = await _promptPassphrase(
      title: 'Unlock backup',
      description: 'Enter the passphrase used when this backup was created.',
    );
    if (passphrase == null) return;

    setState(() {
      _busy = true;
      _statusMessage = 'Checking backup integrity...';
    });

    try {
      final service = ref.read(backupServiceProvider);
      final preview = await service.validateAndDecryptBackup(
        archiveBytes: Uint8List.fromList(bytes),
        passphrase: passphrase,
      );

      if (!mounted) return;
      final mode = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Backup verified'),
          content: Text(
            'Created: ${AppFormatters.formatIsoDate(preview.createdAt)}\n'
            'Records: ${preview.totalRecords}\n'
            'Files: ${preview.attachmentCount}\n\n'
            'Current data stays unchanged until you choose an option.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text('Cancel'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop('merge'),
              child: const Text('Merge'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTokens.emergencyRed,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop('replace'),
              child: const Text('Replace all'),
            ),
          ],
        ),
      );
      if (mode == null) {
        setState(() => _statusMessage = 'Restore cancelled.');
        return;
      }

      setState(() => _statusMessage = 'Restoring backup...');
      await service.applyValidatedRestore(
        preview: preview,
        replaceExisting: mode == 'replace',
      );
      ref.read(dataRevisionProvider.notifier).bump();
      if (mounted) {
        setState(
          () => _statusMessage =
              'Restore complete (${mode == 'replace' ? 'replaced' : 'merged'}).',
        );
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _statusMessage = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _statusMessage =
              'Restore failed. Existing data remains unchanged.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final settings = ref.watch(appSettingsProvider).value;
    final hasBackup = settings?.lastBackupAt != null;

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Backup & Restore',
        actions: [
          HelpIconButton(
            title: 'Backup & Restore',
            help: AppStrings.helpBackup,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.screenPadding),
        children: [
          InfoCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconBadge(icon: Icons.enhanced_encryption_outlined),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'End-to-end encrypted file',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Your backup is encrypted with your passphrase. It is never saved by LifeVault.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.cardGap),

          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusChip(
                  icon: hasBackup
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  label: hasBackup ? 'Backup saved' : 'No backup yet',
                  backgroundColor: hasBackup
                      ? (isDark
                            ? AppTokens.careGreenDark
                            : AppTokens.careGreenLight)
                      : null,
                  foregroundColor: hasBackup ? AppTokens.careGreen : null,
                ),
                const SizedBox(height: AppTokens.space12),
                Text('Last backup', style: theme.textTheme.labelSmall),
                const SizedBox(height: 2),
                Text(
                  hasBackup
                      ? '${AppFormatters.formatIsoDate(settings!.lastBackupAt)} · ${AppFormatters.formatBytes(settings.lastBackupSizeBytes ?? 0)}'
                      : 'Never created',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space24),

          PrimaryButton(
            label: _busy ? 'Working...' : 'Create backup',
            icon: Icons.backup_outlined,
            onPressed: _busy ? null : _exportBackup,
          ),
          const SizedBox(height: AppTokens.cardGap),
          SecondaryButton(
            label: 'Restore from backup',
            icon: Icons.restore_outlined,
            onPressed: _busy ? null : _restoreBackup,
          ),

          if (_statusMessage != null) ...[
            const SizedBox(height: AppTokens.space16),
            InfoCard(
              backgroundColor: theme.colorScheme.surfaceContainer,
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: Text(
                      _statusMessage!,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
