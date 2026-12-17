import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/config.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../screens/product_detail_screen.dart';
import '../screens/products_screen.dart';
import '../screens/search_screen.dart';
import '../state/stores.dart';

class NetImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  /// Pictures are shrunk to this width when decoded and when saved on the phone,
  /// which makes lists scroll smoothly and reloads instantly.
  final int cacheWidth;
  const NetImage(this.url, {super.key, this.fit = BoxFit.cover, this.cacheWidth = 600});

  Widget _ph() => Container(
      color: AppColors.soft, alignment: Alignment.center, child: const Text('🧺', style: TextStyle(fontSize: 30)));

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return _ph();
    return CachedNetworkImage(
      imageUrl: url!, fit: fit, width: double.infinity, height: double.infinity,
      memCacheWidth: cacheWidth, maxWidthDiskCache: 1000,
      fadeInDuration: const Duration(milliseconds: 120), fadeOutDuration: const Duration(milliseconds: 60),
      placeholder: (_, __) => Container(color: AppColors.soft),
      errorWidget: (_, __, ___) => _ph(),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  const PrimaryButton(this.label, {super.key, this.onPressed, this.loading = false, this.icon});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 54,
        width: double.infinity,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.brand,
            disabledBackgroundColor: AppColors.brand.withValues(alpha: .45),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: .1),
          ),
          onPressed: loading ? null : onPressed,
          child: loading
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                  Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                ]),
        ),
      );
}

class ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorRetry(this.message, this.onRetry, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off_rounded, size: 44, color: AppColors.sand),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ]),
        ),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final Widget? action;
  const EmptyState(this.icon, this.title, this.sub, {super.key, this.action});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.soft, border: Border.all(color: AppColors.hair)),
              child: Icon(icon, size: 36, color: AppColors.sand),
            ),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ]),
        ),
      );
}

class SectionHead extends StatelessWidget {
  final String title;
  final String? link;
  final VoidCallback? onLink;
  const SectionHead(this.title, {super.key, this.link, this.onLink});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -.2)),
          if (link != null)
            GestureDetector(
              onTap: onLink,
              child: Text(link!, style: const TextStyle(color: AppColors.brand, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
        ]),
      );
}

class QtyStepper extends StatelessWidget {
  final double value;
  final VoidCallback onMinus, onPlus;
  const QtyStepper({super.key, required this.value, required this.onMinus, required this.onPlus});

  Widget _b(IconData i, VoidCallback f) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(width: 38, height: 38, child: Icon(i, size: 18)),
      );

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: AppColors.field, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _b(Icons.remove, onMinus),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 34),
            child: Text(qtyText(value), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          _b(Icons.add, onPlus),
        ]),
      );
}

/// Same card as the website: image area 140 high (object-fit: cover), compact text below,
/// and the card grows to fit its text, so nothing can ever overflow.
class ProductCard extends StatelessWidget {
  final Product p;
  /// true = home-page look (style.css): orange price + orange chip. false = shop pages (premium.css).
  final bool brand;
  const ProductCard(this.p, {super.key, this.brand = false});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(brand ? 8 : 16), side: brand ? BorderSide.none : const BorderSide(color: AppColors.hair)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: p.slug))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 140,
              width: double.infinity,
              child: Stack(fit: StackFit.expand, children: [
                NetImage(p.image, cacheWidth: 500),
                if (p.hasSale)
                  Positioned(
                    left: 8, bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: brand ? AppColors.brand : AppColors.ink, borderRadius: BorderRadius.circular(brand ? 20 : 6)),
                      child: Text('-${p.discountPct}%', style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800)),
                    ),
                  ),
                if (!p.inStock)
                  Positioned(
                    right: 8, top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
                      child: const Text('Out of stock', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.red)),
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: Padding(
                padding: brand ? const EdgeInsets.fromLTRB(10, 8, 10, 10) : const EdgeInsets.fromLTRB(12, 11, 12, 13),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name,
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: brand ? 12.5 : 13.5, fontWeight: brand ? FontWeight.w800 : FontWeight.w600, height: 1.3)),
                  const SizedBox(height: 2),
                  Text(p.unit, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: brand ? 10.5 : 11.5, color: brand ? AppColors.muted : AppColors.sand)),
                  const SizedBox(height: 4),
                  const Spacer(),
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Flexible(
                        child: Text(money(p.price),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, fontWeight: brand ? FontWeight.w800 : FontWeight.w700, color: brand ? AppColors.brand : AppColors.ink))),
                    if (p.hasSale) ...[
                      const SizedBox(width: 5),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(money(p.oldPrice!),
                            style: const TextStyle(fontSize: 10.5, color: Color(0xFFBBBBBB), decoration: TextDecoration.lineThrough)),
                      ),
                    ],
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      );
}

