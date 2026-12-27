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
import '../../core/widgets/journey_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/app_strings.dart';

/// Encrypted Medical Document Vault: scrollable chips, file-type badges, form sheets.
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
          content: Text('Add a person first before importing documents.'),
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
            content: Text('Unsupported file. Choose a PDF, JPG, JPEG, or PNG.'),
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
          const SnackBar(content: Text('File exceeds the 15 MB limit.')),
        );
      }
      return;
    }

    if (!mounted) return;
    final metadata = await _showMetadataSheet(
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
          const SnackBar(content: Text('Document saved securely on device.')),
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

  Future<_DocMetadata?> _showMetadataSheet({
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
    String? titleError;

    final saved = await showAppFormSheet<bool>(
      context,
      title: isEdit ? 'Edit document details' : 'Document details',
      subtitle: 'Encrypted locally inside your vault',
      primaryLabel: isEdit ? 'Update' : 'Save document',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: titleCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Title *',
              errorText: titleError,
            ),
            onChanged: (_) {
              if (titleError != null) setState(() => titleError = null);
            },
          ),
          if (!isEdit) ...[
            const SizedBox(height: AppTokens.space12),
            DropdownButtonFormField<String>(
              initialValue: personId,
              decoration: const InputDecoration(labelText: 'Person'),
              items: profiles
                  .map(
                    (p) => DropdownMenuItem(value: p.id, child: Text(p.name)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => personId = v);
              },
            ),
          ],
          const SizedBox(height: AppTokens.space12),
          DropdownButtonFormField<DocumentCategory>(
            initialValue: category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: DocumentCategory.values
                .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => category = v);
            },
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            controller: dateCtrl,
            decoration: const InputDecoration(
              labelText: 'Document date (YYYY-MM-DD)',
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
      onSubmit: (ctx, setState) => () {
        if (titleCtrl.text.trim().isEmpty) {
          setState(() => titleError = 'Please enter a document title.');
          return;
        }
        Navigator.of(ctx).pop(true);
      },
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
              appBar: AppTopBar(
                title: doc.title,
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
    final theme = Theme.of(context);

    final filteredDocs = (docsAsync.value ?? []).where((d) {
      if (_selectedPersonId != null && d.personId != _selectedPersonId) {
        return false;
      }
      if (_selectedCategory != null && d.category != _selectedCategory) {
        return false;
      }
      return true;
    }).toList();

    filteredDocs.sort((a, b) {
      final da = _sortByDocumentDate
          ? (a.documentDate ?? a.importedAt)
          : a.importedAt;
      final db = _sortByDocumentDate
          ? (b.documentDate ?? b.importedAt)
          : b.importedAt;
      return db.compareTo(da);
    });

    final hasDocs = filteredDocs.isNotEmpty;

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Documents',
        actions: [
          HelpIconButton(title: 'Documents', help: AppStrings.helpDocuments),
        ],
      ),
      floatingActionButton: hasDocs
          ? FloatingActionButton(
              tooltip: 'Import document',
              onPressed: _importing ? null : _importDocument,
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          // Horizontal scrollable category chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              AppTokens.screenPadding,
              AppTokens.space12,
              AppTokens.screenPadding,
              AppTokens.space8,
            ),
            child: Row(
              children: [
                AppFilterChip(
                  label: 'All',
                  selected: _selectedCategory == null,
                  onSelected: () => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: AppTokens.space8),
                ...DocumentCategory.values.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: AppTokens.space8),
                    child: AppFilterChip(
                      label: c.label,
                      selected: _selectedCategory == c,
                      onSelected: () => setState(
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

          // Clean metadata toolbar
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.screenPadding,
              vertical: AppTokens.space4,
            ),
            child: Row(
              children: [
                if (profiles.length > 1) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space12,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: _selectedPersonId,
                        isDense: true,
                        hint: const Text('All people'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('All people'),
                          ),
                          ...profiles.map(
                            (p) => DropdownMenuItem<String?>(
                              value: p.id,
                              child: Text(p.name),
                            ),
                          ),
                        ],
                        onChanged: (v) => setState(() => _selectedPersonId = v),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.space8),
                ],
                Expanded(
                  child: Text(
                    'Vault · ${AppFormatters.formatBytes(vaultBytes)}',
                    style: theme.textTheme.labelSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space12,
                      vertical: 6,
                    ),
                    side: BorderSide(color: theme.colorScheme.outline),
                  ),
                  onPressed: () => setState(
                    () => _sortByDocumentDate = !_sortByDocumentDate,
                  ),
                  icon: const Icon(Icons.sort, size: 18),
                  label: Text(
                    _sortByDocumentDate ? 'Doc date' : 'Import date',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: docsAsync.when(
              loading: () => const LoadingStateView(),
              error: (_, _) =>
                  const ErrorStateView(message: 'Could not load documents.'),
              data: (_) {
                if (!hasDocs) {
                  return EmptyState(
                    icon: Icons.folder_open_outlined,
                    title: 'No documents yet',
                    message:
                        '${AppStrings.helpDocuments.what}\n${AppStrings.helpDocuments.add}',
                    actionLabel: _importing
                        ? 'Importing...'
                        : 'Import document',
                    onAction: _importing ? null : _importDocument,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.screenPadding,
                    AppTokens.space8,
                    AppTokens.screenPadding,
                    96,
                  ),
                  itemCount: filteredDocs.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppTokens.cardGap),
                  itemBuilder: (ctx, i) {
                    final doc = filteredDocs[i];
                    final isDark = theme.brightness == Brightness.dark;
                    final pdfBg = isDark
                        ? AppTokens.emergencyRedContainerDark
                        : AppTokens.emergencyRedContainerLight;
                    return ListCard(
                      onTap: () => _previewDocument(doc),
                      child: Row(
                        children: [
                          IconBadge(
                            icon: doc.isPdf
                                ? Icons.picture_as_pdf_outlined
                                : Icons.image_outlined,
                            color: doc.isPdf
                                ? AppTokens.emergencyRed
                                : theme.colorScheme.primary,
                            backgroundColor: doc.isPdf
                                ? pdfBg
                                : theme.colorScheme.primaryContainer,
                          ),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doc.title,
                                  style: theme.textTheme.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${doc.category.label} · ${profileMap[doc.personId] ?? 'Unknown'}',
                                  style: theme.textTheme.labelSmall,
                                ),
                                Text(
                                  '${AppFormatters.formatBytes(doc.sizeBytes)} · Doc ${AppFormatters.formatIsoDate(doc.documentDate, fallback: 'Undated')}',
                                  style: theme.textTheme.labelSmall,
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
                                final updated = await _showMetadataSheet(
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
                                      'This encrypted file will be permanently removed.',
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
                                child: Text('Edit details'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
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
