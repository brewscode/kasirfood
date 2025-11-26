import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_bluetooth_printer/flutter_bluetooth_printer.dart';
import 'package:intl/intl.dart';
import 'package:kasirfood/helpers/rupiah.dart';
import 'package:kasirfood/repositories/shop_repository.dart';

import '../db/db_helper.dart';
import '../models/models.dart';

class PrintService {
  Future<Map<String, String>> _getVariantDisplay(CartItem item) async {
    final db = await DbHelper.instance.database;
    final Map<String, String> result = {};

    for (final entry in item.selectedVariants.entries) {
      final groupId = entry.key;
      final optionId = entry.value;

      final groupRow = await db.query(
        'master_variants',
        where: 'id = ?',
        whereArgs: [groupId],
        limit: 1,
      );

      final optRow = await db.query(
        'master_variant_options',
        where: 'id = ?',
        whereArgs: [optionId],
        limit: 1,
      );

      if (groupRow.isNotEmpty && optRow.isNotEmpty) {
        final groupName = groupRow.first['name'] as String;
        final optName = optRow.first['name'] as String;
        result[groupName] = optName;
      }
    }

    return result;
  }

  Future<Map<String, dynamic>> loadSettings() async {
    final data = await ShopRepository.getSettings();
    return data;
  }

  Future<void> printReceipt({
    required BluetoothDevice device,
    required int orderId,
    required String orderDate,
    required String customerName,
    required List<CartItem> items,
    required double total,
    required double paid,
    required double change,
    String shopName = 'Mie HuhHah',
    String shopAddress = 'Jl. Ahmad Akuan No.82 Gg Pirel, Rejosari, Kotabumi',
  }) async {
    final settings = await loadSettings();

    final buffer = StringBuffer();

    String centerText(String text, {int width = 32}) {
      if (text.length >= width) {
        return text; // tidak di-trim, biar panjang tetap muncul
      }

      int totalPadding = width - text.length;
      int leftPadding = (totalPadding / 2).floor();
      int rightPadding = totalPadding - leftPadding;

      return ' ' * leftPadding + text + ' ' * rightPadding;
    }

    List<String> wrapText(String text, int width) {
      final words = text.split(' ');
      List<String> lines = [];
      String current = '';

      for (final word in words) {
        if ((current + word).length + 1 <= width) {
          current = current.isEmpty ? word : '$current $word';
        } else {
          lines.add(current);
          current = word;
        }
      }
      if (current.isNotEmpty) lines.add(current);

      return lines;
    }

    String centerLine(String text, {int width = 32}) {
      if (text.length >= width) return text;

      int totalPadding = width - text.length;
      int left = totalPadding ~/ 2;
      int right = totalPadding - left;

      return ' ' * left + text + ' ' * right;
    }

    void writeCenteredMultiline(String text, buffer, {int width = 32}) {
      final lines = wrapText(text, width);
      for (final line in lines) {
        buffer.writeln(centerLine(line, width: width));
      }
    }

    // HEADER TOKO
    buffer.writeln(centerText(settings["name"]));
    buffer.writeln('');
    writeCenteredMultiline(settings["address"] ?? "", buffer, width: 32);
    buffer.writeln(centerText("Wa/Telp: ${settings["phone"]}"));
    buffer.writeln('');
    // buffer.writeln(
    //   centerText(DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())),
    // );
    buffer.writeln('------------------------------');
    buffer.writeln('No. Order : #${orderId.toString().padLeft(6, "0")}');
    buffer.writeln(
      'Tanggal   : ${DateTime.parse(orderDate).toLocal().toString().split(" ")[0]} ${DateFormat('HH:mm a').format(DateTime.parse(orderDate))}',
    );
    buffer.writeln("Pelanggan : $customerName");
    buffer.writeln('------------------------------');

    // DETAIL ITEM
    // DETAIL ITEM
    for (final item in items) {
      buffer.writeln('${item.product.name} x${item.qty}');

      // Variants (langsung tanpa label)
      if (item.selectedVariants.isNotEmpty) {
        final variants = await _getVariantDisplay(item);
        if (variants.isNotEmpty) {
          variants.forEach((group, opt) {
            buffer.writeln(
              '  - $opt',
            ); // hanya tampilkan opsi saja, misal "Level 3"
          });
        }
      }

      // Extras (langsung tanpa label)
      if (item.extras.isNotEmpty) {
        for (final ex in item.extras) {
          buffer.writeln('  - ${ex.name} (${Rupiah.format(ex.price)})');
        }
      }

      // Harga line item
      buffer.writeln('  Subtotal: ${Rupiah.format(item.lineTotal)}');
      buffer.writeln('------------------------------');
    }

    // TOTAL
    buffer.writeln('Total   : ${Rupiah.format(total)}');
    buffer.writeln('Bayar   : ${Rupiah.format(paid)}');
    buffer.writeln('Kembali : ${Rupiah.format(change)}');
    buffer.writeln('------------------------------');
    writeCenteredMultiline(settings["footer"] ?? "", buffer, width: 32);
    buffer.writeln('\n\n\n'); // beberapa line feed supaya kertas keluar

    // KONVERSI KE BYTES & KIRIM
    final data = utf8.encode(buffer.toString());
    final ok = await FlutterBluetoothPrinter.printBytes(
      address: device.address,
      data: Uint8List.fromList(data),
      keepConnected: false,
    );

    if (!ok) {
      throw Exception('Gagal mencetak struk');
    }
  }
}
