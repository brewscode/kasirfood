import 'package:flutter/material.dart';
import 'package:kasirfood/helpers/rupiah.dart';
import '../db/db_helper.dart';
import '../models/models.dart';

class VariantPickerDialog extends StatefulWidget {
  final int productId;

  const VariantPickerDialog({super.key, required this.productId});

  @override
  State<VariantPickerDialog> createState() => _VariantPickerDialogState();
}

class _VariantPickerDialogState extends State<VariantPickerDialog> {
  List<Map<String, dynamic>> variantGroups = [];
  Map<int, int> selectedVariants = {}; // group → option

  List<Extra> allExtras = [];
  Set<int> selectedExtras = {};

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final db = await DbHelper.instance.database;

    final vData = await DbHelper.instance.getProductVariantData(
      widget.productId,
    );
    variantGroups = vData;

    for (var g in vData) {
      final gId = g["group"]["id"];
      final options = g["options"] as List<Map<String, dynamic>>;
      if (options.isNotEmpty) {
        selectedVariants[gId] = options.first["id"];
      }
    }

    final extraLinks = await db.query(
      "product_extra_options",
      where: "product_id = ?",
      whereArgs: [widget.productId],
    );

    if (extraLinks.isNotEmpty) {
      final extraIds = extraLinks.map((e) => e["extra_id"] as int).toList();

      final rows = await db.query(
        "extras",
        where: "id IN (${List.filled(extraIds.length, '?').join(',')})",
        whereArgs: extraIds,
      );

      allExtras = rows.map((e) => Extra.fromMap(e)).toList();
    }

    setState(() {});
  }

  double getVariantTotal() {
    double t = 0;
    for (var g in variantGroups) {
      final gId = g["group"]["id"];
      final optId = selectedVariants[gId];
      if (optId == null) continue;

      final opts = g["options"] as List<Map<String, dynamic>>;
      final opt = opts.firstWhere((o) => o["id"] == optId);

      t += (opt["price"] as num).toDouble();
    }
    return t;
  }

  double getExtrasTotal() {
    double t = 0;
    for (var ex in allExtras) {
      if (selectedExtras.contains(ex.id)) t += ex.price;
    }
    return t;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        "Pilih Varian & Extras",
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: MediaQuery.of(context).size.height * 0.55,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ============ VARIANTS ============
              ...variantGroups.map((g) {
                final gId = g["group"]["id"];
                final gName = g["group"]["name"];
                final options = g["options"] as List<Map<String, dynamic>>;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      gName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),

                    ...options.map((o) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: selectedVariants[gId] == o["id"]
                                ? Colors.teal
                                : Colors.grey.shade300,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: RadioListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          activeColor: Colors.teal,
                          title: Text(
                            o["price"] > 0
                                ? "${o["name"]}  (+${Rupiah.format(o["price"])})"
                                : o["name"],
                            style: const TextStyle(fontSize: 16),
                          ),
                          value: o["id"],
                          groupValue: selectedVariants[gId],
                          onChanged: (v) {
                            setState(() => selectedVariants[gId] = v as int);
                          },
                        ),
                      );
                    }),

                    const SizedBox(height: 14),
                  ],
                );
              }),

              // ============ EXTRAS ============
              if (allExtras.isNotEmpty) ...[
                const Text(
                  "Tambahan",
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 6),

                ...allExtras.map((ex) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: CheckboxListTile(
                      activeColor: Colors.teal,
                      title: Text(
                        "${ex.name} (+${Rupiah.format(ex.price)})",
                        style: const TextStyle(fontSize: 16),
                      ),
                      value: selectedExtras.contains(ex.id),
                      onChanged: (v) {
                        setState(() {
                          if (v == true) {
                            selectedExtras.add(ex.id!);
                          } else {
                            selectedExtras.remove(ex.id);
                          }
                        });
                      },
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            "Batal",
            style: TextStyle(color: Colors.teal, fontSize: 16),
          ),
        ),

        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () {
            Navigator.pop(context, {
              "selected": selectedVariants,
              "variantTotal": getVariantTotal(),
              "extras": allExtras
                  .where((ex) => selectedExtras.contains(ex.id))
                  .toList(),
              "extrasTotal": getExtrasTotal(),
            });
          },
          child: const Text(
            "Tambah",
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
      ],
    );
  }
}
