import 'dart:io';

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class FileHandler {
  static Future<String> get localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  static Future<File> writeContent(String fileName, String textContent) async {
    final File file = File(join(await localPath, fileName));
    return saveToPath(file.path, textContent);
  }

  static Future<File> saveToPath(String fullPath, String content) async {
    final File file = File(fullPath);
    await file.parent.create(recursive: true);
    await file.writeAsString(content, flush: true);
    return file;
  }

  static Future<String?> readContent(String fileName) async {
    try {
      final File file = File(join(await localPath, fileName));
      return await file.readAsString();
    } catch (e) {
      // If there is an error reading, return null
      return null;
    }
  }

  static Future<void> removeDocument(String fileName) async {
    final File file = File(join(await localPath, fileName));
    if (await file.exists()) {
      await file.delete();
    }
  }
}
