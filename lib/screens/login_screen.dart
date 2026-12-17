import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../state/stores.dart';
import '../widgets/common.dart';

class _AuthForm extends StatefulWidget {
  final bool register;
  const _AuthForm({required this.register});
  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _email = TextEditingController(), _phone = TextEditingController(), _pass = TextEditingController();
  bool _busy = false, _hide = true;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthState>();
    try {
      if (widget.register) {
        await auth.register(_name.text.trim(), _email.text.trim(), _phone.text.trim(), _pass.text);
      } else {
        await auth.login(_email.text.trim(), _pass.text);
      }
      if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
    } on ApiException catch (e) {
      if (mounted) setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Widget _field(String label, TextEditingController c, {TextInputType? type, bool pass = false, String? Function(String?)? v}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(left: 2, bottom: 6),
              child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.muted))),
          TextFormField(
            controller: c, keyboardType: type, obscureText: pass && _hide,
            autofillHints: pass ? [widget.register ? AutofillHints.newPassword : AutofillHints.password] : null,
            decoration: InputDecoration(
                suffixIcon: pass
                    ? IconButton(icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20), onPressed: () => setState(() => _hide = !_hide))
                    : null),
            validator: v ?? (x) => (x == null || x.trim().isEmpty) ? 'Required' : null,
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final reg = widget.register;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.fromLTRB(22, 10, 22, 30), children: [
            Center(child: Image.asset('assets/img/logo.png', height: 62)),
            const SizedBox(height: 18),
            Text(reg ? 'Create your account' : 'Welcome back', textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.4)),
            const SizedBox(height: 4),
            Text(reg ? 'Join Agrixmart to buy fresh produce and processed goods' : 'Log in to track orders and check out faster',
                textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
            const SizedBox(height: 24),
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFECACA))),
                child: Text(_error!, style: const TextStyle(color: AppColors.red, fontSize: 13)),
              ),
            if (reg) _field('Full name', _name),
            _field('Email', _email, type: TextInputType.emailAddress,
                v: (x) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((x ?? '').trim()) ? null : 'Enter a valid email'),
            if (reg) _field('Phone', _phone, type: TextInputType.phone),
            _field('Password', _pass, pass: true, v: (x) => (x == null || x.length < (reg ? 6 : 1)) ? (reg ? 'At least 6 characters' : 'Required') : null),
            const SizedBox(height: 4),
            PrimaryButton(reg ? 'Create account' : 'Log in', loading: _busy, onPressed: _submit),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(reg ? 'Already have an account? ' : "Don't have an account? ", style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
              GestureDetector(
                onTap: () => Navigator.pushReplacement(context,
                    MaterialPageRoute(builder: (_) => reg ? const LoginScreen() : const RegisterScreen())),
                child: Text(reg ? 'Log in' : 'Sign up', style: const TextStyle(color: AppColors.brand, fontWeight: FontWeight.w700, fontSize: 13.5)),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) => const _AuthForm(register: false);
}

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});
  @override
  Widget build(BuildContext context) => const _AuthForm(register: true);
}
