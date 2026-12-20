/// Data models for the PDF Reader & Utility Application.
/// CSC303 Mobile Application Development - Lab Mid
/// Rahim Ahmad, SP24-BCS-143, BSCS Semester 6th Section A,
/// COMSATS University Vehari.

class PdfDocumentModel {
  final int? id;
  String title;
  String filePath;
  String tags;
  String description;
  bool isFavorite;
  bool isScanned;
  int totalPages;
  int lastPage;
  double progress; // 0.0 - 1.0
  String createdAt;
  String? lastOpenedAt;

  PdfDocumentModel({
    this.id,
    required this.title,
    required this.filePath,
    this.tags = '',
    this.description = '',
    this.isFavorite = false,
    this.isScanned = false,
    this.totalPages = 0,
    this.lastPage = 1,
    this.progress = 0.0,
    required this.createdAt,
    this.lastOpenedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'file_path': filePath,
      'tags': tags,
      'description': description,
      'is_favorite': isFavorite ? 1 : 0,
      'is_scanned': isScanned ? 1 : 0,
      'total_pages': totalPages,
      'last_page': lastPage,
      'progress': progress,
      'created_at': createdAt,
      'last_opened_at': lastOpenedAt,
    };
  }

  factory PdfDocumentModel.fromMap(Map<String, dynamic> map) {
    return PdfDocumentModel(
      id: map['id'] as int?,
      title: (map['title'] ?? '') as String,
      filePath: (map['file_path'] ?? '') as String,
      tags: (map['tags'] ?? '') as String,
      description: (map['description'] ?? '') as String,
      isFavorite: (map['is_favorite'] ?? 0) == 1,
      isScanned: (map['is_scanned'] ?? 0) == 1,
      totalPages: (map['total_pages'] ?? 0) as int,
      lastPage: (map['last_page'] ?? 1) as int,
      progress: ((map['progress'] ?? 0) as num).toDouble(),
      createdAt: (map['created_at'] ?? '') as String,
      lastOpenedAt: map['last_opened_at'] as String?,
    );
  }

  PdfDocumentModel copyWith({
    String? title,
    String? tags,
    String? description,
    bool? isFavorite,
    int? totalPages,
    int? lastPage,
    double? progress,
    String? lastOpenedAt,
  }) {
    return PdfDocumentModel(
      id: id,
      title: title ?? this.title,
      filePath: filePath,
      tags: tags ?? this.tags,
      description: description ?? this.description,
      isFavorite: isFavorite ?? this.isFavorite,
      isScanned: isScanned,
      totalPages: totalPages ?? this.totalPages,
      lastPage: lastPage ?? this.lastPage,
      progress: progress ?? this.progress,
      createdAt: createdAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    );
  }
}

class BookmarkModel {
  final int? id;
  final int documentId;
  final int page;
  final String note;
  final String createdAt;

  const BookmarkModel({
    this.id,
    required this.documentId,
    required this.page,
    this.note = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'document_id': documentId,
      'page': page,
      'note': note,
      'created_at': createdAt,
    };
  }

  factory BookmarkModel.fromMap(Map<String, dynamic> map) {
    return BookmarkModel(
      id: map['id'] as int?,
      documentId: (map['document_id'] ?? 0) as int,
      page: (map['page'] ?? 1) as int,
      note: (map['note'] ?? '') as String,
      createdAt: (map['created_at'] ?? '') as String,
    );
  }
}

class HistoryEntry {
  final int? id;
  final int documentId;
  final String openedAt;
  final int lastPage;
  final String documentTitle; // joined from documents table

  const HistoryEntry({
    this.id,
    required this.documentId,
    required this.openedAt,
    this.lastPage = 1,
    this.documentTitle = '',
  });

  factory HistoryEntry.fromMap(Map<String, dynamic> map) {
    return HistoryEntry(
      id: map['id'] as int?,
      documentId: (map['document_id'] ?? 0) as int,
      openedAt: (map['opened_at'] ?? '') as String,
      lastPage: (map['last_page'] ?? 1) as int,
      documentTitle: (map['document_title'] ?? '') as String,
    );
  }
}
