import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import 'database_helper.dart';
import 'models.dart';

/// Reader screen.
///  * PDF documents: rendered with Syncfusion SfPdfViewer.file.
///    Next/previous, jump-to-page, zoom in/out, page display,
///    bookmarks, favorite, share, resume-from-last-page and
///    reading-progress saving are all wired to the controller/DB.
///    The image icon converts the current page to a PNG image
///    (printing package rasterizer), saves it in the app documents
///    folder and opens the share sheet (email apps included).
///  * Scanned documents are saved as PDFs and open in the PDF view;
///    older scanned image entries open full-screen with pinch zoom.
class ReaderScreen extends StatefulWidget {
  final PdfDocumentModel document;

  const ReaderScreen({super.key, required this.document});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final PdfViewerController _controller = PdfViewerController();
  final DatabaseHelper _db = DatabaseHelper.instance;

  int _currentPage = 1;
  int _totalPages = 0;
  bool _isFavorite = false;
  bool _currentPageBookmarked = false;
  Color _readingBackground = Colors.white;
  bool _resumed = false;
  bool _convertingPage = false;

  bool get _isPdf => widget.document.filePath.toLowerCase().endsWith('.pdf');

  @override
  void initState() {
    super.initState();
    _currentPage = widget.document.lastPage < 1 ? 1 : widget.document.lastPage;
    _totalPages = widget.document.totalPages;
    _isFavorite = widget.document.isFavorite;
    _loadReadingBackground();
    _recordOpen();
    _refreshBookmarkState();
  }

  Future<void> _loadReadingBackground() async {
    final value = await _db.getPreference('reading_bg');
    if (!mounted) return;
    setState(() {
      switch (value) {
        case 'sepia':
          _readingBackground = const Color(0xFFF4ECD8);
          break;
        case 'dark':
          _readingBackground = const Color(0xFF121212);
          break;
        default:
          _readingBackground = Colors.white;
      }
    });
  }

  Future<void> _recordOpen() async {
    final id = widget.document.id;
    if (id == null) return;
    await _db.addHistory(id, _currentPage);
    await _db.updateReadingProgress(
      id: id,
      lastPage: _currentPage,
      totalPages: _totalPages,
    );
  }

  Future<void> _saveProgress() async {
    final id = widget.document.id;
    if (id == null) return;
    await _db.updateReadingProgress(
      id: id,
      lastPage: _currentPage,
      totalPages: _totalPages,
    );
  }

  Future<void> _refreshBookmarkState() async {
    final id = widget.document.id;
    if (id == null) return;
    final marked = await _db.isBookmarked(id, _currentPage);
    if (!mounted) return;
    setState(() => _currentPageBookmarked = marked);
  }

