import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_printer/flutter_bluetooth_printer.dart';
import 'package:kasirfood/printer_prefs.dart';
import 'package:permission_handler/permission_handler.dart';

class PrinterSelectPage extends StatefulWidget {
  const PrinterSelectPage({super.key});

  @override
  State<PrinterSelectPage> createState() => _PrinterSelectPageState();
}

class _PrinterSelectPageState extends State<PrinterSelectPage> {
  List<dynamic> devices = [];
  bool scanning = true;
  dynamic selectedDevice;

  @override
  void initState() {
    super.initState();
    initPermissionsAndScan();
    // startScan();
  }

  Future<void> initPermissionsAndScan() async {
    await requestBtPermissions();
    startScan();
  }

  Future<void> requestBtPermissions() async {
    await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.bluetoothAdvertise,
      Permission.locationWhenInUse,
    ].request();
  }

  StreamSubscription? _scanSub;

  Future<bool> isBluetoothReady() async {
    var status = await Permission.bluetooth.status;
    var scan = await Permission.bluetoothScan.status;

    // Jika bt permission ditolak → bluetooth tidak aktif
    if (!status.isGranted || !scan.isGranted) return false;

    // Info: plugin tidak punya bluetoothIsOn, jadi kita anggap ON jika permission OK
    return true;
  }

  /// Scan Bluetooth Printer
  Future<void> startScan() async {
    setState(() {
      scanning = true;
      devices = [];
    });

    await requestBtPermissions();
    if (!await isBluetoothReady()) {
      setState(() => scanning = false);
      return;
    }

    await _scanSub?.cancel();

    final found = <dynamic>{}; // gunakan Set agar tidak duplikat

    _scanSub = FlutterBluetoothPrinter.discovery.listen(
      (event) {
        if (event is DiscoveryResult) {
          for (var d in event.devices) {
            found.add(d); // simpan semuanya
          }
          if (mounted) {
            setState(() => devices = found.toList());
          }
        }
      },
      onError: (err) {
        print("Discovery error: $err");
      },
    );

    // biarkan scan berjalan 3 detik penuh
    await Future.delayed(const Duration(seconds: 3));

    // selesai scan
    _scanSub?.cancel();

    if (mounted) {
      setState(() => scanning = false);
    }
  }

  Future<void> selectDevice(dynamic device) async {
    selectedDevice = device;
    await PrinterPrefs.savePrinter(device.name ?? "Unknown", device.address!);

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Printer dipilih: ${device.name}")));

    Navigator.pop(context, device);
  }

  @override
  void dispose() {
    _scanSub?.cancel(); // aman cancel saat keluar halaman
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Pilih Printer Bluetooth"),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: startScan),
        ],
      ),

      body: scanning
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text("Mencari perangkat..."),
                ],
              ),
            )
          : devices.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.print_disabled,
                    size: 60,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Tidak ada perangkat ditemukan",
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: startScan,
                    icon: const Icon(Icons.refresh),
                    label: const Text("Scan Ulang"),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: devices.length,
              itemBuilder: (context, i) {
                final d = devices[i];

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => selectDevice(d),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.print,
                            color: Colors.blue.shade700,
                            size: 36,
                          ),
                          const SizedBox(width: 14),

                          // Device name & address
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.name ?? "Unknown Device",
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  d.address ?? "-",
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const Icon(
                            Icons.arrow_forward_ios,
                            size: 18,
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
