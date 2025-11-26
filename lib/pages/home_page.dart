import 'package:flutter/material.dart';
import 'package:kasirfood/pages/master/kasir_page.dart';
import 'package:kasirfood/pages/settings/setting_page.dart';
import 'package:kasirfood/repositories/shop_repository.dart';
import 'master/master_products_page.dart';
import 'master/master_variant_page.dart';
import 'master/master_extras_page.dart';
import 'reports/sales_report_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String namaToko = "";

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    final data = await ShopRepository.getSettings();
    setState(() {
      namaToko = data["name"];
    });
  }

  @override
  Widget build(BuildContext context) {
    final menus = [
      _MenuItem(
        title: "Kasir",
        icon: Icons.point_of_sale,
        color: Colors.teal,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const KasirPage()),
          );
        },
      ),
      _MenuItem(
        title: "Produk",
        icon: Icons.inventory_2_rounded,
        color: Colors.blue,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MasterProductsPage()),
          );
        },
      ),
      _MenuItem(
        title: "Variant",
        icon: Icons.layers,
        color: Colors.orange,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MasterVariantPage()),
          );
        },
      ),
      _MenuItem(
        title: "Extras",
        icon: Icons.add_box_rounded,
        color: Colors.purple,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MasterExtrasPage()),
          );
        },
      ),
      _MenuItem(
        title: "Riwayat Penjualan",
        icon: Icons.history_rounded,
        color: Colors.brown,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SalesReportPage()),
          );
        },
      ),
      _MenuItem(
        title: "Pengaturan",
        icon: Icons.settings_rounded,
        color: Colors.red,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsPage()),
          );
        },
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.teal,
        centerTitle: true,
        title: Text(
          namaToko,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 21,
          ),
        ),
      ),

      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- HEADER SECTION ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.teal,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: const Text(
              "Selamat datang! 🎉\nKelola semua menu di bawah ini.",
              style: TextStyle(fontSize: 16, color: Colors.white, height: 1.4),
            ),
          ),

          const SizedBox(height: 16),

          // --- GRID MENU SECTION ---
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                itemCount: menus.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (_, i) => _buildMenuCard(context, menus[i]),
              ),
            ),
          ),

          const SizedBox(height: 25),
        ],
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context, _MenuItem item) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: item.onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black12.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: item.color.withOpacity(0.15),
                child: Icon(item.icon, size: 36, color: item.color),
              ),
              const SizedBox(height: 12),
              Text(
                item.title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: item.color.shade700,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuItem {
  final String title;
  final IconData icon;
  final MaterialColor color;
  final VoidCallback onTap;

  _MenuItem({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}
