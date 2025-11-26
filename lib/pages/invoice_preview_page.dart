import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:kasirfood/helpers/rupiah.dart';
import 'package:kasirfood/repositories/shop_repository.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../db/db_helper.dart';
import '../models/models.dart';

class InvoicePreviewPage extends StatelessWidget {
  final GlobalKey invoiceKey = GlobalKey();

  final int orderId;
  final String orderDate;
  final List<CartItem> items;
  final double total;
  final double paid;
  final double change;
  final String? customer;

  InvoicePreviewPage({
    super.key,
    required this.orderId,
    required this.orderDate,
    required this.items,
    required this.total,
    required this.paid,
    required this.change,
    this.customer,
  });

  // ========================================
  //  GET VARIANT DISPLAY
  // ========================================
  Future<Map<String, String>> getVariantDisplay(CartItem item) async {
    final db = await DbHelper.instance.database;
    Map<String, String> result = {};

    for (final entry in item.selectedVariants.entries) {
      final gId = entry.key;
      final oId = entry.value;

      final gRow = await db.query(
        "master_variants",
        where: "id = ?",
        whereArgs: [gId],
        limit: 1,
      );

      final oRow = await db.query(
        "master_variant_options",
        where: "id = ?",
        whereArgs: [oId],
        limit: 1,
      );

      if (gRow.isNotEmpty && oRow.isNotEmpty) {
        result[gRow.first["name"] as String] = oRow.first["name"] as String;
      }
    }

    return result;
  }

  Future<Map<String, dynamic>> loadSettings() async {
    final data = await ShopRepository.getSettings();
    return data;
  }

  Widget _buildInvoiceContent(
    BuildContext context,
    String shopName,
    String shopAddress,
    String shopPhone,
    String shopFooter,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            shopName,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        Center(child: Text(shopAddress, textAlign: TextAlign.center)),
        Center(child: Text("Wa/Telp: $shopPhone", textAlign: TextAlign.center)),
        const SizedBox(height: 20),

        Divider(),

        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const Text("No. Order:", style: TextStyle(fontSize: 14)),
            const SizedBox(width: 5),
            Text(
              "#${orderId.toString().padLeft(6, "0")}",
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),

        const SizedBox(width: 5),

        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const Text("Tanggal:", style: TextStyle(fontSize: 14)),
            const SizedBox(width: 5),
            Text(
              "${DateTime.parse(orderDate).toLocal().toString().split(" ")[0]} ${DateFormat('HH:mm a').format(DateTime.parse(orderDate))}",
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),

        const SizedBox(width: 5),

        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const Text("Pelanggan:", style: TextStyle(fontSize: 14)),
            const SizedBox(width: 5),
            Text("${customer ?? "-"}", style: const TextStyle(fontSize: 14)),
          ],
        ),

        Divider(),

        // DAFTAR PRODUK
        ...items.map(
          (item) => FutureBuilder<Map<String, String>>(
            future: getVariantDisplay(item),
            builder: (context, snap) {
              final variants = snap.data ?? {};

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${item.product.name} x${item.qty}",
                    style: const TextStyle(fontSize: 14),
                  ),

                  // VARIANTS (sudah tampil nama, bukan ID)
                  if (variants.isNotEmpty)
                    ...variants.entries.map(
                      (v) => Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Text(
                          "- ${v.value}",
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ),

                  // EXTRAS (nama sudah benar)
                  if (item.extras.isNotEmpty)
                    ...item.extras.map(
                      (ex) => Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Text(
                          "- ${ex.name} (+${Rupiah.format(ex.price)})",
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ),

                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      Rupiah.format(item.lineTotal),
                      style: const TextStyle(fontSize: 14),
                      textAlign: TextAlign.right,
                    ),
                  ),

                  const Divider(),
                ],
              );
            },
          ),
        ),

        // TOTAL
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Total",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            Text(
              Rupiah.format(total),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),

        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("Bayar", style: TextStyle(fontSize: 14)),
            Text(Rupiah.format(paid), style: TextStyle(fontSize: 14)),
          ],
        ),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("Kembali", style: TextStyle(fontSize: 14)),
            Text(Rupiah.format(change), style: TextStyle(fontSize: 14)),
          ],
        ),

        const SizedBox(height: 20),
        Center(child: Text(shopFooter, textAlign: TextAlign.center)),
        const SizedBox(height: 20),
      ],
    );
  }

  Future<Uint8List> captureInvoiceAsPng() async {
    RenderRepaintBoundary boundary =
        invoiceKey.currentContext!.findRenderObject() as RenderRepaintBoundary;

    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ImageByteFormat.png);

    return byteData!.buffer.asUint8List();
  }

  Future<void> shareInvoicePng(GlobalKey key) async {
    try {
      // Ambil screenshot
      RenderRepaintBoundary boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;

      final ui.Image image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      // Simpan sementara ke file
      final directory = await getTemporaryDirectory();
      final filePath = '${directory.path}/invoice.png';
      final file = File(filePath);
      await file.writeAsBytes(pngBytes);

      // Share menggunakan ShareParams
      final params = ShareParams(
        text: "Invoice Order #${orderId.toString().padLeft(6, "0")}",
        files: [XFile(filePath)],
      );

      final result = await SharePlus.instance.share(params);

      if (result.status == ShareResultStatus.success) {
        print("Invoice berhasil dishare!");
      }
    } catch (e) {
      print("ERROR share invoice: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: loadSettings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }

        final settings = snapshot.data ?? {};
        final shopName = settings["name"] ?? "Toko";
        final shopAddress = settings["address"] ?? "-";
        final shopPhone = settings["phone"] ?? "-";
        final shopFooter = settings["footer"] ?? "-";
        return Scaffold(
          appBar: AppBar(
            title: Text("Invoice Order #${orderId.toString().padLeft(6, "0")}"),
            elevation: 1,
          ),

          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                RepaintBoundary(
                  key: invoiceKey,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    color: Colors.white,
                    child: _buildInvoiceContent(
                      context,
                      shopName,
                      shopAddress,
                      shopPhone,
                      shopFooter,
                    ), // isi UI invoice
                  ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => shareInvoicePng(invoiceKey),
                    icon: const Icon(Icons.share, color: Colors.white),
                    label: const Text(
                      "Bagikan",
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 18,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
