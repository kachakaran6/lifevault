import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_failure.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';

/// Encrypted Medical Document Vault (PRD §Medical document vault).
class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key, this.initialPersonId});

  final String? initialPersonId;

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  String? _selectedPersonId;
  DocumentCategory? _selectedCategory;
  bool _sortByDocumentDate = true;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _selectedPersonId = widget.initialPersonId;
  }

  Future<void> _importDocument() async {
    final profiles = ref.read(profilesProvider).value ?? [];
    if (profiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a person profile before importing documents.'),
        ),
      );
      return;
    }

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: AppConfig.supportedDocumentExtensions.toList(),
    );
    if (result.isEmpty) return;
    final picked = result.first;
    final ext = AppFormatters.fileExtension(picked.name);
    final mime = AppFormatters.mimeTypeForExtension(ext);
    if (mime == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unsupported file type. Choose a PDF, JPG, JPEG, or PNG file.',
            ),
          ),
        );
      }
      return;
    }
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not read the selected file.')),
        );
      }
      return;
    }
    if (bytes.length > AppConfig.maxDocumentBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'File exceeds the 15 MB limit. Choose a smaller file.',
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) return;
    final metadata = await _showMetadataDialog(
      profiles: profiles,
      initialTitle: picked.name.replaceAll(RegExp(r'\.[^.]+$'), ''),
      initialPersonId: _selectedPersonId ?? profiles.first.id,
    );
    if (metadata == null) return;

    setState(() => _importing = true);
    try {
      await ref
          .read(repositoryProvider)
          .importDocument(
            personId: metadata.personId,
            title: metadata.title,
            category: metadata.category,
            fileBytes: Uint8List.fromList(bytes),
            mimeType: mime,
            fileExtension: ext,
            documentDate: metadata.documentDate,
            notes: metadata.notes,
          );
      ref.read(dataRevisionProvider.notifier).bump();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document encrypted and saved locally.'),
          ),
        );
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Import failed. Existing records were not modified.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<_DocMetadata?> _showMetadataDialog({
    required List<PersonProfile> profiles,
    required String initialTitle,
    required String initialPersonId,
    DocumentCategory initialCategory = DocumentCategory.reports,
    String? initialDocDate,
    String? initialNotes,
    bool isEdit = false,
  }) async {
    final titleCtrl = TextEditingController(text: initialTitle);
    final dateCtrl = TextEditingController(text: initialDocDate ?? '');
    final notesCtrl = TextEditingController(text: initialNotes ?? '');
    var personId = initialPersonId;
    var category = initialCategory;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(isEdit ? 'Edit document details' : 'Document details'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title *'),
                ),
                const SizedBox(height: AppTokens.space12),
                if (!isEdit)
                  DropdownButtonFormField<String>(
                    initialValue: personId,
                    decoration: const InputDecoration(labelText: 'Person'),
                    items: profiles
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(p.name),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => personId = v);
                    },
                  ),
                const SizedBox(height: AppTokens.space12),
                DropdownButtonFormField<DocumentCategory>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: DocumentCategory.values
                      .map(
                        (c) => DropdownMenuItem(value: c, child: Text(c.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => category = v);
                  },
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Document date (YYYY-MM-DD, optional)',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(true);
              },
              child: Text(isEdit ? 'Update' : 'Encrypt & save'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return null;
    return _DocMetadata(
      title: titleCtrl.text.trim(),
      personId: personId,
      category: category,
      documentDate: dateCtrl.text.trim().isEmpty ? null : dateCtrl.text.trim(),
      notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
    );
  }

  Future<void> _previewDocument(VaultDocument doc) async {
    try {
      final vault = ref.read(encryptedFileVaultProvider);
      if (doc.isImage) {
        final bytes = await vault.readDecrypted(
          documentId: doc.id,
          blobId: doc.blobId,
        );
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (ctx) => Dialog.fullscreen(
            child: Scaffold(
              appBar: AppBar(
                title: Text(doc.title),
                actions: [
                  IconButton(
                    tooltip: 'Export / share',
                    icon: const Icon(Icons.share_outlined),
                    onPressed: () => _exportDocument(doc),
                  ),
                ],
              ),
              body: InteractiveViewer(
                child: Center(child: Image.memory(bytes)),
              ),
            ),
          ),
        );
      } else {
        // Export temporarily to cache for OS PDF viewer handoff (with explicit confirmation).
        final exportFile = await vault.writeTemporaryExportFile(
          documentId: doc.id,
          blobId: doc.blobId,
          suggestedFileName: '${doc.title}.${doc.fileExtension}',
        );
        if (!mounted) return;
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(exportFile.path, mimeType: doc.mimeType)],
            subject: doc.title,
          ),
        );
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _exportDocument(VaultDocument doc) async {
    final vault = ref.read(encryptedFileVaultProvider);
    try {
      final exportFile = await vault.writeTemporaryExportFile(
        documentId: doc.id,
        blobId: doc.blobId,
        suggestedFileName: '${doc.title}.${doc.fileExtension}',
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(exportFile.path, mimeType: doc.mimeType)],
          subject: doc.title,
        ),
      );
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final docsAsync = ref.watch(documentsProvider);
    final profiles = ref.watch(profilesProvider).value ?? [];
    final profileMap = {for (final p in profiles) p.id: p.name};
    final vaultBytes = ref.watch(vaultStorageBytesProvider).value ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Documents'),
        actions: [
          IconButton(
            tooltip: _sortByDocumentDate
                ? 'Sorted by document date'
                : 'Sorted by import date',
            onPressed: () =>
                setState(() => _sortByDocumentDate = !_sortByDocumentDate),
            icon: const Icon(Icons.sort),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importing ? null : _importDocument,
        icon: Icon(
          _importing ? Icons.hourglass_top : Icons.upload_file_outlined,
        ),
        label: Text(_importing ? 'Encrypting...' : 'Import file'),
      ),
      body: Column(
        children: [
          // Filter bar
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.gutter,
              vertical: AppTokens.space12,
            ),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: AppTokens.space8),
                ...DocumentCategory.values.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: AppTokens.space8),
                    child: FilterChip(
                      label: Text(c.label),
                      selected: _selectedCategory == c,
                      onSelected: (_) => setState(
                        () => _selectedCategory = _selectedCategory == c
                            ? null
                            : c,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.gutter),
            child: Row(
              children: [
                Icon(
                  Icons.enhanced_encryption_outlined,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: AppTokens.space4),
                Text(
                  'Encrypted vault: ${AppFormatters.formatBytes(vaultBytes)}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const Spacer(),
                Text(
                  _sortByDocumentDate ? 'By doc date' : 'By import date',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          Expanded(
            child: docsAsync.when(
              loading: () => const LoadingStateView(),
              error: (_, _) => const ErrorStateView(
                message: 'Could not load encrypted documents.',
              ),
              data: (allDocs) {
                var docs = allDocs.where((d) {
                  if (_selectedPersonId != null &&
                      d.personId != _selectedPersonId) {
                    return false;
                  }
                  if (_selectedCategory != null &&
                      d.category != _selectedCategory) {
                    return false;
                  }
                  return true;
                }).toList();

                docs.sort((a, b) {
                  final da = _sortByDocumentDate
                      ? (a.documentDate ?? a.importedAt)
                      : a.importedAt;
                  final db = _sortByDocumentDate
                      ? (b.documentDate ?? b.importedAt)
                      : b.importedAt;
                  return db.compareTo(da);
                });

                if (docs.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.folder_open_outlined,
                    title: 'No documents here yet',
                    message:
                        'Import PDF, JPG, JPEG, or PNG medical reports. Files are '
                        'encrypted on this device and stay available offline.',
                    actionLabel: 'Import document',
                    onAction: _importDocument,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.gutter,
                    AppTokens.space8,
                    AppTokens.gutter,
                    96,
                  ),
                  itemCount: docs.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppTokens.space12),
                  itemBuilder: (ctx, i) {
                    final doc = docs[i];
                    return SectionCard(
                      onTap: () => _previewDocument(doc),
                      child: Row(
                        children: [
                          Icon(
                            doc.isPdf
                                ? Icons.picture_as_pdf_outlined
                                : Icons.image_outlined,
                            size: 32,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doc.title,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    doc.category.label,
                                    profileMap[doc.personId] ??
                                        'Unknown person',
                                    AppFormatters.formatBytes(doc.sizeBytes),
                                  ].join(' • '),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                Text(
                                  'Doc: ${AppFormatters.formatIsoDate(doc.documentDate, fallback: 'Not dated')} • '
                                  'Imported: ${AppFormatters.formatIsoDate(doc.importedAt)}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'preview') {
                                await _previewDocument(doc);
                              } else if (value == 'export') {
                                await _exportDocument(doc);
                              } else if (value == 'edit') {
                                final updated = await _showMetadataDialog(
                                  profiles: profiles,
                                  initialTitle: doc.title,
                                  initialPersonId: doc.personId,
                                  initialCategory: doc.category,
                                  initialDocDate: doc.documentDate,
                                  initialNotes: doc.notes,
                                  isEdit: true,
                                );
                                if (updated != null) {
                                  await ref
                                      .read(repositoryProvider)
                                      .updateDocumentMetadata(
                                        VaultDocument(
                                          id: doc.id,
                                          personId: doc.personId,
                                          title: updated.title,
                                          category: updated.category,
                                          blobId: doc.blobId,
                                          mimeType: doc.mimeType,
                                          fileExtension: doc.fileExtension,
                                          sizeBytes: doc.sizeBytes,
                                          documentDate: updated.documentDate,
                                          importedAt: doc.importedAt,
                                          notes: updated.notes,
                                          updatedAt: DateTime.now()
                                              .toUtc()
                                              .toIso8601String(),
                                        ),
                                      );
                                  ref
                                      .read(dataRevisionProvider.notifier)
                                      .bump();
                                }
                              } else if (value == 'delete') {
                                final ok = await showConfirmDestructiveDialog(
                                  context,
                                  title: 'Delete ${doc.title}?',
                                  message:
                                      'The encrypted file will be permanently deleted from this device.',
                                );
                                if (ok) {
                                  await ref
                                      .read(repositoryProvider)
                                      .deleteDocument(doc);
                                  ref
                                      .read(dataRevisionProvider.notifier)
                                      .bump();
                                }
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'preview',
                                child: Text('Preview / open'),
                              ),
                              PopupMenuItem(
                                value: 'export',
                                child: Text('Export / share'),
                              ),
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Rename / recategorise'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete permanently'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DocMetadata {
  const _DocMetadata({
    required this.title,
    required this.personId,
    required this.category,
    this.documentDate,
    this.notes,
  });

  final String title;
  final String personId;
  final DocumentCategory category;
  final String? documentDate;
  final String? notes;
}
