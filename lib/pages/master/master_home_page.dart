import 'package:flutter/material.dart';
import 'master_products_page.dart';

class MasterHomePage extends StatelessWidget {
  const MasterHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Master Data")),
      body: ListView(
        children: [
          ListTile(
            title: const Text("Produk"),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MasterProductsPage()),
              );
            },
          ),
        ],
      ),
    );
  }
}
