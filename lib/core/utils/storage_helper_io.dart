import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class StorageHelperImpl {
  static Future<void> saveText(String fileName, String content) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = io.File('${directory.path}/$fileName');
      await file.writeAsString(content);
    } catch (e) {
      debugPrint('Error saving file $fileName: $e');
    }
  }

  static Future<String?> readText(String fileName) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = io.File('${directory.path}/$fileName');
      if (await file.exists()) {
        return await file.readAsString();
      }
    } catch (e) {
      debugPrint('Error reading file $fileName: $e');
    }
    return null;
  }
}
