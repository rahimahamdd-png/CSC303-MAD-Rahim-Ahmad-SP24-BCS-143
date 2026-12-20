import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'database_helper.dart';
import 'notification_service.dart';

/// Settings screen:
///  * Light / dark theme toggle (persisted in preferences table)
///  * Reading background: white / sepia / dark (persisted)
///  * Reading reminder notifications (show now / daily / cancel)
///  * Export library metadata + history + bookmarks to CSV and
///    share it with share_plus. This is the implemented export path;
///    true PDF page-to-image rendering is documented as a
///    limitation in the README.
///  * Reading history list with clear-history action.
///  * About / student information.
class SettingsScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;

  const SettingsScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  String _readingBg = 'white';

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final bg = await _db.getPreference('reading_bg');
    if (!mounted) return;
    setState(() => _readingBg = bg ?? 'white');
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  String _csvEscape(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  /// Export documents, bookmarks and history to one CSV file and
  /// share it. Also proves the SQLite data can leave the app.
  Future<void> _exportCsv() async {
    final documents = await _db.getAllDocuments();
    final bookmarks = await _db.getAllBookmarks();
    final history = await _db.getHistory();

    final buffer = StringBuffer();
    buffer.writeln('SECTION,Documents');
    buffer.writeln(
      'id,title,file_path,tags,description,is_favorite,is_scanned,'
      'total_pages,last_page,progress_percent,created_at,last_opened_at',
    );
    for (final doc in documents) {
      buffer.writeln([
        doc.id ?? '',
        _csvEscape(doc.title),
        _csvEscape(doc.filePath),
        _csvEscape(doc.tags),
        _csvEscape(doc.description),
        doc.isFavorite ? 1 : 0,
        doc.isScanned ? 1 : 0,
        doc.totalPages,
        doc.lastPage,
        (doc.progress * 100).toStringAsFixed(1),
        doc.createdAt,
        doc.lastOpenedAt ?? '',
      ].join(','));
    }

    buffer.writeln();
    buffer.writeln('SECTION,Bookmarks');
    buffer.writeln('id,document_id,page,note,created_at');
    for (final bookmark in bookmarks) {
      buffer.writeln([
        bookmark.id ?? '',
        bookmark.documentId,
        bookmark.page,
        _csvEscape(bookmark.note),
        bookmark.createdAt,
      ].join(','));
    }

    buffer.writeln();
    buffer.writeln('SECTION,History');
    buffer.writeln('id,document_id,document_title,opened_at,last_page');
    for (final entry in history) {
      buffer.writeln([
        entry.id ?? '',
        entry.documentId,
        _csvEscape(entry.documentTitle),
        entry.openedAt,
        entry.lastPage,
      ].join(','));
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final exportPath = p.join(
      docsDir.path,
      'pdf_library_export_${DateTime.now().millisecondsSinceEpoch}.csv',
    );
    await File(exportPath).writeAsString(buffer.toString());

    await Share.shareXFiles(
      [XFile(exportPath)],
      text: 'PDF Reader library export (documents, bookmarks, history)',
    );
  }

  Future<void> _showHistory() async {
    final history = await _db.getHistory();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        if (history.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No reading history yet. Open a document first.'),
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text(
                'Reading history',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              trailing: TextButton(
                onPressed: () async {
                  await _db.clearHistory();
                  if (context.mounted) Navigator.pop(context);
                  _showMessage('History cleared');
                },
                child: const Text('Clear'),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: history.length,
                itemBuilder: (context, index) {
                  final entry = history[index];
                  return ListTile(
                    leading: const Icon(Icons.history),
                    title: Text(
                      entry.documentTitle.isEmpty
                          ? 'Document ${entry.documentId}'
                          : entry.documentTitle,
                    ),
                    subtitle: Text(
                      '${entry.openedAt.replaceFirst('T', ' ').split('.').first}'
                      '  •  last page ${entry.lastPage}',
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Appearance'),
          SwitchListTile(
            title: const Text('Dark theme'),
            subtitle: const Text('Switch between light and dark mode'),
            value: widget.isDarkMode,
            onChanged: widget.onThemeChanged,
          ),
          ListTile(
            title: const Text('Reading background'),
            subtitle: const Text('Background colour behind the PDF page'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                _bgChip('White', 'white'),
                _bgChip('Sepia', 'sepia'),
                _bgChip('Dark', 'dark'),
              ],
            ),
          ),
          const Divider(),
          const _SectionHeader('Reading reminders'),
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Show reading reminder now'),
            subtitle: const Text('Sends a local notification immediately'),
            onTap: () async {
              await NotificationService.instance.showReadingReminder();
              _showMessage('Reminder notification sent');
            },
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Schedule daily reading reminder'),
            subtitle: const Text('Repeats every day (periodicShow)'),
            onTap: () async {
              await NotificationService.instance.scheduleDailyReminder();
              _showMessage('Daily reminder scheduled');
            },
          ),
          ListTile(
            leading: const Icon(Icons.notifications_off_outlined),
            title: const Text('Cancel reminders'),
            onTap: () async {
              await NotificationService.instance.cancelReminders();
              _showMessage('Reminders cancelled');
            },
          ),
          const Divider(),
          const _SectionHeader('Data & export'),
          ListTile(
            leading: const Icon(Icons.table_view_outlined),
            title: const Text('Export library to CSV & share'),
            subtitle: const Text(
              'Documents, bookmarks and history in one CSV file',
            ),
            onTap: _exportCsv,
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Reading history'),
            subtitle: const Text('Recently opened documents'),
            onTap: _showHistory,
          ),
          const Divider(),
          const _SectionHeader('About'),
          const ListTile(
            leading: Icon(Icons.school_outlined),
            title: Text('Comprehensive PDF Reader & Utility Application'),
            subtitle: Text(
              'Rahim Ahmad (SP24-BCS-143)\n'
              'BSCS Semester 6th, Section A\n'
              'COMSATS University Vehari\n'
              'CSC303 Mobile Application Development - Lab Mid',
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _bgChip(String label, String value) {
    return ChoiceChip(
      label: Text(label),
      selected: _readingBg == value,
      onSelected: (_) async {
        setState(() => _readingBg = value);
        await _db.setPreference('reading_bg', value);
        _showMessage('Reading background: $label');
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
