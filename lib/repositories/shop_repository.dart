import 'package:kasirfood/db/db_helper.dart';

class ShopRepository {
  static Future<Map<String, dynamic>> getSettings() async {
    final db = await DbHelper.instance.database;
    final rows = await db.query("shop_settings", limit: 1);
    return rows.first;
  }

  static Future<void> updateSettings(Map<String, dynamic> data) async {
    final db = await DbHelper.instance.database;
    await db.update("shop_settings", data, where: "id = 1");
  }
}
