import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;

import 'database_helper.dart';
import 'models.dart';
import 'reader_screen.dart';

/// Scanner screen.
///
/// Implemented: capture a photo with the camera (or pick from the
/// gallery), convert it to a one-page PDF (pdf package) in the app
/// documents folder and save it in the library as a scanned document.
/// Tapping a scanned entry opens the PDF in the reader.
///
/// Honest limitation: automatic edge detection/cropping, image
/// enhancement and OCR text extraction are NOT implemented (see README).
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, this.onDocumentSaved});

  /// Called after a scan is saved so the Library tab can refresh.
  final VoidCallback? onDocumentSaved;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final ImagePicker _picker = ImagePicker();

  List<PdfDocumentModel> _scanned = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadScanned();
  }

  Future<void> _loadScanned() async {
    final all = await _db.getAllDocuments();
    if (!mounted) return;
    setState(() {
      _scanned = all.where((d) => d.isScanned).toList();
      _loading = false;
    });
  }

  Future<void> _capture(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
    );
    if (picked == null) return; // user cancelled

    // Copy the captured/picked image into the app documents folder.
    final docsDir = await getApplicationDocumentsDirectory();
    final scanDir = Directory(p.join(docsDir.path, 'scans'));
    if (!await scanDir.exists()) {
      await scanDir.create(recursive: true);
    }
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final storedPath = p.join(scanDir.path, 'scan_$stamp.pdf');
    // Convert the captured image into a one-page PDF.
    final bytes = await File(picked.path).readAsBytes();
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (pw.Context context) => pw.Center(
          child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.contain),
        ),
      ),
    );
    await File(storedPath).writeAsBytes(await pdf.save());

    final now = DateTime.now();
    final title = 'Scan ${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';

    await _db.insertDocument(
      PdfDocumentModel(
        title: title,
        filePath: storedPath,
        tags: 'scanned',
        description: source == ImageSource.camera
            ? 'Captured with camera'
            : 'Picked from gallery',
        isScanned: true,
        totalPages: 1,
        lastPage: 1,
        progress: 1.0,
        createdAt: now.toIso8601String(),
      ),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved "$title" to library')),
    );
    widget.onDocumentSaved?.call();
    await _loadScanned();
  }

  Future<void> _openScanned(PdfDocumentModel doc) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReaderScreen(document: doc)),
    );
    await _loadScanned();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Document Scanner')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _capture(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Capture with Camera'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _capture(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Pick from Gallery'),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Captured pages are converted to PDF and saved to your '
                  'library. Crop/enhance/OCR are not included in '
                  'this version.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Scanned documents',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Expanded(child: _buildScannedList()),
        ],
      ),
    );
  }

  Widget _buildScannedList() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_scanned.isEmpty) {
      return const Center(
        child: Text('No scanned documents yet. Capture your first page.'),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.8,
      ),
      itemCount: _scanned.length,
      itemBuilder: (context, index) {
        final doc = _scanned[index];
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openScanned(doc),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: doc.filePath.toLowerCase().endsWith('.pdf')
                      ? const Center(
                          child: Icon(Icons.picture_as_pdf,
                              size: 56, color: Colors.teal))
                      : Image.file(
                          File(doc.filePath),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child:
                                  Icon(Icons.broken_image_outlined, size: 40),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    doc.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