  Future<void> _toggleBookmark() async {
    final id = widget.document.id;
    if (id == null) return;
    if (_currentPageBookmarked) {
      await _db.removeBookmark(id, _currentPage);
      _showMessage('Bookmark removed from page $_currentPage');
    } else {
      await _db.addBookmark(
        BookmarkModel(
          documentId: id,
          page: _currentPage,
          note: '',
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
      _showMessage('Bookmarked page $_currentPage');
    }
    await _refreshBookmarkState();
  }

  Future<void> _toggleFavorite() async {
    final id = widget.document.id;
    if (id == null) return;
    final newValue = !_isFavorite;
    await _db.setFavorite(id, newValue);
    if (!mounted) return;
    setState(() => _isFavorite = newValue);
    _showMessage(newValue ? 'Added to favorites' : 'Removed from favorites');
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _showJumpToPageDialog() async {
    final textController = TextEditingController();
    final page = await showDialog<int>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Jump to page'),
          content: TextField(
            controller: textController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Page number (1 - $_totalPages)',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = int.tryParse(textController.text.trim());
                Navigator.pop(context, value);
              },
              child: const Text('Go'),
            ),
          ],
        );
      },
    );
    if (page == null) return;
    if (_totalPages > 0 && (page < 1 || page > _totalPages)) {
      _showMessage('Page must be between 1 and $_totalPages');
      return;
    }
    _controller.jumpToPage(page);
  }

  Future<void> _showBookmarksSheet() async {
    final id = widget.document.id;
    if (id == null) return;
    final bookmarks = await _db.getBookmarks(id);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        if (bookmarks.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No bookmarks yet. Tap the bookmark icon '
                'while reading to add one.'),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          itemCount: bookmarks.length,
          itemBuilder: (context, index) {
            final bookmark = bookmarks[index];
            return ListTile(
              leading: const Icon(Icons.bookmark),
              title: Text('Page ${bookmark.page}'),
              subtitle: Text(bookmark.note.isEmpty
                  ? bookmark.createdAt.split('T').first
                  : bookmark.note),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (bookmark.id != null) {
                    await _db.deleteBookmarkById(bookmark.id!);
                  }
                  if (context.mounted) Navigator.pop(context);
                  await _refreshBookmarkState();
                  _showMessage('Bookmark deleted');
                },
              ),
              onTap: () {
                Navigator.pop(context);
                _controller.jumpToPage(bookmark.page);
              },
            );
          },
        );
      },
    );
  }

  Future<void> _shareFile() async {
    final file = File(widget.document.filePath);
    if (!await file.exists()) {
      _showMessage('File not found on device');
      return;
    }
    await Share.shareXFiles(
      [XFile(widget.document.filePath)],
      text: widget.document.title,
    );
  }

  /// Convert the current PDF page to a PNG image, save it under
  /// <app documents>/exports/ and share it (share sheet includes
  /// email apps, so this is also the email-export path).
  /// Uses Printing.raster from the printing package, which
  /// rasterizes the real PDF page (pages are 0-based there).
  Future<void> _convertCurrentPageToImage() async {
    if (!_isPdf || _convertingPage) return;
    final file = File(widget.document.filePath);
    if (!await file.exists()) {
      _showMessage('File not found on device');
      return;
    }
    setState(() => _convertingPage = true);
    try {
      final bytes = await file.readAsBytes();
      final raster = await Printing.raster(
        bytes,
        pages: [_currentPage - 1],
        dpi: 200,
      ).first;
      final pngBytes = await raster.toPng();

      final docsDir = await getApplicationDocumentsDirectory();
      final exportDir = Directory(p.join(docsDir.path, 'exports'));
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }
      final safeTitle = widget.document.title
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
          .replaceAll(RegExp(r'^_+|_+$'), '');
      final imagePath = p.join(
        exportDir.path,
        '${safeTitle.isEmpty ? 'document' : safeTitle}'
        '_page$_currentPage.png',
      );
      await File(imagePath).writeAsBytes(pngBytes);
      if (!mounted) return;
      _showMessage('Page $_currentPage saved as image');
      await Share.shareXFiles(
        [XFile(imagePath)],
        text: '${widget.document.title} - page $_currentPage (PNG)',
      );
    } catch (e) {
      _showMessage('Could not convert page to image: $e');
    } finally {
      if (mounted) setState(() => _convertingPage = false);
    }
  }

  void _zoomIn() {
    final next = (_controller.zoomLevel + 0.25).clamp(0.5, 4.0);
    _controller.zoomLevel = next.toDouble();
  }

  void _zoomOut() {
    final next = (_controller.zoomLevel - 0.25).clamp(0.5, 4.0);
    _controller.zoomLevel = next.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.document;
    final progressPercent = _totalPages > 0
        ? ((_currentPage / _totalPages) * 100).toStringAsFixed(0)
        : '0';

    return Scaffold(
      appBar: AppBar(
        title: Text(doc.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? Colors.red : null,
            ),
            tooltip: 'Favorite',
            onPressed: _toggleFavorite,
          ),
          if (_isPdf)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(_currentPageBookmarked
                  ? Icons.bookmark
                  : Icons.bookmark_border),
              tooltip: 'Bookmark this page',
              onPressed: _toggleBookmark,
            ),
          if (_isPdf)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.bookmarks_outlined),
              tooltip: 'All bookmarks',
              onPressed: _showBookmarksSheet,
            ),
          if (_isPdf)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: _convertingPage
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.image_outlined),
              tooltip: 'Convert page to image (PNG)',
              onPressed: _convertingPage ? null : _convertCurrentPageToImage,
            ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.share),
            tooltip: 'Share / email PDF file',
            onPressed: _shareFile,
          ),
        ],
      ),
      body: _isPdf ? _buildPdfView() : _buildScannedView(),
      bottomNavigationBar: !_isPdf
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      tooltip: 'Previous page',
                      onPressed: () => _controller.previousPage(),
                    ),
                    IconButton(
                      icon: const Icon(Icons.zoom_out),
                      tooltip: 'Zoom out',
                      onPressed: _zoomOut,
                    ),
                    TextButton(
                      onPressed: _showJumpToPageDialog,
                      child: Text(
                        'Page $_currentPage / $_totalPages  ($progressPercent%)',
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.zoom_in),
                      tooltip: 'Zoom in',
                      onPressed: _zoomIn,
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      tooltip: 'Next page',
                      onPressed: () => _controller.nextPage(),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildPdfView() {
    return Container(
      color: _readingBackground,
      child: SfPdfViewer.file(
        File(widget.document.filePath),
        controller: _controller,
        onDocumentLoaded: (PdfDocumentLoadedDetails details) {
          final count = details.document.pages.count;
          setState(() => _totalPages = count);
          // Resume from the last-read page saved in SQLite.
          if (!_resumed && widget.document.lastPage > 1) {
            _resumed = true;
            final target = widget.document.lastPage.clamp(1, count).toInt();
            _controller.jumpToPage(target);
          }
          _saveProgress();
        },
        onPageChanged: (PdfPageChangedDetails details) {
          setState(() => _currentPage = details.newPageNumber);
          _saveProgress();
          _refreshBookmarkState();
        },
      ),
    );
  }

  Widget _buildScannedView() {
    return Container(
      color: _readingBackground,
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 4.0,
        child: Center(
          child: Image.file(
            File(widget.document.filePath),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Scanned image file not found.'),
              );
            },
          ),
        ),
      ),
    );
  }
}
