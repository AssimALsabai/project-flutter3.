import 'storage_helper_io.dart'
    if (dart.library.html) 'storage_helper_web.dart';

class StorageHelper {
  static Future<void> saveText(String fileName, String content) {
    return StorageHelperImpl.saveText(fileName, content);
  }

  static Future<String?> readText(String fileName) {
    return StorageHelperImpl.readText(fileName);
  }
}

