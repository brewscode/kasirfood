import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bluetooth_printer/flutter_bluetooth_printer.dart';
import 'package:intl/intl.dart';
import 'package:kasirfood/helpers/rupiah.dart';
import 'package:kasirfood/pages/printer_select_page.dart';
import 'package:kasirfood/printer/print_service.dart';
import 'package:kasirfood/printer_prefs.dart';
import 'package:kasirfood/repositories/shop_repository.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../repositories/order_repository.dart';
import '../models/models.dart';
import '../db/db_helper.dart';

class OrderDetailPage extends StatefulWidget {
  final int orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final repo = OrderRepository();
  final GlobalKey invoiceKey = GlobalKey();

  Map<String, dynamic>? order;
  List<CartItem> items = [];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadOrder();
  }

  Future<Map<String, dynamic>> loadSettings() async {
    final data = await ShopRepository.getSettings();
    return data;
  }

  Future<void> loadOrder() async {
    final db = await DbHelper.instance.database;

    // Header order
    final rows = await db.query(
      "orders",
      where: "id = ?",
      whereArgs: [widget.orderId],
      limit: 1,
    );

    if (rows.isEmpty) {
      setState(() => loading = false);
      return;
    }

    if (rows.isNotEmpty) order = rows.first;

    // Items
    final itemRows = await db.query(
      "order_items",
      where: "order_id = ?",
      whereArgs: [widget.orderId],
    );

    items = await OrderRepository().mapOrderItems(itemRows);

    setState(() => loading = false);
  }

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
        Divider(),

        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const Text("No. Order:", style: TextStyle(fontSize: 14)),
            const SizedBox(width: 5),
            Text(
              "#${order!["id"].toString().padLeft(6, "0")}",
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
              "${DateTime.parse(order!["created_at"]).toLocal().toString().split(" ")[0]} ${DateFormat('HH:mm a').format(DateTime.parse(order!["created_at"]))}",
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
            Text(
              "${order!["customer_name"] ?? "-"}",
              style: const TextStyle(fontSize: 14),
            ),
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
              Rupiah.format(order!['total']!.toDouble()),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),

        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("Bayar", style: TextStyle(fontSize: 14)),
            Text(
              Rupiah.format(order!['paid']!.toDouble()),
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("Kembali", style: TextStyle(fontSize: 14)),
            Text(
              Rupiah.format(order!['change']!.toDouble()),
              style: TextStyle(fontSize: 14),
            ),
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
        text:
            "Invoice Order: #${order!["id"].toString().padLeft(6, "0")} - Atas Nama: ${order!["customer_name"] ?? "-"}",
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

  Future<void> _reprintInvoice(BuildContext context) async {
    try {
      // 1. Cek Bluetooth ON
      final btState = await FlutterBluetoothPrinter.getState();
      if (btState == BluetoothState.disabled) {
        await showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Bluetooth Tidak Aktif"),
            content: const Text("Aktifkan Bluetooth terlebih dahulu."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("OK"),
              ),
            ],
          ),
        );
        return;
      }

      // 2. Ambil printer tersimpan
      final saved = await PrinterPrefs.getPrinter();

      String? address;

      if (saved == null || saved["address"] == null) {
        // pilih printer dulu
        final device = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PrinterSelectPage()),
        );

        if (device == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Printer tidak dipilih")),
          );
          return;
        }

        await PrinterPrefs.savePrinter(device.name, device.address);
        address = device.address;
      } else {
        // validasi apakah printer masih aktif
        address = saved["address"];

        bool found = await _isPrinterAvailable(address!);
        if (!found) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Printer tidak ditemukan / mati")),
          );
          return;
        }
      }

      // 3. Print ulang
      await PrintService().printReceipt(
        device: BluetoothDevice(name: "Printer", address: address!),
        orderId: order!['id'],
        orderDate: order!['created_at'].toString(),
        customerName: order!['customer_name'].toString(),
        items: items,
        total: order!['total']!.toDouble(),
        paid: order!['paid']!.toDouble(),
        change: order!['change']!.toDouble(),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Struk berhasil dicetak ulang")),
      );
    } catch (e) {
      print("ERROR reprint: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Gagal mencetak struk")));
    }
  }

  Future<bool> _isPrinterAvailable(String savedAddress) async {
    bool found = false;
    late StreamSubscription sub;

    // Future yang complete jika printer ditemukan
    final completer = Completer<bool>();

    sub = FlutterBluetoothPrinter.discovery.listen(
      (event) {
        if (event is DiscoveryResult) {
          for (var d in event.devices) {
            if (d.address == savedAddress) {
              found = true;

              if (!completer.isCompleted) {
                completer.complete(true);
              }
            }
          }
        }
      },
      onError: (e) {
        print("Error discovery: $e");
        if (!completer.isCompleted) {
          completer.complete(false);
        }
      },
    );

    // Tunggu salah satu selesai:
    // 1) printer ditemukan → completer.complete(true)
    // 2) timeout 4 detik → return found (false)
    final result = await Future.any([
      completer.future,
      Future.delayed(const Duration(seconds: 4), () => found),
    ]);

    // stop stream *tanpa menunggu cancel*
    sub.cancel(); // jangan await (ini yang bikin hang)

    return result;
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

        if (loading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (order == null) {
          return const Scaffold(
            body: Center(child: Text("Order tidak ditemukan")),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text("Order #${order!['id'].toString().padLeft(6, "0")}"),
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

                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _reprintInvoice(context),
                    icon: const Icon(Icons.print, color: Colors.white),
                    label: const Text(
                      "Cetak Ulang",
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
