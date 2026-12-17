import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../state/stores.dart';
import '../widgets/common.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>();
    final fee = context.watch<StoreState>().settings.deliveryFee;
    final lines = cart.lines;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Your cart', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.4)),
          if (lines.isNotEmpty)
            Text('${lines.length} item${lines.length == 1 ? '' : 's'} ready for checkout',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted, fontWeight: FontWeight.w400)),
        ]),
      ),
      body: lines.isEmpty
          ? EmptyState(Icons.shopping_bag_outlined, 'Your cart is empty', 'Fresh produce from Nigerian farms is a tap away.',
              action: SizedBox(width: 200, child: PrimaryButton('Browse products', onPressed: () => context.read<NavState>().go(1))))
          : RefreshIndicator(
              color: AppColors.brand,
              onRefresh: cart.sync,
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
                if (cart.notice != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                    decoration: BoxDecoration(color: const Color(0xFFFFF7E6), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFFE2A8))),
                    child: Row(children: [
                      Expanded(child: Text(cart.notice!, style: const TextStyle(fontSize: 12.5))),
                      IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.close, size: 18), onPressed: cart.dismissNotice),
                    ]),
                  ),
                for (final l in lines)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.hair)),
                    child: Row(children: [
                      ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 72, height: 72, child: NetImage(l.product.image, cacheWidth: 220))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(l.product.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, height: 1.25)),
                          const SizedBox(height: 2),
                          Text('${money(l.product.price)} / ${l.product.unit}', style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                          const SizedBox(height: 8),
                          Row(children: [
                            QtyStepper(value: l.qty, onMinus: () => cart.change(l.product.id, -1), onPlus: () => cart.change(l.product.id, 1)),
                            const Spacer(),
                            Text(money(l.total), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                          ]),
                        ]),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.sand),
                        onPressed: () => cart.remove(l.product.id),
                      ),
                    ]),
                  ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.hair)),
                  child: Column(children: [
                    _sum('Subtotal', money(cart.subtotal)),
                    const SizedBox(height: 8),
                    _sum('Delivery fee', money(fee)),
                    const Divider(height: 24),
                    _sum('Total', money(cart.subtotal + fee), bold: true),
                  ]),
                ),
                const SizedBox(height: 16),
                PrimaryButton('Checkout', icon: Icons.lock_outline_rounded,
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen()))),
              ]),
            ),
    );
  }

  Widget _sum(String k, String v, {bool bold = false}) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(k, style: TextStyle(color: bold ? AppColors.ink : AppColors.muted, fontWeight: bold ? FontWeight.w700 : FontWeight.w400, fontSize: bold ? 16 : 14)),
        Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600, fontSize: bold ? 18 : 14)),
      ]);
}
