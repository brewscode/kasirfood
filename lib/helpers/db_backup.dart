import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:permission_handler/permission_handler.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseBackup {
  Future<String> _getDbPath() async {
    final databasesPath = await getDatabasesPath();
    return join(databasesPath, "izikasir.db");
  }

  Future<void> backupDatabase(BuildContext context) async {
    // 1. Cek dan minta permission storage
    final status = await Permission.storage.request();

    if (!status.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Izin penyimpanan dibutuhkan untuk backup"),
        ),
      );
      return;
    }

    try {
      final dbPath = await _getDbPath();

      final downloads = Directory("/storage/emulated/0/Download");
      if (!await downloads.exists()) {
        await downloads.create(recursive: true);
      }

      final backupPath =
          "${downloads.path}/izikasir_backup_${DateTime.now().millisecondsSinceEpoch}.db";

      await File(dbPath).copy(backupPath);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Backup tersimpan di folder Download")),
      );
    } catch (e) {
      print("Backup error: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Gagal backup ke Download")));
    }
  }
}