/// 2-column product grid as a sliver. Each row is as tall as its tallest card (like the website's CSS grid).
class ProductGridSliver extends StatelessWidget {
  final List<Product> items;
  final bool brand;
  const ProductGridSliver(this.items, {super.key, this.brand = false});

  @override
  Widget build(BuildContext context) {
    final pad = brand ? 8.0 : 14.0, gap = brand ? 10.0 : 12.0;
    final rows = (items.length + 1) ~/ 2;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(pad, 0, pad, 12),
      sliver: SliverList.separated(
        itemCount: rows,
        separatorBuilder: (_, __) => SizedBox(height: gap),
        itemBuilder: (_, r) {
          final a = items[r * 2];
          final b = r * 2 + 1 < items.length ? items[r * 2 + 1] : null;
          return IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: ProductCard(a, brand: brand)),
              SizedBox(width: gap),
              Expanded(child: b == null ? const SizedBox.shrink() : ProductCard(b, brand: brand)),
            ]),
          );
        },
      ),
    );
  }
}

/// Logo + search + the green "call to order" strip, like the website's top bar.
class TopHeader extends StatelessWidget {
  /// Website: the home page has an orange call bar, other pages a dark-green one.
  final bool orangeBar;
  const TopHeader({super.key, this.orangeBar = false});
  @override
  Widget build(BuildContext context) {
    final call = context.watch<StoreState>().settings.callNumber;
    return Material(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.hair))),
            child: Row(children: [
              Image.asset('assets/img/logo.png', height: 34),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen())),
                  child: Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: AppColors.field, borderRadius: BorderRadius.circular(14)),
                    child: const Row(children: [
                      Icon(Icons.search, size: 19, color: Color(0xFFAAAAAA)),
                      SizedBox(width: 8),
                      Expanded(
                          child: Text('Search rice, yam, palm oil…',
                              overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: AppColors.sand))),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          Container(
            width: double.infinity,
            color: orangeBar ? AppColors.brand : AppColors.forest,
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
            child: GestureDetector(
              onTap: () => launchUrl(Uri.parse('tel:$call')),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.phone_in_talk_outlined, size: 13, color: Colors.white70),
                const SizedBox(width: 6),
                const Text('CALL TO ORDER: ',
                    style: TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w500, letterSpacing: 1)),
                Text(call, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: .4)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Opens links configured in the website admin (hero slide buttons) inside the app.
void openWebLink(BuildContext context, String? link) {
  final l = (link ?? '').trim();
  void shop([Map<String, String> q = const {}]) => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => ProductsScreen(
              category: q['category'], type: q['type'], query: q['q'], onSale: q.containsKey('on_sale'), sortNew: q['sort'] == 'new')));
  if (l.isEmpty || l == '#') return shop();
  try {
    final host = Uri.parse(AppConfig.siteUrl).host;
    final isUrl = RegExp(r'^https?://', caseSensitive: false).hasMatch(l);
    if (isUrl && !l.contains(host)) {
      launchUrl(Uri.parse(l), mode: LaunchMode.externalApplication);
      return;
    }
    final uri = Uri.parse(isUrl ? l : '${AppConfig.siteUrl}/${l.replaceFirst(RegExp(r'^/+'), '')}');
    final path = uri.path.toLowerCase();
    if (path.endsWith('categories.php')) {
      context.read<NavState>().go(1);
    } else if (path.endsWith('cart.php')) {
      context.read<NavState>().go(2);
    } else if (path.endsWith('product.php') && uri.queryParameters['slug'] != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(slug: uri.queryParameters['slug']!)));
    } else {
      shop(uri.queryParameters);
    }
  } catch (_) {
    shop();
  }
}
