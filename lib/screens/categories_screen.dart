import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'products_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<Category> _cats = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_cats.isEmpty) setState(() => _loading = true);
    _error = null;
    try {
      await Api.instance.getCached('categories', onData: (r, _) {
        if (!mounted) return;
        setState(() {
          _cats = [for (final c in r['categories'] as List) Category.fromJson(c as Map<String, dynamic>)];
          _loading = false;
        });
      });
    } on ApiException catch (e) {
      if (mounted) setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        const TopHeader(),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.brand))
              : _error != null
                  ? ErrorRetry(_error!, _load)
                  : RefreshIndicator(
                      color: AppColors.brand,
                      onRefresh: _load,
                      child: CustomScrollView(slivers: [
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(16, 20, 16, 14),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('Categories', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.4)),
                              SizedBox(height: 2),
                              Text('Browse farm produce and products by category', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                            ]),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          sliver: SliverGrid.builder(
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.05),
                            itemCount: _cats.length,
                            itemBuilder: (_, i) {
                              final c = _cats[i];
                              return Material(
                                color: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.hair)),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => Navigator.push(context,
                                      MaterialPageRoute(builder: (_) => ProductsScreen(category: c.slug, title: c.name))),
                                  child: Column(children: [
                                    Expanded(child: SizedBox(width: double.infinity, child: NetImage(c.image))),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                      child: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                                    ),
                                  ]),
                                ),
                              );
                            },
                          ),
                        ),
                      ]),
                    ),
        ),
      ]);
}
