import 'package:flutter/material.dart';
import 'package:kasirfood/helpers/db_backup.dart';
import 'package:kasirfood/helpers/db_restore.dart';
import 'package:kasirfood/pages/printer_select_page.dart';
import 'package:kasirfood/pages/settings/shop_info_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Pengaturan"),
        elevation: 1,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            "Umum",
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          _menuTile(
            icon: Icons.store,
            label: "Informasi Toko",
            subtitle: "Nama toko, alamat, nomor WA",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ShopInfoPage()),
              );
            },
          ),

          const SizedBox(height: 8),
          _menuTile(
            icon: Icons.print_rounded,
            label: "Setting Printer",
            subtitle: "Pilih printer yang digunakan",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrinterSelectPage()),
              );
            },
          ),

          const SizedBox(height: 20),

          const Text(
            "Database",
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          _menuTile(
            icon: Icons.backup,
            label: "Backup",
            subtitle: "Simpan database",
            onTap: () => DatabaseBackup().backupDatabase(context),
          ),
          const SizedBox(height: 8),

          _menuTile(
            icon: Icons.backup,
            label: "Restore",
            subtitle: "Pulihkan database",
            onTap: () => DatabaseRestore().restoreDatabase(context),
          ),
        ],
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 1,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: CircleAvatar(
          backgroundColor: Colors.teal.shade50,
          child: Icon(icon, color: Colors.teal),
        ),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
