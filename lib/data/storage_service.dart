import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// حفظ واسترجاع قاعدة البيانات المحلية (ملف JSON واحد في مجلد المستندات)
/// مع نسخ احتياطية مجدولة يدوياً من الإعدادات.
///
/// ملحوظة معمارية: طبقة التخزين معزولة خلف هذا الملف، ويمكن استبداله
/// لاحقاً بخادم/قاعدة SQL متعددة المستخدمين دون تغيير الشاشات.
class StorageService {
  static const _fileName = 'mixing_production_db_v1.json';
  static const _backupsDir = 'mixing_backups';

  Directory? _docsDir;

  Future<Directory> _dir() async {
    if (_docsDir != null) return _docsDir!;
    try {
      _docsDir = await getApplicationDocumentsDirectory();
    } catch (_) {
      _docsDir = Directory.systemTemp;
    }
    return _docsDir!;
  }

  Future<File> get dbFile async => File(p.join((await _dir()).path, _fileName));

  Future<String?> load() async {
    try {
      final f = await dbFile;
      if (await f.exists()) return await f.readAsString();
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> save(String contents) async {
    try {
      final f = await dbFile;
      await f.parent.create(recursive: true);
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(contents, flush: true);
      await tmp.rename(f.path);
    } catch (_) {
      // في بيئة لا تدعم الملفات (ويب) تعمل البيانات في الذاكرة فقط.
    }
  }

  Future<String> createBackup(String contents) async {
    final dir = Directory(p.join((await _dir()).path, _backupsDir));
    await dir.create(recursive: true);
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');
    final f = File(p.join(dir.path, 'backup_$stamp.json'));
    await f.writeAsString(contents, flush: true);
    return f.path;
  }

  Future<List<File>> listBackups() async {
    try {
      final dir = Directory(p.join((await _dir()).path, _backupsDir));
      if (!await dir.exists()) return [];
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList();
      files.sort((a, b) => b.path.compareTo(a.path));
      return files;
    } catch (_) {
      return [];
    }
  }

  Future<String> exportToDownloads(String contents, String fileName) async {
    Directory base;
    try {
      base = await getDownloadsDirectory() ?? await _dir();
    } catch (_) {
      base = await _dir();
    }
    final f = File(p.join(base.path, fileName));
    await f.writeAsString(contents, flush: true);
    return f.path;
  }

  String pretty(Object data) =>
      const JsonEncoder.withIndent('  ').convert(data);
}
