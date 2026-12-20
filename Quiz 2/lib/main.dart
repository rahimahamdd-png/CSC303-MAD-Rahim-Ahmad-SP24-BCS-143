import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database_helper.dart';
import 'models.dart';

/// CSC303 Quiz 2 — Doctor App (Patient Management)
/// Student: Rahim Ahmad (SP24-BCS-143)
/// Patient CRUD with SQLite offline storage and file management
/// (attach patient document/image, path stored in SQLite).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DoctorApp());
}

const Color kPrimary = Color(0xFF0E7490); // Medical cyan-teal
const Color kAccent = Color(0xFF0284C7); // Sky blue
const Color kBackground = Color(0xFFF0F9FA);

/// App theme (also used by the screenshot capture test).
ThemeData buildDoctorTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
    scaffoldBackgroundColor: kBackground,
    appBarTheme: const AppBarTheme(
      backgroundColor: kPrimary,
      foregroundColor: Colors.white,
      elevation: 0,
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
        borderSide: const BorderSide(color: Color(0xFFCFE4EA)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kPrimary, width: 1.6),
      ),
    ),
  );
}

class DoctorApp extends StatelessWidget {
  const DoctorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Doctor App — Rahim Ahmad',
      debugShowCheckedModeBanner: false,
      theme: buildDoctorTheme(),
      home: const PatientListScreen(),
    );
  }
}

