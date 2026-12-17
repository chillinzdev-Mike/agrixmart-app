import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../state/stores.dart';
import '../widgets/common.dart';
import 'order_result_screen.dart';
import 'payment_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _email, _phone, _address, _city, _state;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthState>().user;
    _name = TextEditingController(text: u?.fullName ?? '');
    _email = TextEditingController(text: u?.email ?? '');
    _phone = TextEditingController(text: u?.phone ?? '');
    _address = TextEditingController(text: u?.address ?? '');
    _city = TextEditingController(text: u?.city ?? '');
    _state = TextEditingController(text: u?.state ?? '');
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address, _city, _state]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pay() async {
    if (!_form.currentState!.validate()) return;
    final cart = context.read<CartState>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await Api.instance.post('checkout', {
        'name': _name.text.trim(), 'email': _email.text.trim(), 'phone': _phone.text.trim(),
        'address': _address.text.trim(), 'city': _city.text.trim(), 'state': _state.text.trim(),
        'items': [for (final l in cart.lines) {'product_id': l.product.id, 'qty': l.qty}],
      });
      if (!mounted) return;
      final ref = '${r['order_ref']}';
      final total = (r['total'] as num).toDouble();
      setState(() => _busy = false);
      final paid = await Navigator.push<bool>(
          context, MaterialPageRoute(fullscreenDialog: true, builder: (_) => PaymentScreen(link: '${r['payment_link']}', orderRef: ref)));
      if (!mounted) return;
      if (paid == true) cart.clear();
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => OrderResultScreen(paid: paid == true, orderRef: ref, total: total)));
    } on ApiException catch (e) {
      if (mounted) setState(() {
        _busy = false;
        _error = e.message;
      });
      if (e.status == 422) cart.sync(); // stock/price changed: refresh the cart behind this screen
    }
  }

  Widget _f(String label, TextEditingController c,
          {TextInputType? type, bool required = true, int lines = 1, String? Function(String?)? validator, List<String>? hints}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.muted)),
          ),
          TextFormField(
            controller: c, keyboardType: type, maxLines: lines, autofillHints: hints,
            validator: validator ?? (required ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null : null),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartState>();
    final fee = context.watch<StoreState>().settings.deliveryFee;
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout', style: TextStyle(fontWeight: FontWeight.w700))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 30), children: [
          const Text('Tell us where to deliver, then pay securely to confirm your order.',
              style: TextStyle(color: AppColors.muted, fontSize: 13.5)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.hair)),
            child: Column(children: [
              for (final l in cart.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 40, height: 40, child: NetImage(l.product.image, cacheWidth: 120))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l.product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        Text('${qtyText(l.qty)} × ${l.product.unit}', style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                      ]),
                    ),
                    Text(money(l.total), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ]),
                ),
              const Divider(height: 18),
              _sum('Subtotal', money(cart.subtotal)),
              const SizedBox(height: 6),
              _sum('Delivery fee', money(fee)),
              const SizedBox(height: 6),
              _sum('Total', money(cart.subtotal + fee), bold: true),
            ]),
          ),
          const SizedBox(height: 22),
          const Text('CONTACT', style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700, color: AppColors.sand)),
          const SizedBox(height: 10),
          _f('Full name', _name, hints: const [AutofillHints.name]),
          _f('Email', _email, type: TextInputType.emailAddress, hints: const [AutofillHints.email],
              validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid email'),
          _f('Phone', _phone, type: TextInputType.phone, hints: const [AutofillHints.telephoneNumber]),
          const SizedBox(height: 6),
          const Text('DELIVERY', style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700, color: AppColors.sand)),
          const SizedBox(height: 10),
          _f('Address', _address, lines: 2, hints: const [AutofillHints.fullStreetAddress]),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _f('City', _city, required: false)),
            const SizedBox(width: 12),
            Expanded(child: _f('State', _state, required: false)),
          ]),
          if (_error != null)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFECACA))),
              child: Text(_error!, style: const TextStyle(color: AppColors.red, fontSize: 13)),
            ),
          PrimaryButton('Pay ${money(cart.subtotal + fee)}', icon: Icons.lock_outline_rounded, loading: _busy, onPressed: _pay),
          const SizedBox(height: 10),
          const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.lock_outline_rounded, size: 13, color: AppColors.sand),
            SizedBox(width: 6),
            Text('Secure payment with Flutterwave', style: TextStyle(fontSize: 12, color: AppColors.sand)),
          ]),
        ]),
      ),
    );
  }

  Widget _sum(String k, String v, {bool bold = false}) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(k, style: TextStyle(color: bold ? AppColors.ink : AppColors.muted, fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
        Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600, fontSize: bold ? 16 : 14)),
      ]);
}
