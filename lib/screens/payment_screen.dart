import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../core/api.dart';
import '../core/theme.dart';

/// Shows the Flutterwave hosted checkout. Flutterwave redirects to the website's
/// flutterwave_callback.php, which verifies the payment with Flutterwave and marks the
/// order paid (and sends the emails) exactly like the web checkout. When that page has
/// loaded we ask the API for the order status and close with true/false.
class PaymentScreen extends StatefulWidget {
  final String link, orderRef;
  const PaymentScreen({super.key, required this.link, required this.orderRef});
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late final WebViewController _web;
  bool _loading = true, _checking = false;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() => _loading = true);
        },
        onPageFinished: (url) {
          if (mounted) setState(() => _loading = false);
          if (url.contains('flutterwave_callback.php')) _finish();
        },
        onNavigationRequest: (req) {
          final u = Uri.tryParse(req.url);
          // bank apps / USSD style links open outside the WebView
          if (u != null && !['http', 'https', 'about', 'data', 'blob'].contains(u.scheme)) {
            launchUrl(u, mode: LaunchMode.externalApplication);
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(widget.link));
  }

  Future<void> _finish({int tries = 4}) async {
    if (_checking) return;
    _checking = true;
    if (mounted) setState(() => _loading = true);
    var paid = false;
    for (var i = 0; i < tries && !paid; i++) {
      try {
        final o = (await Api.instance.get('order_status', query: {'ref': widget.orderRef}))['order'] as Map;
        paid = o['payment_status'] == 'paid';
        if (!paid && o['payment_status'] == 'failed') break;
      } catch (_) {}
      if (!paid && i < tries - 1) await Future.delayed(const Duration(seconds: 2));
    }
    if (mounted) Navigator.pop(context, paid);
  }

  Future<void> _close() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Leave payment?'),
        content: const Text('If you already paid, we will check your payment now. Otherwise your order will stay unpaid.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Stay')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Leave', style: TextStyle(color: AppColors.red))),
        ],
      ),
    );
    if (leave == true) _finish(tries: 1);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _close();
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Secure payment', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            leading: IconButton(icon: const Icon(Icons.close), onPressed: _close),
          ),
          body: Stack(children: [
            WebViewWidget(controller: _web),
            if (_loading) const LinearProgressIndicator(minHeight: 2, color: AppColors.brand, backgroundColor: Colors.transparent),
          ]),
        ),
      );
}
