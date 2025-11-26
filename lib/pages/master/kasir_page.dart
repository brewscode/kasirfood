import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kasirfood/cart/cart_provider.dart';
import 'package:kasirfood/db/db_helper.dart';
import 'package:kasirfood/helpers/rupiah.dart';
import 'package:kasirfood/models/models.dart';
import 'package:kasirfood/pages/cart_page.dart';
import '../../widgets/variant_picker_dialog.dart';

class KasirPage extends ConsumerStatefulWidget {
  const KasirPage({super.key});

  @override
  ConsumerState<KasirPage> createState() => _KasirPageState();
}

class _KasirPageState extends ConsumerState<KasirPage>
    with SingleTickerProviderStateMixin {
  final GlobalKey _cartIconKey = GlobalKey();

  List<Product> products = [];
  String searchKeyword = "";

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  Future<void> loadProducts() async {
    final db = await DbHelper.instance.database;
    final rows = await db.query("products", orderBy: "id DESC");

    setState(() {
      products = rows.map((e) => Product.fromMap(e)).toList();
    });
  }

  Future<void> _selectProduct(Product product, Offset startPosition) async {
    final hasVariant = product.hasVariants;

    Map<int, int> selectedVariants = {};
    double variantTotal = 0;
    List<Extra> extras = [];

    if (hasVariant) {
      final result = await showDialog(
        context: context,
        builder: (_) => VariantPickerDialog(productId: product.id!),
      );

      if (result == null) return;

      selectedVariants = result["selected"] ?? {};
      variantTotal = result["variantTotal"] ?? 0;
      extras = result["extras"] ?? [];
    }

    ref
        .read(cartProvider.notifier)
        .add(
          product,
          selectedVariants: selectedVariants,
          variantTotal: variantTotal,
          extras: extras,
        );

    // BARU jalankan animasi (setelah sukses add)
    _runAddToCartAnimation(startPosition);
  }

  Offset _getCheckoutButtonPosition() {
    RenderBox? box =
        _cartIconKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return Offset(0, 0);

    return box.localToGlobal(Offset.zero);
  }

  void _runAddToCartAnimation(Offset startPosition) {
    final overlay = Overlay.of(context);
    if (overlay == null) return;

    final endPosition = _getCheckoutButtonPosition();
    late OverlayEntry entry; // ← declare dulu

    entry = OverlayEntry(
      builder: (_) {
        return _AnimatedFlyIcon(
          start: startPosition,
          end: endPosition,
          onFinish: () => entry.remove(),
        );
      },
    );

    overlay.insert(entry);
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);

    final filteredProducts = products
        .where((p) => p.name.toLowerCase().contains(searchKeyword))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text("Kasir")),

      body: Column(
        children: [
          // ===== SEARCH BAR PREMIUM STYLE =====
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Cari produk...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey.shade100,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.teal, width: 1.4),
                ),
              ),
              onChanged: (v) => setState(() => searchKeyword = v.toLowerCase()),
            ),
          ),

          // ====== GRID PRODUK PREMIUM ======
          Expanded(
            child: filteredProducts.isEmpty
                ? const Center(
                    child: Text(
                      "Produk tidak ditemukan",
                      style: TextStyle(fontSize: 16),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.95,
                        ),
                    itemCount: filteredProducts.length,
                    itemBuilder: (_, i) {
                      final p = filteredProducts[i];
                      return Builder(
                        builder: (cellContext) {
                          return InkWell(
                            onTap: () async {
                              // Ambil posisi global tile produk
                              final box =
                                  cellContext.findRenderObject() as RenderBox;
                              final pos = box.localToGlobal(Offset.zero);

                              // Panggil add + animasi DI DALAM _selectProduct
                              await _selectProduct(p, pos);
                            },
                            child: _productTile(p),
                          );
                        },
                      );
                    },
                  ),
          ),

          const SizedBox(height: 25),
        ],
      ),

      floatingActionButton: cart.items.isNotEmpty
          ? FloatingActionButton.extended(
              key: _cartIconKey,
              backgroundColor: Colors.teal,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CartPage()),
                );
              },
              label: Text(
                "Checkout (${cart.items.length})",
                style: const TextStyle(fontSize: 16, color: Colors.white),
              ),
              icon: const Icon(Icons.shopping_bag, color: Colors.white),
            )
          : SizedBox.shrink(key: _cartIconKey),
    );
  }
}

// ==================================================
// UI CARD PRODUK (lebih premium & profesional)
// ==================================================
Widget _productTile(Product p) {
  return Container(
    padding: EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
      border: Border.all(color: Colors.grey.shade200),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.fastfood, size: 50, color: Colors.teal),
        const SizedBox(height: 8),

        Text(
          p.name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),

        const SizedBox(height: 6),

        if (!p.hasVariants)
          Text(
            Rupiah.format(p.basePrice ?? 0),
            style: TextStyle(
              color: Colors.teal.shade700,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.teal.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              "Pilih Variant",
              style: TextStyle(
                color: Colors.teal,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
      ],
    ),
  );
}

class _AnimatedFlyIcon extends StatefulWidget {
  final Offset start;
  final Offset end;
  final VoidCallback onFinish;

  const _AnimatedFlyIcon({
    required this.start,
    required this.end,
    required this.onFinish,
  });

  @override
  State<_AnimatedFlyIcon> createState() => _AnimatedFlyIconState();
}

class _AnimatedFlyIconState extends State<_AnimatedFlyIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _curve;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );

    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic);

    _controller.forward().then((_) => widget.onFinish());
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (_, child) {
        final dx =
            widget.start.dx + (widget.end.dx - widget.start.dx) * _curve.value;
        final dy =
            widget.start.dy +
            (widget.end.dy - widget.start.dy) * _curve.value -
            (100 * (1 - (_curve.value * 2 - 1).abs())); // efek parabola

        return Positioned(left: dx, top: dy, child: child!);
      },
      child: const Icon(Icons.check_circle, size: 32, color: Colors.teal),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