String formatDate(String isoDate) {
  final DateTime? date = DateTime.tryParse(isoDate);
  if (date == null) return isoDate;
  const List<String> months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String toIsoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

// ---------------------------------------------------------------------------
// Dashboard + patient list (READ, search, delete)
// ---------------------------------------------------------------------------
class PatientListScreen extends StatefulWidget {
  const PatientListScreen({super.key});

  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> {
  List<Patient> _patients = <Patient>[];
  Map<String, int> _counts = <String, int>{'total': 0, 'today': 0};
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    final List<Patient> data =
        await DatabaseHelper.instance.getPatients(query: _query);
    final Map<String, int> counts =
        await DatabaseHelper.instance.getCounts();
    if (!mounted) return;
    setState(() {
      _patients = data;
      _counts = counts;
      _loading = false;
    });
  }

  Future<void> _openForm({Patient? patient}) async {
    final bool? saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => PatientFormScreen(patient: patient),
      ),
    );
    if (saved == true) {
      await _loadPatients();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(patient == null
              ? 'Patient added successfully'
              : 'Patient updated successfully'),
          backgroundColor: kPrimary,
        ),
      );
    }
  }

  Future<void> _openDetail(Patient patient) async {
    final String? action = await Navigator.push<String>(
      context,
      MaterialPageRoute<String>(
        builder: (_) => PatientDetailScreen(patient: patient),
      ),
    );
    if (action == 'edit') {
      await _openForm(patient: patient);
    } else if (action == 'deleted') {
      await _loadPatients();
    }
  }

  Future<void> _confirmDelete(Patient patient) async {
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 36),
        title: const Text('Delete Patient?'),
        content: Text(
            'Are you sure you want to delete "${patient.name}"?\nThis action cannot be undone.'),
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
    if (yes == true && patient.id != null) {
      await DatabaseHelper.instance.deletePatient(patient.id!);
      await _loadPatients();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Patient deleted'),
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
            Text('Doctor App',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text('Rahim Ahmad • SP24-BCS-143',
                style: TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        actions: const <Widget>[
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.medical_services_outlined, size: 28),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kAccent,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Add Patient'),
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
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _dashboardCard(
                        icon: Icons.people_outline,
                        value: '${_counts['total'] ?? 0}',
                        label: 'Total Patients',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _dashboardCard(
                        icon: Icons.event_available_outlined,
                        value: '${_counts['today'] ?? 0}',
                        label: "Today's Appointments",
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (String value) {
                    _query = value;
                    _loadPatients();
                  },
                  decoration: const InputDecoration(
                    hintText: 'Search patient, phone or disease...',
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
                : _patients.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                        itemCount: _patients.length,
                        itemBuilder: (BuildContext context, int index) {
                          return _buildPatientCard(_patients[index]);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: <Widget>[
          Icon(icon, color: Colors.white, size: 26),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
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
            Icon(Icons.healing_outlined,
                size: 84, color: kPrimary.withValues(alpha: 0.45)),
            const SizedBox(height: 16),
            const Text('No patients yet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'Tap "Add Patient" to create the first patient record.\nRecords are stored offline in SQLite.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientCard(Patient patient) {
    final bool isToday = patient.appointmentDate == toIsoDate(DateTime.now());
    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openDetail(patient),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                radius: 30,
                backgroundColor: kPrimary.withValues(alpha: 0.12),
                child: Text(
                  patient.name.isEmpty
                      ? '?'
                      : patient.name[0].toUpperCase(),
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: kPrimary),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(patient.name,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    Text(
                      '${patient.age} years • ${patient.gender} • ${patient.disease}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: <Widget>[
                        Icon(Icons.event_outlined,
                            size: 15,
                            color: isToday ? Colors.green : Colors.black45),
                        const SizedBox(width: 4),
                        Text(
                          isToday
                              ? 'Today • ${formatDate(patient.appointmentDate)}'
                              : formatDate(patient.appointmentDate),
                          style: TextStyle(
                            color: isToday ? Colors.green : Colors.black54,
                            fontWeight:
                                isToday ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        if (patient.hasAttachment) ...<Widget>[
                          const SizedBox(width: 10),
                          const Icon(Icons.attach_file,
                              size: 15, color: kAccent),
                          const Text('File',
                              style: TextStyle(color: kAccent)),
                        ],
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
                    onPressed: () => _openForm(patient: patient),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _confirmDelete(patient),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Patient detail (view + attached file/image)
// ---------------------------------------------------------------------------
class PatientDetailScreen extends StatelessWidget {
  final Patient patient;
  const PatientDetailScreen({super.key, required this.patient});

  Future<void> _confirmDelete(BuildContext context) async {
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 36),
        title: const Text('Delete Patient?'),
        content: Text(
            'Are you sure you want to delete "${patient.name}"?\nThis action cannot be undone.'),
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
    if (yes == true && patient.id != null && context.mounted) {
      await DatabaseHelper.instance.deletePatient(patient.id!);
      if (context.mounted) Navigator.pop(context, 'deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool imageExists = patient.attachmentIsImage &&
        File(patient.attachmentPath!).existsSync();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Details',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: <Widget>[
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.pop(context, 'edit'),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: CircleAvatar(
                radius: 46,
                backgroundColor: kPrimary.withValues(alpha: 0.12),
                child: Text(
                  patient.name.isEmpty
                      ? '?'
                      : patient.name[0].toUpperCase(),
                  style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                      color: kPrimary),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(patient.name,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 20),
            _detailRow(Icons.cake_outlined, 'Age', '${patient.age} years'),
            _detailRow(Icons.wc_outlined, 'Gender', patient.gender),
            _detailRow(Icons.phone_outlined, 'Phone', patient.phone),
            _detailRow(Icons.medical_information_outlined,
                'Disease / Condition', patient.disease),
            _detailRow(Icons.event_outlined, 'Appointment Date',
                formatDate(patient.appointmentDate)),
            _detailRow(Icons.notes_outlined, 'Notes',
                patient.notes.isEmpty ? '—' : patient.notes),
            const SizedBox(height: 18),
            const Text('Attached Document / Image',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            if (!patient.hasAttachment)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.folder_off_outlined),
                  title: Text('No file attached'),
                ),
              )
            else if (imageExists)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: GestureDetector(
                      onTap: () => OpenFilex.open(patient.attachmentPath!),
                      child: Image.file(
                        File(patient.attachmentPath!),
                        height: 240,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(patient.attachmentName ?? patient.attachmentPath!,
                      style: const TextStyle(color: Colors.black54)),
                ],
              )
            else
              Card(
                child: ListTile(
                  leading: const Icon(Icons.description_outlined,
                      color: kAccent, size: 32),
                  title: Text(patient.attachmentName ?? 'Attached file'),
                  subtitle: const Text('Tap to open'),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => OpenFilex.open(patient.attachmentPath!),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: Icon(icon, color: kPrimary),
        title: Text(label,
            style: const TextStyle(fontSize: 13, color: Colors.black54)),
        subtitle: Text(value,
            style: const TextStyle(
                fontSize: 16,
                color: Colors.black87,
                fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add / Edit patient form (CREATE + UPDATE + file management)
// ---------------------------------------------------------------------------
class PatientFormScreen extends StatefulWidget {
  final Patient? patient; // null = Add, otherwise Edit/Update.
  const PatientFormScreen({super.key, this.patient});

  @override
  State<PatientFormScreen> createState() => _PatientFormScreenState();
}

class _PatientFormScreenState extends State<PatientFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _ageCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _diseaseCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();
  String _gender = 'Male';
  DateTime _appointmentDate = DateTime.now();
  String? _attachmentPath;
  String? _attachmentName;
  bool _saving = false;

  bool get _isEdit => widget.patient != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final Patient p = widget.patient!;
      _nameCtrl.text = p.name;
      _ageCtrl.text = p.age.toString();
      _gender = p.gender;
      _phoneCtrl.text = p.phone;
      _diseaseCtrl.text = p.disease;
      _notesCtrl.text = p.notes;
      _appointmentDate = DateTime.tryParse(p.appointmentDate) ?? DateTime.now();
      _attachmentPath = p.attachmentPath;
      _attachmentName = p.attachmentName;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _phoneCtrl.dispose();
    _diseaseCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _appointmentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _appointmentDate = picked);
  }

  /// Copy a picked file into app documents storage so the attachment
  /// survives picker-cache cleanup; returns the stored path.
  Future<String> _copyToAppStorage(String sourcePath, String name) async {
    final Directory docs = await getApplicationDocumentsDirectory();
    final Directory dir = Directory(p.join(docs.path, 'attachments'));
    if (!await dir.exists()) await dir.create(recursive: true);
    final String stored = p.join(
        dir.path, '${DateTime.now().millisecondsSinceEpoch}_$name');
    await File(sourcePath).copy(stored);
    return stored;
  }

  /// File management: attach any document (PDF, image, etc.).
  Future<void> _pickDocument() async {
    final FilePickerResult? result =
        await FilePicker.platform.pickFiles(type: FileType.any);
    if (result != null && result.files.single.path != null) {
      final String stored = await _copyToAppStorage(
          result.files.single.path!, result.files.single.name);
      if (!mounted) return;
      setState(() {
        _attachmentPath = stored; // App-storage path saved in SQLite.
        _attachmentName = result.files.single.name;
      });
    }
  }

  /// File management: attach an image from gallery.
  Future<void> _pickImage() async {
    final XFile? picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) {
      final String stored =
          await _copyToAppStorage(picked.path, picked.name);
      if (!mounted) return;
      setState(() {
        _attachmentPath = stored;
        _attachmentName = picked.name;
      });
    }
  }

  void _showAttachSheet() {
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
              leading: const Icon(Icons.description_outlined),
              title: const Text('Attach Document (PDF / any file)'),
              onTap: () {
                Navigator.pop(ctx);
                _pickDocument();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Attach Image from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage();
              },
            ),
            if (_attachmentPath != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Remove Attachment',
                    style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _attachmentPath = null;
                    _attachmentName = null;
                  });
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
    final Patient patient = Patient(
      id: widget.patient?.id,
      name: _nameCtrl.text.trim(),
      age: int.parse(_ageCtrl.text.trim()),
      gender: _gender,
      phone: _phoneCtrl.text.trim(),
      disease: _diseaseCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      appointmentDate: toIsoDate(_appointmentDate),
      attachmentPath: _attachmentPath,
      attachmentName: _attachmentName,
    );
    if (_isEdit) {
      await DatabaseHelper.instance.updatePatient(patient); // UPDATE
    } else {
      await DatabaseHelper.instance.insertPatient(patient); // CREATE
    }
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final bool showImage = _attachmentPath != null &&
        (_attachmentPath!.toLowerCase().endsWith('.jpg') ||
            _attachmentPath!.toLowerCase().endsWith('.jpeg') ||
            _attachmentPath!.toLowerCase().endsWith('.png') ||
            _attachmentPath!.toLowerCase().endsWith('.webp')) &&
        File(_attachmentPath!).existsSync();
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Patient' : 'Add Patient',
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Patient Name *',
                  hintText: 'e.g. Ali Hassan',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Patient name is required';
                  }
                  if (value.trim().length < 3) {
                    return 'Name must be at least 3 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: _ageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Age *',
                        hintText: 'e.g. 35',
                        prefixIcon: Icon(Icons.cake_outlined),
                      ),
                      validator: (String? value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Age is required';
                        }
                        final int? age = int.tryParse(value.trim());
                        if (age == null) return 'Age must be a number';
                        if (age < 0 || age > 120) {
                          return 'Age must be 0–120';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _gender,
                      decoration: const InputDecoration(
                        labelText: 'Gender *',
                        prefixIcon: Icon(Icons.wc_outlined),
                      ),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem<String>(
                            value: 'Male', child: Text('Male')),
                        DropdownMenuItem<String>(
                            value: 'Female', child: Text('Female')),
                        DropdownMenuItem<String>(
                            value: 'Other', child: Text('Other')),
                      ],
                      onChanged: (String? value) {
                        if (value != null) setState(() => _gender = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number *',
                  hintText: 'e.g. 0300-1234567',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Phone number is required';
                  }
                  final String digits =
                      value.replaceAll(RegExp(r'[^0-9]'), '');
                  if (digits.length < 10 || digits.length > 15) {
                    return 'Enter a valid phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _diseaseCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Disease / Condition *',
                  hintText: 'e.g. Diabetes, Fever, BP',
                  prefixIcon: Icon(Icons.medical_information_outlined),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Disease / condition is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Medicine, symptoms, follow-up...',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Appointment Date *',
                    prefixIcon: Icon(Icons.event_outlined),
                  ),
                  child: Text(formatDate(toIsoDate(_appointmentDate)),
                      style: const TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: kPrimary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _showAttachSheet,
                icon: const Icon(Icons.attach_file, color: kPrimary),
                label: Text(
                  _attachmentName == null
                      ? 'Attach Document / Image'
                      : 'Change Attachment',
                  style: const TextStyle(color: kPrimary, fontSize: 16),
                ),
              ),
              if (_attachmentName != null) ...<Widget>[
                const SizedBox(height: 10),
                if (showImage)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(_attachmentPath!),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined,
                      color: kAccent),
                  title: Text(_attachmentName!),
                  subtitle: const Text('Saved with patient record'),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () => setState(() {
                      _attachmentPath = null;
                      _attachmentName = null;
                    }),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _isEdit ? kAccent : kPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _saving ? null : _save,
                icon: Icon(_isEdit ? Icons.update : Icons.person_add_alt),
                label: Text(
                  _saving
                      ? 'Saving...'
                      : (_isEdit ? 'Update Patient' : 'Add Patient'),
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
