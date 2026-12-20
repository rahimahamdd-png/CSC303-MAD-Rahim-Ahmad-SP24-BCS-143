import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'database_helper.dart';
import 'models.dart';
import 'reader_screen.dart';

enum LibraryFilter { all, favorites, recent, scanned }

/// Library screen: import PDFs, search by title/tags, filter
/// (All / Favorites / Recent / Scanned), grid-list toggle,
/// rename/edit metadata, delete, favorite, share, progress.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => LibraryScreenState();
}

class LibraryScreenState extends State<LibraryScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final TextEditingController _searchController = TextEditingController();

  List<PdfDocumentModel> _documents = [];
  bool _loading = true;
  bool _isGrid = false;
  LibraryFilter _filter = LibraryFilter.all;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Reload from SQLite (called after a scan is saved).
  Future<void> refresh() => _loadDocuments();

  Future<void> _loadDocuments() async {
    setState(() => _loading = true);
    List<PdfDocumentModel> docs;
    if (_searchQuery.trim().isNotEmpty) {
      docs = await _db.searchDocuments(_searchQuery);
    } else {
      switch (_filter) {
        case LibraryFilter.favorites:
          docs = await _db.getFavorites();
          break;
        case LibraryFilter.recent:
          docs = await _db.getRecentDocuments();
          break;
        case LibraryFilter.scanned:
          final all = await _db.getAllDocuments();
          docs = all.where((d) => d.isScanned).toList();
          break;
        case LibraryFilter.all:
          docs = await _db.getAllDocuments();
          break;
      }
    }
    if (!mounted) return;
    setState(() {
      _documents = docs;
      _loading = false;
    });
  }

  Future<void> _importPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result == null || result.files.single.path == null) return;

    final pickedPath = result.files.single.path!;
    final originalName = result.files.single.name;

    // Copy the picked file into the app documents directory so the
    // library keeps working even if the original file is moved.
    final docsDir = await getApplicationDocumentsDirectory();
    final libraryDir = Directory(p.join(docsDir.path, 'library'));
    if (!await libraryDir.exists()) {
      await libraryDir.create(recursive: true);
    }
    final storedName =
        '${DateTime.now().millisecondsSinceEpoch}_$originalName';
    final storedPath = p.join(libraryDir.path, storedName);
    await File(pickedPath).copy(storedPath);

    final title = p.basenameWithoutExtension(originalName);
    await _db.insertDocument(
      PdfDocumentModel(
        title: title,
        filePath: storedPath,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    _showMessage('Imported "$title"');
    await _loadDocuments();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openDocument(PdfDocumentModel doc) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReaderScreen(document: doc)),
    );
    // Refresh so progress / recent order / favorites update.
    await _loadDocuments();
  }

  Future<void> _toggleFavorite(PdfDocumentModel doc) async {
    if (doc.id == null) return;
    await _db.setFavorite(doc.id!, !doc.isFavorite);
    await _loadDocuments();
  }

  Future<void> _editMetadata(PdfDocumentModel doc) async {
    final titleController = TextEditingController(text: doc.title);
    final tagsController = TextEditingController(text: doc.tags);
    final descController = TextEditingController(text: doc.description);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit document'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                TextField(
                  controller: tagsController,
                  decoration: const InputDecoration(
                    labelText: 'Tags (comma separated)',
                  ),
                ),
                TextField(
                  controller: descController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (saved != true) return;
    final newTitle = titleController.text.trim();
    if (newTitle.isEmpty) {
      _showMessage('Title cannot be empty');
      return;
    }
    await _db.updateDocument(
      doc.copyWith(
        title: newTitle,
        tags: tagsController.text.trim(),
        description: descController.text.trim(),
      ),
    );
    _showMessage('Document updated');
    await _loadDocuments();
  }

  Future<void> _deleteDocument(PdfDocumentModel doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete document?'),
          content: Text(
            '"${doc.title}" will be removed from the library and '
            'its file will be deleted from the app folder.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || doc.id == null) return;

    await _db.deleteDocument(doc.id!);
    final file = File(doc.filePath);
    if (await file.exists()) {
      await file.delete();
    }
    _showMessage('Deleted "${doc.title}"');
    await _loadDocuments();
  }

  Future<void> _shareDocument(PdfDocumentModel doc) async {
    final file = File(doc.filePath);
    if (!await file.exists()) {
      _showMessage('File not found on device');
      return;
    }
    await Share.shareXFiles([XFile(doc.filePath)], text: doc.title);
  }

  String _subtitleFor(PdfDocumentModel doc) {
    final parts = <String>[];
    if (doc.isScanned) parts.add('Scanned document');
    if (doc.totalPages > 0) {
      parts.add('${doc.totalPages} pages');
      parts.add('Page ${doc.lastPage}');
      parts.add('${(doc.progress * 100).toStringAsFixed(0)}% read');
    }
    if (doc.tags.isNotEmpty) parts.add(doc.tags);
    if (doc.lastOpenedAt != null) {
      parts.add('Opened ${doc.lastOpenedAt!.split('T').first}');
    }
    return parts.isEmpty ? 'Not opened yet' : parts.join('  •  ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Library'),
        actions: [
          IconButton(
            icon: Icon(_isGrid ? Icons.view_list : Icons.grid_view),
            tooltip: _isGrid ? 'List view' : 'Grid view',
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importPdf,
        icon: const Icon(Icons.file_upload_outlined),
        label: const Text('Import PDF'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by title or tags...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                          _loadDocuments();
                        },
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
                _loadDocuments();
              },
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                _filterChip('All', LibraryFilter.all),
                _filterChip('Favorites', LibraryFilter.favorites),
                _filterChip('Recent', LibraryFilter.recent),
                _filterChip('Scanned', LibraryFilter.scanned),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _filterChip(String label, LibraryFilter filter) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _filter == filter,
        onSelected: (_) {
          setState(() => _filter = filter);
          _loadDocuments();
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_documents.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _searchQuery.isNotEmpty
                ? 'No documents match "$_searchQuery".'
                : 'No documents here yet.\nTap "Import PDF" to add one, '
                    'or use the Scanner tab.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadDocuments,
      child: _isGrid ? _buildGrid() : _buildList(),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      itemCount: _documents.length,
      itemBuilder: (context, index) {
        final doc = _documents[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: ListTile(
            leading: Icon(
              doc.isScanned ? Icons.document_scanner : Icons.picture_as_pdf,
              size: 36,
              color: doc.isScanned ? Colors.teal : Colors.redAccent,
            ),
            title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_subtitleFor(doc)),
                if (doc.totalPages > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: LinearProgressIndicator(value: doc.progress),
                  ),
              ],
            ),
            trailing: _docActions(doc),
            onTap: () => _openDocument(doc),
          ),
        );
      },
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.85,
      ),
      itemCount: _documents.length,
      itemBuilder: (context, index) {
        final doc = _documents[index];
        return Card(
          child: InkWell(
            onTap: () => _openDocument(doc),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(
                        doc.isScanned
                            ? Icons.document_scanner
                            : Icons.picture_as_pdf,
                        size: 40,
                        color: doc.isScanned ? Colors.teal : Colors.redAccent,
                      ),
                      _docActions(doc),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    doc.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _subtitleFor(doc),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  const Spacer(),
                  if (doc.totalPages > 0)
                    LinearProgressIndicator(value: doc.progress),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _docActions(PdfDocumentModel doc) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(
            doc.isFavorite ? Icons.favorite : Icons.favorite_border,
            color: doc.isFavorite ? Colors.red : null,
          ),
          tooltip: 'Favorite',
          onPressed: () => _toggleFavorite(doc),
        ),
        PopupMenuButton<String>(
          onSelected: (value) {
            switch (value) {
              case 'edit':
                _editMetadata(doc);
                break;
              case 'share':
                _shareDocument(doc);
                break;
              case 'delete':
                _deleteDocument(doc);
                break;
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Rename / Edit')),
            PopupMenuItem(value: 'share', child: Text('Share file')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ],
    );
  }
}
