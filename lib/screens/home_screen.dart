import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api.dart';
import '../core/css.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/stores.dart';
import '../widgets/common.dart';
import 'products_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<HeroSlide> _slides = [];
  List<Product> _featured = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_featured.isEmpty) setState(() => _loading = true);
    _error = null;
    try {
      // saved copy shows instantly, the fresh copy replaces it a moment later
      await Api.instance.getCached('home', onData: (r, fromCache) {
        if (!mounted) return;
        context.read<StoreState>().apply(r['settings'] as Map<String, dynamic>);
        setState(() {
          _slides = [for (final s in r['slides'] as List) HeroSlide.fromJson(s as Map<String, dynamic>)];
          _featured = [for (final p in r['featured'] as List) Product.fromJson(p as Map<String, dynamic>)];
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
  Widget build(BuildContext context) {
    return Column(children: [
      const TopHeader(orangeBar: true),
      Expanded(
        child: _loading && _featured.isEmpty
            ? const Center(child: CircularProgressIndicator(color: AppColors.brand))
            : _error != null && _featured.isEmpty
                ? ErrorRetry(_error!, _load)
                : RefreshIndicator(
                    color: AppColors.brand,
                    onRefresh: _load,
                    child: CustomScrollView(slivers: [
                      SliverToBoxAdapter(child: HeroSlider(slides: _slides)),
                      const SliverToBoxAdapter(child: _Banners()),
                      SliverToBoxAdapter(
                        child: SectionHead('🧺 Featured products', link: 'See all',
                            onLink: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductsScreen()))),
                      ),
                      if (_featured.isEmpty)
                        const SliverToBoxAdapter(
                            child: Padding(padding: EdgeInsets.all(40), child: Center(child: Text('No products yet. Check back soon.'))))
                      else
                        ProductGridSliver(_featured, brand: true),
                      const SliverToBoxAdapter(child: SizedBox(height: 16)),
                    ]),
                  ),
      ),
    ]);
  }
}

class HeroSlider extends StatefulWidget {
  final List<HeroSlide> slides;
  const HeroSlider({super.key, required this.slides});
  @override
  State<HeroSlider> createState() => _HeroSliderState();
}

// Same fallback the website uses when no hero slides exist in the admin
const _fallbackBg = 'https://images.unsplash.com/photo-1500937386664-56d1dfef3854?w=900&q=80';

class _HeroSliderState extends State<HeroSlider> {
  final _ctrl = PageController();
  Timer? _timer;
  int _cur = 0;

  late final HeroSlide _fallback = HeroSlide(
      title: 'Fresh From Farm', subtitle: 'Raw & processed agric produce, delivered', btnText: 'Shop Now', btnBg: '#fff', btnColor: '#e84e0f',
      bgColor: '#0d1b4b', bgImage: _fallbackBg, overlay: 'linear-gradient(90deg,rgba(217,67,16,.9) 0%,rgba(217,67,16,.4) 100%)');

  List<HeroSlide> get _slides => widget.slides.isNotEmpty ? widget.slides : [_fallback];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_ctrl.hasClients || _slides.length < 2) return;
      _ctrl.animateToPage((_cur + 1) % _slides.length, duration: const Duration(milliseconds: 450), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides;
    return Column(children: [
      // full-width, square-cornered, like the website hero
      SizedBox(
        height: 176,
        child: PageView.builder(
          controller: _ctrl,
          itemCount: slides.length,
          onPageChanged: (i) => setState(() => _cur = i),
          itemBuilder: (_, i) => _Slide(slides[i]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < slides.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == _cur ? 18 : 6, height: 6,
              decoration: BoxDecoration(color: i == _cur ? AppColors.brand : AppColors.hair, borderRadius: BorderRadius.circular(3)),
            ),
        ]),
      ),
    ]);
  }
}

