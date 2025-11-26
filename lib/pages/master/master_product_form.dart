import 'package:flutter/material.dart';
import '../../db/db_helper.dart';
import '../../models/models.dart';

class MasterProductForm extends StatefulWidget {
  final Product? product;

  const MasterProductForm({super.key, this.product});

  @override
  State<MasterProductForm> createState() => _MasterProductFormState();
}

class _MasterProductFormState extends State<MasterProductForm> {
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  bool hasVariants = false;

  @override
  void initState() {
    super.initState();

    final p = widget.product;
    if (p != null) {
      _nameCtrl.text = p.name;
      hasVariants = p.hasVariants;

      if (p.basePrice != null) {
        final price = p.basePrice!;
        _priceCtrl.text = price % 1 == 0
            ? price.toInt().toString()
            : price.toString();
      }
    }
  }

  Future<void> save() async {
    final name = _nameCtrl.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Nama produk wajib diisi")));
      return;
    }

    double? basePrice;

    final parsed = double.tryParse(_priceCtrl.text.trim());
    if (parsed == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Harga tidak valid")));
      return;
    }

    basePrice = parsed;

    final db = await DbHelper.instance.database;

    final product = Product(
      id: widget.product?.id,
      name: name,
      basePrice: basePrice,
      hasVariants: hasVariants,
    );

    if (widget.product == null) {
      await db.insert("products", product.toMap());
    } else {
      await db.update(
        "products",
        product.toMap(),
        where: "id = ?",
        whereArgs: [product.id],
      );
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? "Edit Produk" : "Tambah Produk")),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            // ========================
            // NAMA PRODUK
            // ========================
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: "Nama Produk",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ========================
            // SWITCH VARIANT
            // ========================
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.teal.withOpacity(0.05),
                border: Border.all(color: Colors.teal.withOpacity(0.3)),
              ),
              child: SwitchListTile(
                title: const Text(
                  "Produk punya variant?",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                value: hasVariants,
                activeColor: Colors.teal,
                onChanged: (v) {
                  setState(() => hasVariants = v);
                },
              ),
            ),

            const SizedBox(height: 20),

            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Harga Produk",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.money),
              ),
            ),

            const SizedBox(height: 20),

            // ========================
            // BUTTON SIMPAN
            // ========================
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: save,
                icon: const Icon(Icons.check, color: Colors.white),
                label: const Text(
                  "Simpan",
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
