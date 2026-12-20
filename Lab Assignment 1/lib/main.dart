import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database_helper.dart';
import 'models.dart';

/// CSC303 Lab Assignment 1 — SQLite CRUD App
/// Student: Rahim Ahmad (SP24-BCS-143)
/// Add, view, edit, update and delete records (image, name, email, age)
/// stored locally in SQLite, so data remains after the app is closed.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RecordsApp());
}

const Color kPrimary = Color(0xFF0F766E); // Teal
const Color kAccent = Color(0xFF2563EB); // Blue
const Color kBackground = Color(0xFFF2F7F7);

class RecordsApp extends StatelessWidget {
  const RecordsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SQLite CRUD — Rahim Ahmad',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
        scaffoldBackgroundColor: kBackground,
        appBarTheme: const AppBarTheme(
          backgroundColor: kPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFD7E3E3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kPrimary, width: 1.6),
          ),
        ),
      ),
      home: const RecordsListScreen(),
    );
  }
}

// ---------------------------------------------------------------------------
// Records list (READ + search + delete)
// ---------------------------------------------------------------------------
class RecordsListScreen extends StatefulWidget {
  const RecordsListScreen({super.key});

  @override
  State<RecordsListScreen> createState() => _RecordsListScreenState();
}

class _RecordsListScreenState extends State<RecordsListScreen> {
  List<PersonRecord> _records = <PersonRecord>[];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  Future<void> _loadRecords() async {
    final List<PersonRecord> data =
        await DatabaseHelper.instance.getRecords(query: _query);
    if (!mounted) return;
    setState(() {
      _records = data;
      _loading = false;
    });
  }

