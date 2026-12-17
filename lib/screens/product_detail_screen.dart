import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/stores.dart';
import '../widgets/common.dart';

class ProductDetailScreen extends StatefulWidget {
  final String slug;
  const ProductDetailScreen({super.key, required this.slug});
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Product? _p;
  List<Product> _related = [];
  String? _error;
  double _qty = 1;
  int _img = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await Api.instance.getCached('product', query: {'slug': widget.slug}, onData: (r, _) {
        if (!mounted) return;
        final p = Product.fromJson(r['product'] as Map<String, dynamic>);
        setState(() {
          if (_p == null) _qty = p.minQty;
          _p = p;
          _related = [for (final x in r['related'] as List) Product.fromJson(x as Map<String, dynamic>)];
        });
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _add() {
    final p = _p!;
    context.read<CartState>().add(p, _qty);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${qtyText(_qty)} ${p.unit} of ${p.name} added to your cart.'),
        action: SnackBarAction(
          label: 'View cart',
          textColor: AppColors.brand,
          onPressed: () {
            context.read<NavState>().go(2);
            Navigator.of(context).popUntil((r) => r.isFirst);
          },
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return Scaffold(
      appBar: AppBar(title: Text(p?.categoryName ?? '', style: const TextStyle(fontSize: 15, color: AppColors.muted))),
      body: _error != null
          ? ErrorRetry(_error!, _load)
          : p == null
              ? const Center(child: CircularProgressIndicator(color: AppColors.brand))
              : ListView(padding: EdgeInsets.zero, children: [
                  SizedBox(
                    height: 300,
                    child: Stack(children: [
                      PageView.builder(
                        itemCount: p.images.isEmpty ? 1 : p.images.length,
                        onPageChanged: (i) => setState(() => _img = i),
                        itemBuilder: (_, i) => NetImage(p.images.isEmpty ? null : p.images[i], cacheWidth: 1000),
                      ),
                      if (p.images.length > 1)
                        Positioned(
                          bottom: 12, left: 0, right: 0,
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            for (var i = 0; i < p.images.length; i++)
                              Container(
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                width: i == _img ? 18 : 6, height: 6,
                                decoration: BoxDecoration(color: i == _img ? Colors.white : Colors.white54, borderRadius: BorderRadius.circular(3)),
                              ),
                          ]),
                        ),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -.3, height: 1.2)),
                      const SizedBox(height: 10),
                      Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                        Text(money(p.price), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.5)),
                        const SizedBox(width: 6),
                        Text('per ${p.unit}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                        if (p.hasSale) ...[
                          const SizedBox(width: 10),
                          Text(money(p.oldPrice!),
                              style: const TextStyle(color: AppColors.sand, decoration: TextDecoration.lineThrough, fontSize: 14)),
                        ],
                      ]),
                      if (p.hasSale)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('You save ${money(p.oldPrice! - p.price)} on every ${p.unit}',
                              style: const TextStyle(color: AppColors.green, fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Icon(Icons.circle, size: 9, color: !p.inStock ? AppColors.red : (p.lowStock ? AppColors.amber : AppColors.green)),
                        const SizedBox(width: 7),
                        Text(
                          !p.inStock
                              ? 'Currently out of stock'
                              : p.lowStock
                                  ? 'Only ${qtyText(p.stock)} ${p.unit} left'
                                  : 'In stock · ${qtyText(p.stock)} ${p.unit} available',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ]),
                      if (p.minQty > 1)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('Minimum order is ${qtyText(p.minQty)} ${p.unit}.',
                              style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                        ),
                      const SizedBox(height: 20),
                      Container(
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.hair)),
                        child: Column(children: [
                          _row('Type', p.type == 'raw' ? 'Raw produce' : 'Processed'),
                          _row('Sold per', p.unit),
                          _row('Minimum order', '${qtyText(p.minQty)} ${p.unit}'),
                          _row('Availability', p.inStock ? '${qtyText(p.stock)} ${p.unit} in stock' : 'Out of stock', last: true),
                        ]),
                      ),
                      if (p.description != null) ...[
                        const SizedBox(height: 22),
                        const Text('About this product', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text(p.description!, style: const TextStyle(color: AppColors.muted, height: 1.55, fontSize: 14)),
                      ],
                    ]),
                  ),
                  if (_related.isNotEmpty) ...[
                    const SectionHead('You may also like'),
                    SizedBox(
                      height: 262,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _related.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => SizedBox(width: 168, child: ProductCard(_related[i])),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                ]),
      bottomNavigationBar: p == null
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.hair))),
                child: Row(children: [
                  QtyStepper(
                    value: _qty,
                    onMinus: () => setState(() => _qty = (_qty - 1) < p.minQty ? p.minQty : _qty - 1),
                    onPlus: () => setState(() => _qty = (p.stock > 0 && _qty + 1 > p.stock) ? p.stock : _qty + 1),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(p.inStock ? 'Add to cart · ${money(p.price * _qty)}' : 'Out of stock',
                        icon: Icons.shopping_bag_outlined, onPressed: p.inStock ? _add : null),
                  ),
                ]),
              ),
            ),
    );
  }

  Widget _row(String k, String v, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.hair))),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(k, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          Flexible(child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
        ]),
      );
}
