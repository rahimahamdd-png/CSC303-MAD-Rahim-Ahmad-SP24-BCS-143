import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'database_helper.dart';
import 'sync_service.dart';

// ============================================================
// Rahim Ahmad — SP24-BCS-143
// BSCS Semester 6th, Section A
// COMSATS University Vehari Campus
// CSC303 Mobile Application Development — Assignment 4
// Student Record Management System
// Local SQLite first + Supabase cloud sync (table: students)
// ============================================================

// TODO (Rahim): Paste YOUR OWN Supabase project values here.
// Supabase Dashboard -> your project -> Settings -> API
//   SUPABASE_URL      = "Project URL"
//   SUPABASE_ANON_KEY = "anon public" key
// The app works fully offline with SQLite even before you add keys;
// cloud sync starts working as soon as real keys are pasted here.
const String supabaseUrl = 'YOUR_SUPABASE_URL';
const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';

bool get _isConfigured =>
    !supabaseUrl.contains('YOUR_') && !supabaseAnonKey.contains('YOUR_');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_isConfigured) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(const Assignment4App());
}

class Assignment4App extends StatelessWidget {
  const Assignment4App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Record Management System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const StudentListScreen(),
    );
  }
}

Color syncStatusColor(String status) {
  switch (status) {
    case 'synced':
      return Colors.green;
    case 'syncing':
      return Colors.blue;
    case 'failed':
      return Colors.red;
    default:
      return Colors.orange; // pending
  }
}

String syncStatusLabel(String status) {
  switch (status) {
    case 'synced':
      return 'Synced';
    case 'syncing':
      return 'Syncing';
    case 'failed':
      return 'Failed';
    default:
      return 'Pending';
  }
}

Widget syncChip(String status) {
  final color = syncStatusColor(status);
  return Chip(
    label: Text(
      syncStatusLabel(status),
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
    ),
    backgroundColor: color.withValues(alpha: 0.12),
    side: BorderSide(color: color.withValues(alpha: 0.4)),
    visualDensity: VisualDensity.compact,
  );
}

// ------------------------- Student list / search -------------------------

