import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'product_detail_screen.dart';
import 'products_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _c = TextEditingController();
  Timer? _debounce;
  List<Product> _products = [];
  List<Category> _cats = [];
  bool _popular = true, _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _run(v.trim()));
  }

  Future<void> _run(String q) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.instance.get('search', query: {'q': q});
      if (!mounted || q != _c.text.trim()) return; // ignore stale answers
      setState(() {
        _products = [for (final p in r['products'] as List) Product.fromJson(p as Map<String, dynamic>)];
        _cats = [for (final c in r['categories'] as List) Category.fromJson(c as Map<String, dynamic>)];
        _popular = r['popular'] == true;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Padding(
            padding: const EdgeInsets.only(right: 14),
            child: SizedBox(
              height: 42,
              child: TextField(
                controller: _c,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                onSubmitted: (v) => _run(v.trim()),
                decoration: InputDecoration(
                  hintText: 'Search rice, yam, palm oil…',
                  hintStyle: const TextStyle(fontSize: 14, color: AppColors.sand),
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _c.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _c.clear();
                            _run('');
                          }),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ),
        body: _error != null
            ? ErrorRetry(_error!, () => _run(_c.text.trim()))
            : ListView(children: [
                if (_loading) const LinearProgressIndicator(minHeight: 2, color: AppColors.brand, backgroundColor: Colors.transparent),
                if (_cats.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(_popular ? 'Categories' : 'Matching categories', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  SizedBox(
                    height: 44,
                    child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                      for (final c in _cats)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ActionChip(
                            label: Text(c.name),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.hair),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            onPressed: () => Navigator.push(
                                context, MaterialPageRoute(builder: (_) => ProductsScreen(category: c.slug, title: c.name))),
                          ),
                        ),
                    ]),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
                  child: Text(_popular ? 'Popular right now' : 'Products', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                if (!_loading && _products.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(32), child: Center(child: Text('No products match your search.', style: TextStyle(color: AppColors.muted)))),
                for (final p in _products)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    leading: ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 52, height: 52, child: NetImage(p.image, cacheWidth: 160))),
                    title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text(p.categoryName ?? (p.type == 'raw' ? 'Raw' : 'Processed'), style: const TextStyle(fontSize: 12)),
                    trailing: Text(money(p.price), style: const TextStyle(fontWeight: FontWeight.w700)),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: p.slug))),
                  ),
                const SizedBox(height: 24),
              ]),
      );
}
