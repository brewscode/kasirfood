import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_printer/flutter_bluetooth_printer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kasirfood/helpers/rupiah.dart';
import 'package:kasirfood/models/models.dart';
import 'package:kasirfood/pages/invoice_preview_page.dart';
import 'package:kasirfood/printer_prefs.dart';
import '../cart/cart_provider.dart';
import '../repositories/order_repository.dart';
import '../printer/print_service.dart';
import 'printer_select_page.dart';
import '../db/db_helper.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  final TextEditingController _paidController = TextEditingController();
  final TextEditingController _customerController = TextEditingController();
  final OrderRepository _orderRepo = OrderRepository();

  bool _isProcessing = false;

  @override
  void dispose() {
    _paidController.dispose();
    super.dispose();
  }

  Future<Map<String, String>> _getVariantDisplay(CartItem item) async {
    final db = await DbHelper.instance.database;
    Map<String, String> result = {};

    for (final entry in item.selectedVariants.entries) {
      final groupId = entry.key;
      final optionId = entry.value;

      final groupRow = await db.query(
        "master_variants",
        where: "id = ?",
        whereArgs: [groupId],
        limit: 1,
      );

      final optRow = await db.query(
        "master_variant_options",
        where: "id = ?",
        whereArgs: [optionId],
        limit: 1,
      );

      if (groupRow.isNotEmpty && optRow.isNotEmpty) {
        result[groupRow.first["name"] as String] =
            optRow.first["name"] as String;
      }
    }
    return result;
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

  Future<bool> _validatePrinter() async {
    // 1. Cek Bluetooth ON
    final btState = await FlutterBluetoothPrinter.getState();

    if (btState == BluetoothState.disabled) {
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Bluetooth Tidak Aktif"),
          content: const Text("Aktifkan Bluetooth dulu untuk mencetak."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
      return false;
    }

    // 2. Cek printer tersimpan
    final savedAddress = await PrinterPrefs.getPrinter();
    if (savedAddress == null || savedAddress.isEmpty) {
      return false; // nanti biarkan `_checkout` membuka picker
    }
    final available = await _isPrinterAvailable(savedAddress["address"]!);
    if (!available) {
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Printer Tidak Ditemukan"),
          content: const Text(
            "Pastikan printer menyala dan berada dekat perangkat.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
      return false;
    }
    return true;
  }

  Future<void> _checkout({bool printReceipt = true}) async {
    final cartState = ref.read(cartProvider);
    if (cartState.total <= 0) return;

    final paid = double.tryParse(_paidController.text) ?? 0;
    if (paid < cartState.total) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Uang kurang")));
      return;
    }

    setState(() => _isProcessing = true);

    try {
      String? deviceAddress;

      if (printReceipt) {
        final valid = await _validatePrinter();

        if (!valid) {
          // belum tersimpan → buka pilih printer
          final device = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PrinterSelectPage()),
          );

          if (device == null) {
            setState(() => _isProcessing = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Printer belum dipilih")),
            );
            return;
          }

          await PrinterPrefs.savePrinter(device.name, device.address);
          deviceAddress = device.address;
        } else {
          deviceAddress = await PrinterPrefs.getPrinter().then(
            (value) => value!["address"],
          );
        }
      }

      // 2. Jika tidak print → skip printer
      final Map<String, dynamic> orderSave = await _orderRepo.saveOrder(
        cartItems: cartState.items,
        paid: paid,
        customerName: _customerController.text,
      );

      final change = paid - cartState.total;

      // 2. Jika tidak print → skip printer
      if (printReceipt == false) {
        ref.read(cartProvider.notifier).clear();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Order #${orderSave["orderId"]} tersimpan (tanpa print)',
            ),
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => InvoicePreviewPage(
              orderId: orderSave["orderId"],
              orderDate: orderSave["orderDate"],
              items: cartState.items,
              total: cartState.total,
              paid: paid,
              change: change,
              customer: _customerController.text,
            ),
          ),
        );
        // Navigator.pop(context);
        return;
      }

      await PrintService().printReceipt(
        device: BluetoothDevice(name: "Printer", address: deviceAddress!),
        orderId: orderSave["orderId"],
        orderDate: orderSave["orderDate"],
        customerName: _customerController.text,
        items: cartState.items,
        total: cartState.total,
        paid: paid,
        change: change,
      );

      ref.read(cartProvider.notifier).clear();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Order #${orderSave["orderId"]} tersimpan & dicetak"),
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => InvoicePreviewPage(
            orderId: orderSave["orderId"],
            orderDate: orderSave["orderDate"],
            items: cartState.items,
            total: cartState.total,
            paid: paid,
            change: change,
            customer: _customerController.text,
          ),
        ),
      );

      // Navigator.pop(context);
    } catch (e) {
      debugPrint("Checkout error: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Gagal simpan / cetak")));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartState = ref.watch(cartProvider);

    return Scaffold(
      appBar: AppBar(title: const Text("Keranjang"), elevation: 1),

      body: Column(
        children: [
          // =====================================
          // LIST ITEM
          // =====================================
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: cartState.items.length,
              itemBuilder: (_, index) {
                final item = cartState.items[index];

                return FutureBuilder<Map<String, String>>(
                  future: _getVariantDisplay(item),
                  builder: (context, snapshot) {
                    final variant = snapshot.data ?? {};

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // NAMA + DETAIL
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.product.name,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.black,
                                    ),
                                  ),

                                  const SizedBox(height: 5),

                                  // VARIANT
                                  if (variant.isNotEmpty) ...[
                                    ...variant.entries.map(
                                      (e) => Text(
                                        "- ${e.value}",
                                        style: const TextStyle(
                                          color: Colors.black,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                  ],

                                  // EXTRAS
                                  if (item.extras.isNotEmpty)
                                    Text(
                                      "Extra: ${item.extras.map((e) => e.name).join(', ')}",
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontSize: 16,
                                      ),
                                    ),

                                  const SizedBox(height: 8),

                                  // HARGA PER ITEM
                                  Text(
                                    Rupiah.format(item.lineTotal),
                                    style: TextStyle(
                                      color: Colors.teal.shade700,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // BUTTON QTY
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    color: Colors.black,
                                  ),
                                  onPressed: () {
                                    ref
                                        .read(cartProvider.notifier)
                                        .updateQty(index, item.qty - 1);
                                  },
                                ),
                                Text(
                                  item.qty.toString(),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.black,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    color: Colors.black,
                                  ),
                                  onPressed: () {
                                    ref
                                        .read(cartProvider.notifier)
                                        .updateQty(index, item.qty + 1);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // =====================================
          // BAGIAN TOTAL + INPUT + ACTION BUTTON
          // =====================================
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 6,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // TOTAL
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Total",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      Rupiah.format(cartState.total),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // INPUTS
                TextField(
                  controller: _customerController,
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                  decoration: InputDecoration(
                    hintText: "Nama pelanggan (opsional)",
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: _paidController,
                  style: const TextStyle(fontSize: 16, color: Colors.black),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: "Uang bayar",
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // ==========================
                // ACTION BUTTONS
                // ==========================
                Row(
                  children: [
                    // ==== BUTTON SIMPAN TANPA PRINT ====
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: Colors.teal.shade400),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isProcessing
                            ? null
                            : () => _checkout(printReceipt: false),
                        child: _isProcessing
                            ? SizedBox(
                                height: 16,
                                width: 16,
                                child: const CircularProgressIndicator(
                                  color: Colors.teal,
                                ),
                              )
                            : const Text(
                                "Simpan",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.teal,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    // ==== BUTTON SIMPAN & CETAK (PRIORITAS) ====
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isProcessing
                            ? null
                            : () => _checkout(printReceipt: true),
                        child: _isProcessing
                            ? SizedBox(
                                height: 16,
                                width: 16,
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                "Simpan & Cetak",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
