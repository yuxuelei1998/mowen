import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/file_item.dart';
import '../theme/app_theme.dart';

class RecentFilesService extends ChangeNotifier {
  static const String _key = 'recent_files';
  static const int _maxRecent = 20;

  List<FileItem> _recentFiles = [];
  bool _isLoading = false;

  List<FileItem> get recentFiles => List.unmodifiable(_recentFiles);
  bool get isLoading => _isLoading;

  List<FileItem> get markdownFiles =>
      _recentFiles.where((f) => f.type == DocFileType.markdown).toList();
  List<FileItem> get wordFiles =>
      _recentFiles.where((f) => f.type == DocFileType.word).toList();
  List<FileItem> get pptFiles =>
      _recentFiles.where((f) => f.type == DocFileType.ppt).toList();

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = prefs.getStringList(_key) ?? [];
      _recentFiles = [];
      for (final jsonStr in jsonList) {
        try {
          final item = FileItem.fromJson(jsonDecode(jsonStr));
          if (File(item.path).existsSync()) _recentFiles.add(item);
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('加载最近文件失败: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addFile(FileItem file) async {
    _recentFiles.removeWhere((f) => f.path == file.path);
    final updated = file.copyWith(lastOpened: DateTime.now());
    _recentFiles.insert(0, updated);
    if (_recentFiles.length > _maxRecent) {
      _recentFiles = _recentFiles.sublist(0, _maxRecent);
    }
    notifyListeners();
    await _save();
  }

  Future<void> removeFile(String path) async {
    _recentFiles.removeWhere((f) => f.path == path);
    notifyListeners();
    await _save();
  }

  Future<void> clearAll() async {
    _recentFiles.clear();
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _recentFiles.map((f) => jsonEncode(f.toJson())).toList();
      await prefs.setStringList(_key, jsonList);
    } catch (e) {
      debugPrint('保存最近文件失败: $e');
    }
  }

  static FileItem fileFromPath(String path) {
    final file = File(path);
    final name = path.split('/').last.split('\\').last;
    final ext = name.contains('.') ? name.split('.').last : '';
    final type = DocFileTypeExtension.fromExtension(ext);
    return FileItem(
      path: path,
      name: name,
      type: type,
      sizeBytes: file.existsSync() ? file.lengthSync() : 0,
      lastModified: file.existsSync() ? file.lastModifiedSync() : DateTime.now(),
    );
  }
}
