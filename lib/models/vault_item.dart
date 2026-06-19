import 'dart:convert';

class VaultItem {
  final String id;
  final String filePath; // Relative path in clean app storage
  final String originalName;
  final bool isVideo;
  final bool isFavorite;
  final bool isInRecycleBin;
  final DateTime dateAdded;
  final DateTime? dateDeleted;
  final int fileSize;

  VaultItem({
    required this.id,
    required this.filePath,
    required this.originalName,
    required this.isVideo,
    this.isFavorite = false,
    this.isInRecycleBin = false,
    required this.dateAdded,
    this.dateDeleted,
    required this.fileSize,
  });

  VaultItem copyWith({
    String? id,
    String? filePath,
    String? originalName,
    bool? isVideo,
    bool? isFavorite,
    bool? isInRecycleBin,
    DateTime? dateAdded,
    DateTime? dateDeleted,
    int? fileSize,
  }) {
    return VaultItem(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      originalName: originalName ?? this.originalName,
      isVideo: isVideo ?? this.isVideo,
      isFavorite: isFavorite ?? this.isFavorite,
      isInRecycleBin: isInRecycleBin ?? this.isInRecycleBin,
      dateAdded: dateAdded ?? this.dateAdded,
      dateDeleted: dateDeleted ?? this.dateDeleted,
      fileSize: fileSize ?? this.fileSize,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'filePath': filePath,
      'originalName': originalName,
      'isVideo': isVideo,
      'isFavorite': isFavorite,
      'isInRecycleBin': isInRecycleBin,
      'dateAdded': dateAdded.toIso8601String(),
      'dateDeleted': dateDeleted?.toIso8601String(),
      'fileSize': fileSize,
    };
  }

  factory VaultItem.fromMap(Map<String, dynamic> map) {
    return VaultItem(
      id: map['id'] ?? '',
      filePath: map['filePath'] ?? '',
      originalName: map['originalName'] ?? '',
      isVideo: map['isVideo'] ?? false,
      isFavorite: map['isFavorite'] ?? false,
      isInRecycleBin: map['isInRecycleBin'] ?? false,
      dateAdded: DateTime.parse(map['dateAdded']),
      dateDeleted: map['dateDeleted'] != null ? DateTime.parse(map['dateDeleted']) : null,
      fileSize: map['fileSize'] ?? 0,
    );
  }

  String toJson() => json.encode(toMap());

  factory VaultItem.fromJson(String source) => VaultItem.fromMap(json.decode(source));
}
