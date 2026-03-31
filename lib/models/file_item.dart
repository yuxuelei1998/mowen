import '../theme/app_theme.dart';

class FileItem {
  final String path;
  final String name;
  final DocFileType type;
  final int sizeBytes;
  final DateTime lastModified;
  final DateTime? lastOpened;

  const FileItem({
    required this.path,
    required this.name,
    required this.type,
    required this.sizeBytes,
    required this.lastModified,
    this.lastOpened,
  });

  String get extension {
    final parts = name.split('.');
    return parts.length > 1 ? parts.last.toLowerCase() : '';
  }

  String get displaySize {
    if (sizeBytes < 1024) return '${sizeBytes}B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)}KB';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  String get nameWithoutExtension {
    final dotIndex = name.lastIndexOf('.');
    return dotIndex >= 0 ? name.substring(0, dotIndex) : name;
  }

  FileItem copyWith({DateTime? lastOpened}) {
    return FileItem(
      path: path,
      name: name,
      type: type,
      sizeBytes: sizeBytes,
      lastModified: lastModified,
      lastOpened: lastOpened ?? this.lastOpened,
    );
  }

  Map<String, dynamic> toJson() => {
    'path': path,
    'name': name,
    'type': type.index,
    'sizeBytes': sizeBytes,
    'lastModified': lastModified.millisecondsSinceEpoch,
    'lastOpened': lastOpened?.millisecondsSinceEpoch,
  };

  factory FileItem.fromJson(Map<String, dynamic> json) {
    return FileItem(
      path: json['path'] as String,
      name: json['name'] as String,
      type: DocFileType.values[json['type'] as int],
      sizeBytes: json['sizeBytes'] as int,
      lastModified: DateTime.fromMillisecondsSinceEpoch(json['lastModified'] as int),
      lastOpened: json['lastOpened'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['lastOpened'] as int)
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is FileItem && path == other.path;

  @override
  int get hashCode => path.hashCode;
}