class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  late final SyncService _syncService;
  final TextEditingController _searchController = TextEditingController();

  List<Student> _students = [];
  bool _loading = true;
  int _pendingCount = 0;
  int _failedCount = 0;
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _syncService = SyncService(isConfigured: _isConfigured);
    _syncService.addListener(_onSyncChanged);
    _loadStudents();
    // Automatic background sync: on app start + when internet returns.
    _syncService.startAutoSync();
  }

  void _onSyncChanged() {
    if (mounted) {
      _loadStudents(showSpinner: false);
    }
  }

  @override
  void dispose() {
    _syncService.removeListener(_onSyncChanged);
    _syncService.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStudents({bool showSpinner = true}) async {
    if (showSpinner && mounted) setState(() => _loading = true);
    final students = await _db.getStudents(query: _searchController.text);
    final pending = await _db.countByStatus('pending');
    final failed = await _db.countByStatus('failed');
    final total = await _db.countVisible();
    if (!mounted) return;
    setState(() {
      _students = students;
      _pendingCount = pending;
      _failedCount = failed;
      _totalCount = total;
      _loading = false;
    });
  }

  Future<void> _manualSync() async {
    final ok = await _syncService.syncPending();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_syncService.message),
        backgroundColor:
            ok ? Colors.green.shade700 : Colors.orange.shade800,
        behavior: SnackBarBehavior.floating,
      ),
    );
    await _loadStudents(showSpinner: false);
  }

  Future<void> _openForm({Student? student}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => StudentFormScreen(student: student),
      ),
    );
    if (saved == true) {
      await _loadStudents(showSpinner: false);
      // Try to sync the new/edited record right away (no-op offline).
      _syncService.syncPending();
    }
  }

  Future<void> _confirmDelete(Student student) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Student'),
        content: Text(
          'Delete ${student.name} (${student.rollNumber})?\n'
          'The record is removed from this device and from Supabase '
          'on the next sync.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _db.softDeleteStudent(student.id);
      await _loadStudents(showSpinner: false);
      _syncService.syncPending();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${student.name} deleted.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// Shown while the Supabase placeholders are unchanged, so it is
  /// always clear that records are local-only and honestly Pending —
  /// nothing has reached the cloud yet.
  Widget _localModeBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.amber.shade200,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade700),
      ),
      child: const Row(
        children: [
          Icon(Icons.offline_bolt, color: Colors.black87, size: 24),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Local / offline mode — Supabase keys not added yet. '
              'Records save in SQLite on this device and stay Pending '
              'until you paste your Supabase URL + anon key in '
              'lib/main.dart.',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _syncStatusCard() {
    final state = _syncService.state;
    IconData icon;
    Color color;
    switch (state) {
      case SyncState.syncing:
        icon = Icons.sync;
        color = Colors.blue;
        break;
      case SyncState.synced:
        icon = Icons.cloud_done;
        color = Colors.green;
        break;
      case SyncState.failed:
        icon = Icons.cloud_off;
        color = Colors.red;
        break;
      case SyncState.offline:
        icon = Icons.wifi_off;
        color = Colors.orange;
        break;
      case SyncState.notConfigured:
        icon = Icons.settings;
        color = Colors.grey;
        break;
      case SyncState.idle:
        icon = Icons.cloud_upload;
        color = Colors.orange;
        break;
    }
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: ListTile(
        leading: Icon(icon, color: color, size: 30),
        title: const Text(
          'Cloud Sync',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${_syncService.stateLabel}\n'
          '${_syncService.message}\n'
          'Pending $_pendingCount  •  Failed $_failedCount  •  '
          'Total $_totalCount',
        ),
        trailing: IconButton(
          icon: const Icon(Icons.sync),
          tooltip: 'Sync now',
          onPressed: state == SyncState.syncing ? null : _manualSync,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Records'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Sync now',
            onPressed: _manualSync,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add),
        label: const Text('Add Student'),
      ),
      body: Column(
        children: [
          if (!_isConfigured) _localModeBanner(),
          _syncStatusCard(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name, roll no, reg no, department...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadStudents(showSpinner: false);
                        },
                      ),
              ),
              onChanged: (_) => _loadStudents(showSpinner: false),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Rahim Ahmad — SP24-BCS-143 • CSC303 Assignment 4',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _students.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No student records yet.\n'
                            'Tap "Add Student" to add the first record.\n'
                            'Records are saved locally first and sync to '
                            'Supabase when internet is available.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black54),
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => _loadStudents(showSpinner: false),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: _students.length,
                          itemBuilder: (context, index) {
                            final student = _students[index];
                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.indigo,
                                  child: Text(
                                    student.name.isNotEmpty
                                        ? student.name[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                                title: Text(
                                  student.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  'Roll No: ${student.rollNumber}\n'
                                  'Reg No: ${student.registrationNumber}\n'
                                  '${student.department} • Semester ${student.semester}\n'
                                  'Contact: ${student.contact}',
                                ),
                                isThreeLine: true,
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    syncChip(student.syncStatus),
                                  ],
                                ),
                                onTap: () => _openForm(student: student),
                                onLongPress: () => _confirmDelete(student),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ------------------------- Add / Edit form -------------------------

class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({super.key, this.student});

  /// Null = add a new student. Non-null = edit this student.
  final Student? student;

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _rollController = TextEditingController();
  final _regController = TextEditingController();
  final _contactController = TextEditingController();
  final _departmentController = TextEditingController();
  String _semester = '6th';
  bool _saving = false;

  static const List<String> _semesters = [
    '1st', '2nd', '3rd', '4th', '5th', '6th', '7th', '8th',
  ];

  bool get _isEditing => widget.student != null;

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    if (s != null) {
      _nameController.text = s.name;
      _rollController.text = s.rollNumber;
      _regController.text = s.registrationNumber;
      _contactController.text = s.contact;
      _departmentController.text = s.department;
      if (_semesters.contains(s.semester)) {
        _semester = s.semester;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _rollController.dispose();
    _regController.dispose();
    _contactController.dispose();
    _departmentController.dispose();
    super.dispose();
  }

  String? _required(String? value, String field) {
    if (value == null || value.trim().isEmpty) {
      return '$field is required';
    }
    return null;
  }

  String? _validateContact(String? value) {
    final contact = value?.trim() ?? '';
    if (contact.isEmpty) return 'Contact is required';
    final digits = contact.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'Enter a valid contact number';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final now = DateTime.now().toUtc().toIso8601String();
    final db = DatabaseHelper.instance;
    try {
      if (_isEditing) {
        final updated = widget.student!.copyWith(
          name: _nameController.text.trim(),
          rollNumber: _rollController.text.trim(),
          registrationNumber: _regController.text.trim(),
          contact: _contactController.text.trim(),
          department: _departmentController.text.trim(),
          semester: _semester,
          syncStatus: 'pending',
          updatedAt: now,
        );
        await db.updateStudent(updated);
      } else {
        final student = Student(
          id: const Uuid().v4(),
          name: _nameController.text.trim(),
          rollNumber: _rollController.text.trim(),
          registrationNumber: _regController.text.trim(),
          contact: _contactController.text.trim(),
          department: _departmentController.text.trim(),
          semester: _semester,
          syncStatus: 'pending',
          updatedAt: now,
        );
        await db.insertStudent(student);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Student updated locally. It will sync automatically.'
                : 'Student saved locally. It will sync automatically.',
          ),
          backgroundColor: Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Save failed: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Student' : 'Add Student'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Delete student',
              onPressed: () async {
                final student = widget.student!;
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Student'),
                    content: Text(
                      'Delete ${student.name} (${student.rollNumber})?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                            backgroundColor: Colors.red),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  await DatabaseHelper.instance
                      .softDeleteStudent(student.id);
                  if (context.mounted) {
                    Navigator.of(context).pop(true);
                  }
                }
              },
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Student Name',
                    hintText: 'e.g. Rahim Ahmad',
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (v) => _required(v, 'Student name'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _rollController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Roll Number',
                    hintText: 'e.g. SP24-BCS-143',
                    prefixIcon: Icon(Icons.badge),
                  ),
                  validator: (v) => _required(v, 'Roll number'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _regController,
                  decoration: const InputDecoration(
                    labelText: 'Registration Number',
                    hintText: 'e.g. FA24-BCS-143',
                    prefixIcon: Icon(Icons.app_registration),
                  ),
                  validator: (v) => _required(v, 'Registration number'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _contactController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Contact Number',
                    hintText: 'e.g. 03001234567',
                    prefixIcon: Icon(Icons.phone),
                  ),
                  validator: _validateContact,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _departmentController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    hintText: 'e.g. Computer Science',
                    prefixIcon: Icon(Icons.school),
                  ),
                  validator: (v) => _required(v, 'Department'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _semester,
                  decoration: const InputDecoration(
                    labelText: 'Semester',
                    prefixIcon: Icon(Icons.calendar_month),
                  ),
                  items: _semesters
                      .map(
                        (s) => DropdownMenuItem(value: s, child: Text(s)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _semester = value);
                  },
                ),
                if (_isEditing) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('Sync status: '),
                      syncChip(widget.student!.syncStatus),
                    ],
                  ),
                ],
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save),
                  label: Text(_isEditing ? 'Update Student' : 'Save Student'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Saved in local SQLite first — works fully offline. '
                  'Cloud sync to Supabase happens automatically when '
                  'internet is available.',
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
