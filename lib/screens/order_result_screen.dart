import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../state/stores.dart';
import '../widgets/common.dart';

class OrderResultScreen extends StatelessWidget {
  final bool paid;
  final String orderRef;
  final double total;
  const OrderResultScreen({super.key, required this.paid, required this.orderRef, required this.total});

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.read<AuthState>().loggedIn;
    void home(int tab) {
      context.read<NavState>().go(tab);
      Navigator.of(context).popUntil((r) => r.isFirst);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) home(0);
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 92, height: 92,
                decoration: BoxDecoration(shape: BoxShape.circle, color: (paid ? AppColors.green : AppColors.amber).withValues(alpha: .12)),
                child: Icon(paid ? Icons.check_rounded : Icons.error_outline_rounded, size: 48, color: paid ? AppColors.green : AppColors.amber),
              ),
              const SizedBox(height: 20),
              Text(paid ? 'Order confirmed' : 'Payment issue', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                paid
                    ? 'Payment confirmed! Your order is now being processed.'
                    : 'We could not confirm your payment. If you were charged, contact support with your order reference.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, height: 1.5),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.hair)),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Order ref', style: TextStyle(color: AppColors.muted)),
                    SelectableText(orderRef, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ]),
                  const Divider(height: 22),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Total', style: TextStyle(fontWeight: FontWeight.w700)),
                    Text(money(total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  ]),
                ]),
              ),
              const SizedBox(height: 26),
              PrimaryButton('Continue shopping', onPressed: () => home(0)),
              if (paid && loggedIn)
                TextButton(onPressed: () => home(3), child: const Text('View my orders', style: TextStyle(color: AppColors.brand, fontWeight: FontWeight.w600))),
              if (!paid) TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back to cart')),
            ]),
          ),
        ),
      ),
    );
  }
}
