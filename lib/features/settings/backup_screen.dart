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

/// Encrypted backup creation and validated restore screen (ADR-006).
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
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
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
    final passphrase = await _promptPassphrase(
      title: 'Create encrypted backup',
      description:
          'Choose a strong passphrase. LifeVault never stores this passphrase. '
          'If you lose both the device and your passphrase, the backup cannot be opened.',
      confirm: true,
    );
    if (passphrase == null) return;

    setState(() {
      _busy = true;
      _statusMessage = 'Encrypting database and attachments...';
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
          subject: 'LifeVault Encrypted Backup',
        ),
      );

      if (mounted) {
        setState(() {
          _statusMessage =
              'Backup created (${AppFormatters.formatBytes(bytes.length)}). Save it safely.';
        });
      }
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() => _statusMessage = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _statusMessage = 'Failed to create encrypted backup.');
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
      setState(
        () => _statusMessage = 'Could not read the selected backup file.',
      );
      return;
    }

    final passphrase = await _promptPassphrase(
      title: 'Unlock backup',
      description: 'Enter the passphrase used when this backup was created.',
    );
    if (passphrase == null) return;

    setState(() {
      _busy = true;
      _statusMessage = 'Validating archive integrity...';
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
            'Total records: ${preview.totalRecords}\n'
            'Attachments: ${preview.attachmentCount}\n\n'
            'Choose how to restore. Your current data is unchanged until you confirm.',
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

      setState(() => _statusMessage = 'Applying validated restore...');
      await service.applyValidatedRestore(
        preview: preview,
        replaceExisting: mode == 'replace',
      );
      ref.read(dataRevisionProvider.notifier).bump();
      if (mounted) {
        setState(
          () => _statusMessage =
              'Restore completed (${mode == 'replace' ? 'replaced' : 'merged'}).',
        );
      }
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() => _statusMessage = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _statusMessage =
              'Restore failed. Your existing data remains untouched.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Encrypted backup & restore')),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.gutter),
        children: [
          const DisclaimerBanner(
            compact: true,
            text:
                'Backups are encrypted with AES-256-GCM using a key derived from '
                'your passphrase. Your passphrase is never saved. Keep your backup '
                'and passphrase safe in separate places.',
          ),
          const SizedBox(height: AppTokens.space16),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Last backup status',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppTokens.space8),
                Text(
                  settings?.lastBackupAt != null
                      ? '${AppFormatters.formatIsoDate(settings!.lastBackupAt)} '
                            '(${AppFormatters.formatBytes(settings.lastBackupSizeBytes ?? 0)})'
                      : 'No encrypted backup created on this device yet.',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          FilledButton.icon(
            onPressed: _busy ? null : _exportBackup,
            icon: const Icon(Icons.backup_outlined),
            label: Text(_busy ? 'Working...' : 'Create encrypted backup'),
          ),
          const SizedBox(height: AppTokens.space12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restoreBackup,
            icon: const Icon(Icons.restore_outlined),
            label: const Text('Restore from encrypted backup'),
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: AppTokens.space16),
            SectionCard(child: Text(_statusMessage!)),
          ],
        ],
      ),
    );
  }
}
