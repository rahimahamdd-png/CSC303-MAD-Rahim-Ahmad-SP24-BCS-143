/// Data model for one patient record stored in SQLite.
class Patient {
  final int? id;
  final String name;
  final int age;
  final String gender; // Male / Female / Other
  final String phone;
  final String disease; // Disease / condition
  final String notes;
  final String appointmentDate; // ISO date string yyyy-MM-dd
  final String? attachmentPath; // Local path of document/image file.
  final String? attachmentName; // Original file name for display.

  const Patient({
    this.id,
    required this.name,
    required this.age,
    required this.gender,
    required this.phone,
    required this.disease,
    required this.notes,
    required this.appointmentDate,
    this.attachmentPath,
    this.attachmentName,
  });

  bool get hasAttachment =>
      attachmentPath != null && attachmentPath!.isNotEmpty;

  bool get attachmentIsImage {
    if (!hasAttachment) return false;
    final String path = attachmentPath!.toLowerCase();
    return path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.webp') ||
        path.endsWith('.gif');
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'age': age,
      'gender': gender,
      'phone': phone,
      'disease': disease,
      'notes': notes,
      'appointmentDate': appointmentDate,
      'attachmentPath': attachmentPath,
      'attachmentName': attachmentName,
    };
  }

  factory Patient.fromMap(Map<String, Object?> map) {
    return Patient(
      id: map['id'] as int?,
      name: map['name'] as String,
      age: map['age'] as int,
      gender: map['gender'] as String,
      phone: map['phone'] as String,
      disease: map['disease'] as String,
      notes: (map['notes'] as String?) ?? '',
      appointmentDate: map['appointmentDate'] as String,
      attachmentPath: map['attachmentPath'] as String?,
      attachmentName: map['attachmentName'] as String?,
    );
  }
}