class _Slide extends StatelessWidget {
  final HeroSlide s;
  const _Slide(this.s);
  @override
  Widget build(BuildContext context) {
    final bg = parseCssColor(s.bgColor) ?? const Color(0xFF0D1B4B);
    final grad = parseCssGradient(s.overlay) ?? const LinearGradient(colors: [Color(0xE6D94310), Color(0x66D94310)]);
    final btnBg = parseCssColor(s.btnBg) ?? Colors.white;
    final btnFg = parseCssColor(s.btnColor) ?? AppColors.brandDeep;
    return Container(
      color: bg,
      child: Stack(fit: StackFit.expand, children: [
        if (s.bgImage != null)
          ColorFiltered(colorFilter: ColorFilter.mode(bg, BlendMode.multiply), child: NetImage(s.bgImage, cacheWidth: 900)),
        DecoratedBox(decoration: BoxDecoration(gradient: grad)),
        if (s.bigNumber != null)
          Positioned(
            right: 12, bottom: -18,
            child: Text(s.bigNumber!,
                style: TextStyle(fontSize: 120, fontWeight: FontWeight.w900, color: Colors.white.withValues(alpha: .12), height: 1)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
          child: Row(children: [
            Expanded(
              flex: 6,
              // FittedBox shrinks the text block if a slide has lots of content, so it can never overflow
              child: LayoutBuilder(
                builder: (_, c) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: c.maxWidth,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      if (s.tag != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .2), borderRadius: BorderRadius.circular(20)),
                          child: Text(s.tag!, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: .5)),
                        ),
                      Text(s.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.15)),
                      if (s.subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(s.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.white.withValues(alpha: .92), fontSize: 12.5, height: 1.3)),
                      ],
                      if (s.priceLabel != null) ...[
                        const SizedBox(height: 6),
                        Text('Deal price', style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 10)),
                        Text(s.priceLabel!, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                      ],
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () => openWebLink(context, s.btnLink),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(color: btnBg, borderRadius: BorderRadius.circular(22)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(s.btnText ?? 'Shop Now', style: TextStyle(color: btnFg, fontSize: 12.5, fontWeight: FontWeight.w700)),
                            const SizedBox(width: 5),
                            Icon(Icons.arrow_forward_rounded, size: 14, color: btnFg),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
            if (s.decoImage != null) Expanded(flex: 4, child: NetImage(s.decoImage, fit: BoxFit.contain, cacheWidth: 500)),
          ]),
        ),
      ]),
    );
  }
}

/// The two promo cards: purple + orange gradients exactly like the website home page
/// (.bc-1 / .bc-2 in style.css). Height follows the content, so they cannot overflow.
class _Banners extends StatelessWidget {
  const _Banners();

  Widget _card(BuildContext context, {required String eyebrow, required String main, required String sub, required String tag,
      required IconData deco, required List<Color> colors, required String type}) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductsScreen(type: type))),
        child: Container(
          constraints: const BoxConstraints(minHeight: 124),
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(children: [
            Positioned(right: -6, bottom: -8, child: Icon(deco, size: 70, color: Colors.white.withValues(alpha: .16))),
            Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(eyebrow, style: TextStyle(color: Colors.white.withValues(alpha: .78), fontSize: 8.5, fontWeight: FontWeight.w700, letterSpacing: .9)),
              const SizedBox(height: 4),
              Text(main, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, height: 1.12)),
              const SizedBox(height: 5),
              Text(sub, style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 10.5)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .22), borderRadius: BorderRadius.circular(20)),
                child: Text(tag, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _card(context,
                eyebrow: 'DIRECT FROM FARMERS', main: 'Buy Raw\nProduce\nIn Bulk', sub: 'Save more on large orders', tag: 'No Middlemen',
                deco: Icons.grass_rounded, colors: const [Color(0xFF7C3AED), Color(0xFF4C1D95)], type: 'raw'),
            const SizedBox(width: 12),
            _card(context,
                eyebrow: 'READY TO USE', main: 'Processed\nFarm\nProducts', sub: 'Flours, oils & more', tag: 'Shop Now',
                deco: Icons.inventory_2_rounded, colors: const [AppColors.brand, AppColors.brandDeep], type: 'processed'),
          ]),
        ),
      );
}
