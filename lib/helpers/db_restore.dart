import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseRestore {
  Future<String> _getDbPath() async {
    final databasesPath = await getDatabasesPath();
    return join(databasesPath, "izikasir.db");
  }

  Future<void> restoreDatabase(BuildContext context) async {
    final status = await Permission.storage.request();
    if (!status.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Izin penyimpanan dibutuhkan untuk restore"),
        ),
      );
      return;
    }

    try {
      final result = await FilePicker.platform.pickFiles(
        initialDirectory: "/storage/emulated/0/Download",
        type: FileType.any,
      );

      if (result == null) return;

      final picked = File(result.files.single.path!);
      final dbPath = await _getDbPath();

      await picked.copy(dbPath);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Restore berhasil. Restart app.")),
      );
    } catch (e) {
      print("Restore Error: $e");
    }
  }
}
