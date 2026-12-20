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

/// Clean Backup & Restore screen: plain info card, status card, two stacked buttons.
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

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(description, style: Theme.of(ctx).textTheme.bodyMedium),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Passphrase (min 6 characters)',
                    prefixIcon: Icon(Icons.password_outlined),
                  ),
                ),
                if (confirm) ...[
                  const SizedBox(height: AppTokens.space12),
                  TextField(
                    controller: confirmCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm passphrase',
                      prefixIcon: Icon(Icons.password_outlined),
                    ),
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: AppTokens.space8),
                  Text(
                    error!,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(ctx).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final val = passCtrl.text;
                if (val.trim().length < 6) {
                  setState(
                    () => error = 'Passphrase must be at least 6 characters.',
                  );
                  return;
                }
                if (confirm && val != confirmCtrl.text) {
                  setState(() => error = 'Passphrases do not match.');
                  return;
                }
                Navigator.of(ctx).pop(val);
              },
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
    return result;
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
    final settings = ref.watch(appSettingsProvider).value;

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
          // Plain info card (no yellow banner)
          InfoCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.enhanced_encryption_outlined,
                  size: 24,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(
                    'Your backup is encrypted. Keep your passphrase safe. It is never saved.',
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.cardGap),

          // Status card
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Last backup', style: theme.textTheme.labelSmall),
                const SizedBox(height: AppTokens.space4),
                Text(
                  settings?.lastBackupAt != null
                      ? '${AppFormatters.formatIsoDate(settings!.lastBackupAt)} · ${AppFormatters.formatBytes(settings.lastBackupSizeBytes ?? 0)}'
                      : 'Never',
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
              child: Text(_statusMessage!, style: theme.textTheme.bodyLarge),
            ),
          ],
        ],
      ),
    );
  }
}