  Future<void> _openForm({PersonRecord? record}) async {
    final bool? saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => RecordFormScreen(record: record),
      ),
    );
    if (saved == true) {
      await _loadRecords();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(record == null
              ? 'Record added successfully'
              : 'Record updated successfully'),
          backgroundColor: kPrimary,
        ),
      );
    }
  }

  Future<void> _confirmDelete(PersonRecord record) async {
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 36),
        title: const Text('Delete Record?'),
        content: Text(
            'Are you sure you want to delete "${record.name}"?\nThis action cannot be undone.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes == true && record.id != null) {
      await DatabaseHelper.instance.deleteRecord(record.id!);
      await _loadRecords();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Record deleted'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('SQLite CRUD App',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text('Rahim Ahmad • SP24-BCS-143',
                style: TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kAccent,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Record'),
      ),
      body: Column(
        children: <Widget>[
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: <Color>[kPrimary, kAccent]),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${_records.length} record(s) saved in SQLite',
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (String value) {
                    _query = value;
                    _loadRecords();
                  },
                  decoration: const InputDecoration(
                    hintText: 'Search by name or email...',
                    prefixIcon: Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _records.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                        itemCount: _records.length,
                        itemBuilder: (BuildContext context, int index) {
                          return _buildRecordCard(_records[index]);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.folder_open_outlined,
                size: 84, color: kPrimary.withOpacity(0.45)),
            const SizedBox(height: 16),
            const Text('No records yet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'Tap "Add Record" to insert your first record.\nIt will stay saved in SQLite even after closing the app.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordCard(PersonRecord record) {
    final bool hasImage = record.imagePath != null &&
        record.imagePath!.isNotEmpty &&
        File(record.imagePath!).existsSync();
    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              radius: 32,
              backgroundColor: kPrimary.withOpacity(0.12),
              backgroundImage:
                  hasImage ? FileImage(File(record.imagePath!)) : null,
              child: hasImage
                  ? null
                  : Text(
                      record.name.isEmpty
                          ? '?'
                          : record.name[0].toUpperCase(),
                      style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: kPrimary),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(record.name,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 3),
                  Row(
                    children: <Widget>[
                      const Icon(Icons.email_outlined,
                          size: 15, color: Colors.black45),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(record.email,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.black54)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: <Widget>[
                      const Icon(Icons.cake_outlined,
                          size: 15, color: Colors.black45),
                      const SizedBox(width: 4),
                      Text('Age: ${record.age} years',
                          style: const TextStyle(color: Colors.black54)),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              children: <Widget>[
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined, color: kAccent),
                  onPressed: () => _openForm(record: record),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _confirmDelete(record),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add / Edit form (CREATE + UPDATE)
// ---------------------------------------------------------------------------
class RecordFormScreen extends StatefulWidget {
  final PersonRecord? record; // null = Add, otherwise Edit/Update.
  const RecordFormScreen({super.key, this.record});

  @override
  State<RecordFormScreen> createState() => _RecordFormScreenState();
}

class _RecordFormScreenState extends State<RecordFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _ageCtrl = TextEditingController();
  String? _imagePath;
  bool _saving = false;

  bool get _isEdit => widget.record != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _nameCtrl.text = widget.record!.name;
      _emailCtrl.text = widget.record!.email;
      _ageCtrl.text = widget.record!.age.toString();
      _imagePath = widget.record!.imagePath;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 80,
    );
    if (picked != null) {
      // Copy into app documents storage so the image survives
      // picker-cache cleanup; the stored path goes into SQLite.
      final Directory docs = await getApplicationDocumentsDirectory();
      final Directory dir = Directory(p.join(docs.path, 'record_images'));
      if (!await dir.exists()) await dir.create(recursive: true);
      final String stored = p.join(dir.path,
          '${DateTime.now().millisecondsSinceEpoch}_${picked.name}');
      await File(picked.path).copy(stored);
      if (!mounted) return;
      setState(() => _imagePath = stored);
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            if (_imagePath != null)
              ListTile(
                leading: const Icon(Icons.image_not_supported_outlined,
                    color: Colors.red),
                title: const Text('Remove Image',
                    style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _imagePath = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final PersonRecord record = PersonRecord(
      id: widget.record?.id,
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      age: int.parse(_ageCtrl.text.trim()),
      imagePath: _imagePath,
    );
    if (_isEdit) {
      await DatabaseHelper.instance.updateRecord(record); // UPDATE
    } else {
      await DatabaseHelper.instance.insertRecord(record); // CREATE (Add)
    }
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final bool hasImage =
        _imagePath != null && File(_imagePath!).existsSync();
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Record' : 'Add Record',
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Stack(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 58,
                      backgroundColor: kPrimary.withOpacity(0.12),
                      backgroundImage:
                          hasImage ? FileImage(File(_imagePath!)) : null,
                      child: hasImage
                          ? null
                          : const Icon(Icons.person_outline,
                              size: 56, color: kPrimary),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: FloatingActionButton.small(
                        heroTag: 'pickImage',
                        backgroundColor: kAccent,
                        foregroundColor: Colors.white,
                        onPressed: _showImageSourceSheet,
                        child: const Icon(Icons.camera_alt),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text('Tap camera to add image (gallery / camera)',
                    style: TextStyle(color: Colors.black54, fontSize: 13)),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full Name *',
                  hintText: 'e.g. Rahim Ahmad',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Name is required';
                  }
                  if (value.trim().length < 3) {
                    return 'Name must be at least 3 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email *',
                  hintText: 'e.g. rahim@example.com',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Email is required';
                  }
                  final RegExp emailRegex =
                      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                  if (!emailRegex.hasMatch(value.trim())) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Age *',
                  hintText: 'e.g. 22',
                  prefixIcon: Icon(Icons.cake_outlined),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Age is required';
                  }
                  final int? age = int.tryParse(value.trim());
                  if (age == null) return 'Age must be a number';
                  if (age < 1 || age > 120) {
                    return 'Age must be between 1 and 120';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _isEdit ? kAccent : kPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _saving ? null : _save,
                icon: Icon(_isEdit ? Icons.update : Icons.add),
                label: Text(
                  _saving
                      ? 'Saving...'
                      : (_isEdit ? 'Update Record' : 'Add Record'),
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
