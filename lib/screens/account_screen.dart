import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/stores.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  List<OrderSummary> _orders = [];
  bool _loading = false;
  String? _error;
  int? _loadedFor;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id = context.watch<AuthState>().user?.id;
    if (id != _loadedFor) {
      _loadedFor = id;
      if (id == null) {
        _orders = [];
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) => _load());
      }
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.instance.get('orders');
      if (mounted) setState(() {
        _orders = [for (final o in r['orders'] as List) OrderSummary.fromJson(o as Map<String, dynamic>)];
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _delete() async {
    final pw = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete your account?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('This permanently removes your login and saved details. Past orders are kept for our records. Enter your password to confirm.',
              style: TextStyle(fontSize: 13.5, height: 1.45)),
          const SizedBox(height: 14),
          TextField(controller: pw, obscureText: true, decoration: const InputDecoration(hintText: 'Password')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete', style: TextStyle(color: AppColors.red))),
        ],
      ),
    );
    final password = pw.text;
    pw.dispose();
    if (ok != true || !mounted) return;
    try {
      await context.read<AuthState>().deleteAccount(password);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your account has been deleted.')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Color _chip(String v) => switch (v) {
        'paid' || 'delivered' => AppColors.green,
        'shipped' || 'processing' => const Color(0xFF2563EB),
        'pending' => AppColors.amber,
        'failed' || 'cancelled' || 'refunded' => AppColors.red,
        _ => AppColors.muted,
      };

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final call = context.watch<StoreState>().settings.callNumber;
    if (!auth.ready) return const Center(child: CircularProgressIndicator(color: AppColors.brand));
    final user = auth.user;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(toolbarHeight: 72, title: const Text('My account', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.4))),
        body: EmptyState(Icons.person_outline_rounded, 'Welcome to Agrixmart', 'Log in to track orders and check out faster.',
            action: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(width: 220, child: PrimaryButton('Log in', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())))),
              TextButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                  child: const Text('Create an account', style: TextStyle(color: AppColors.brand, fontWeight: FontWeight.w600))),
            ])),
      );
    }

    final spent = _orders.where((o) => o.paymentStatus == 'paid').fold(0.0, (s, o) => s + o.total);
    return Scaffold(
      appBar: AppBar(toolbarHeight: 72, title: const Text('My account', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.4))),
      body: RefreshIndicator(
        color: AppColors.brand,
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            CircleAvatar(radius: 28, backgroundColor: AppColors.forest,
                child: Text(user.initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18))),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(user.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                Text([user.email, if (user.phone.isNotEmpty) user.phone].join(' · '),
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
              ]),
            ),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            _stat('Orders', '${_orders.length}'),
            const SizedBox(width: 12),
            _stat('Total spent', money(spent)),
          ]),
          const SizedBox(height: 22),
          const Text('Your orders', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (_loading && _orders.isEmpty)
            const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: AppColors.brand)))
          else if (_error != null && _orders.isEmpty)
            ErrorRetry(_error!, _load)
          else if (_orders.isEmpty)
            const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(child: Text('No orders yet. Your orders will show up here.', style: TextStyle(color: AppColors.muted))))
          else
            for (final o in _orders)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.hair)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Flexible(child: Text(o.ref, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
                    Text(niceDate(o.createdAt), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ]),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, children: [_pill('Payment: ${o.paymentStatus}', _chip(o.paymentStatus)), _pill('Order: ${o.orderStatus}', _chip(o.orderStatus))]),
                  const SizedBox(height: 8),
                  Text(o.items.map((i) => '${i.name} × ${qtyText(i.qty)}').join(', '),
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4)),
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerRight, child: Text(money(o.total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                ]),
              ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => launchUrl(Uri.parse('tel:$call')),
            icon: const Icon(Icons.phone_in_talk_outlined, size: 18),
            label: Text('Call to order  $call'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.hair), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => context.read<AuthState>().logout(),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.hair), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            child: const Text('Log out'),
          ),
          TextButton(onPressed: _delete, child: const Text('Delete my account', style: TextStyle(color: AppColors.red, fontSize: 13))),
        ]),
      ),
    );
  }

  Widget _stat(String k, String v) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.hair)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 2),
            Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ]),
        ),
      );

  Widget _pill(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w600)),
      );
}
