import 'package:shared_preferences/shared_preferences.dart';

class StorageHelperImpl {
  static Future<void> saveText(String fileName, String content) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(fileName, content);
  }

  static Future<String?> readText(String fileName) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(fileName);
  }
}
