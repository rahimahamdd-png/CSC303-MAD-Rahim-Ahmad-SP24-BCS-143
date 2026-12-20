/// Data model for one person record stored in SQLite.
class PersonRecord {
  final int? id;
  final String name;
  final String email;
  final int age;
  final String? imagePath; // Local file path of the picked image.

  const PersonRecord({
    this.id,
    required this.name,
    required this.email,
    required this.age,
    this.imagePath,
  });

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'email': email,
      'age': age,
      'imagePath': imagePath,
    };
  }

  factory PersonRecord.fromMap(Map<String, Object?> map) {
    return PersonRecord(
      id: map['id'] as int?,
      name: map['name'] as String,
      email: map['email'] as String,
      age: map['age'] as int,
      imagePath: map['imagePath'] as String?,
    );
  }

  PersonRecord copyWith({
    int? id,
    String? name,
    String? email,
    int? age,
    String? imagePath,
  }) {
    return PersonRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      age: age ?? this.age,
      imagePath: imagePath ?? this.imagePath,
    );
  }
}
