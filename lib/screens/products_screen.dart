import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class ProductsScreen extends StatefulWidget {
  final String? category, type, query, title;
  final bool onSale, sortNew;
  const ProductsScreen({super.key, this.category, this.type, this.query, this.title, this.onSale = false, this.sortNew = false});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _scroll = ScrollController();
  final List<Product> _items = [];
  List<Category> _cats = [];
  String? _cat, _type;
  late bool _sale;
  int _page = 1;
  bool _more = true, _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cat = widget.category;
    _type = widget.type;
    _sale = widget.onSale;
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 500 && _more && !_loading) _load();
    });
    _loadCats();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadCats() async {
    try {
      final r = await Api.instance.get('categories');
      if (mounted) setState(() => _cats = [for (final c in r['categories'] as List) Category.fromJson(c as Map<String, dynamic>)]);
    } catch (_) {}
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    final first = reset || _items.isEmpty;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _page = 1;
        _more = true;
      }
    });
    final q = {
      'page': first ? '1' : '$_page',
      if (_cat != null) 'category': _cat!,
      if (_type != null) 'type': _type!,
      if (_sale) 'on_sale': '1',
      if (widget.sortNew) 'sort': 'new',
      if ((widget.query ?? '').isNotEmpty) 'q': widget.query!,
    };
    void apply(Map<String, dynamic> r, {required bool replace}) {
      if (!mounted) return;
      setState(() {
        if (replace) _items.clear();
        _items.addAll([for (final p in r['products'] as List) Product.fromJson(p as Map<String, dynamic>)]);
        _more = r['has_more'] == true;
        _page = (replace ? 1 : _page) + 1;
      });
    }

    try {
      if (first) {
        // first page: saved copy instantly, fresh copy right after
        await Api.instance.getCached('products', query: q, onData: (r, _) => apply(r, replace: true));
      } else {
        apply(await Api.instance.get('products', query: q), replace: false);
      }
    } on ApiException catch (e) {
      if (mounted) _error = e.message;
    }
    if (mounted) setState(() => _loading = false);
  }

  Widget _chip(String label, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: on,
          onSelected: (_) => tap(),
          showCheckmark: false,
          labelStyle: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: on ? Colors.white : AppColors.ink),
          selectedColor: AppColors.ink,
          backgroundColor: Colors.white,
          side: const BorderSide(color: AppColors.hair),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final catName = _cats.where((c) => c.slug == _cat).map((c) => c.name).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? catName ?? 'Shop', style: const TextStyle(fontWeight: FontWeight.w700))),
      body: CustomScrollView(controller: _scroll, slivers: [
        SliverToBoxAdapter(
          child: Column(children: [
            SizedBox(
              height: 52,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 10, 8, 6), children: [
                _chip('All', _cat == null, () {
                  _cat = null;
                  _load(reset: true);
                }),
                for (final c in _cats)
                  _chip(c.name, _cat == c.slug, () {
                    _cat = c.slug;
                    _load(reset: true);
                  }),
              ]),
            ),
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 0, 8, 6), children: [
                _chip('Raw & processed', _type == null, () {
                  _type = null;
                  _load(reset: true);
                }),
                _chip('Raw', _type == 'raw', () {
                  _type = 'raw';
                  _load(reset: true);
                }),
                _chip('Processed', _type == 'processed', () {
                  _type = 'processed';
                  _load(reset: true);
                }),
                _chip('On sale', _sale, () {
                  _sale = !_sale;
                  _load(reset: true);
                }),
              ]),
            ),
          ]),
        ),
        if (_items.isEmpty && !_loading && _error == null)
          const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(Icons.search_off_rounded, 'Nothing found', 'Try another category or filter.'))
        else
          ProductGridSliver(_items),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: _error != null
                ? ErrorRetry(_error!, _load)
                : _loading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.brand))
                    : const SizedBox.shrink(),
          ),
        ),
      ]),
    );
  }
}
