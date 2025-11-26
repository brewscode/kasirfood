import 'package:shared_preferences/shared_preferences.dart';

class PrinterPrefs {
  static const _keyName = "printer_name";
  static const _keyAddress = "printer_address";

  static Future<void> savePrinter(String name, String address) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyName, name);
    await prefs.setString(_keyAddress, address);
  }

  static Future<Map<String, String>?> getPrinter() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_keyName);
    final address = prefs.getString(_keyAddress);

    if (name == null || address == null) return null;

    return {"name": name, "address": address};
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyName);
    await prefs.remove(_keyAddress);
  }
}
