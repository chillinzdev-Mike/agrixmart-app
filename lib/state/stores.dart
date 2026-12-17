import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';

class NavState extends ChangeNotifier {
  int index = 0;
  void go(int i) {
    index = i;
    notifyListeners();
  }
}

class StoreState extends ChangeNotifier {
  StoreSettings settings = const StoreSettings();
  Future<void> load() async {
    try {
      final r = await Api.instance.get('settings');
      settings = StoreSettings.fromJson(r['settings'] as Map<String, dynamic>);
      currencySymbol = settings.symbol;
      notifyListeners();
    } catch (_) {/* keep defaults; the home call refreshes them too */}
  }

  void apply(Map<String, dynamic> j) {
    settings = StoreSettings.fromJson(j);
    currencySymbol = settings.symbol;
    notifyListeners();
  }
}

class AuthState extends ChangeNotifier {
  final _secure = const FlutterSecureStorage();
  AppUser? user;
  bool ready = false;
  bool get loggedIn => user != null;

  Future<void> init() async {
    final t = await _secure.read(key: 'token');
    if (t != null) {
      Api.instance.token = t;
      try {
        final r = await Api.instance.get('me');
        user = AppUser.fromJson(r['user'] as Map<String, dynamic>);
      } on ApiException catch (e) {
        if (e.status == 401) await _clear();
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> _save(Map<String, dynamic> r) async {
    final t = '${r['token']}';
    Api.instance.token = t;
    await _secure.write(key: 'token', value: t);
    user = AppUser.fromJson(r['user'] as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> login(String email, String password) async =>
      _save(await Api.instance.post('login', {'email': email, 'password': password, 'device': Platform.operatingSystem}));

  Future<void> register(String name, String email, String phone, String password) async => _save(await Api.instance
      .post('register', {'name': name, 'email': email, 'phone': phone, 'password': password, 'device': Platform.operatingSystem}));

  Future<void> logout() async {
    try {
      await Api.instance.post('logout');
    } catch (_) {}
    await _clear();
  }

  Future<void> deleteAccount(String password) async {
    await Api.instance.post('delete_account', {'password': password});
    await _clear();
  }

  Future<void> _clear() async {
    Api.instance.token = null;
    user = null;
    await _secure.delete(key: 'token');
    notifyListeners();
  }
}

class CartLine {
  Product product;
  double qty;
  CartLine(this.product, this.qty);
  double get total => product.price * qty;
}

/// The cart lives on the phone. Prices are re-checked with the server when the cart opens
/// and again at checkout (the server never trusts prices sent by the app).
class CartState extends ChangeNotifier {
  final Map<int, CartLine> _lines = {};
  String? notice;

  List<CartLine> get lines => _lines.values.toList();
  int get count => _lines.length;
  bool get isEmpty => _lines.isEmpty;
  double get subtotal => _lines.values.fold(0.0, (s, l) => s + l.total);
  double qtyOf(int id) => _lines[id]?.qty ?? 0;

  double _clamp(Product p, double q) {
    var v = q < p.minQty ? p.minQty : q;
    if (p.stock > 0 && v > p.stock) v = p.stock;
    return v;
  }

  Future<void> load() async {
    final raw = (await SharedPreferences.getInstance()).getString('cart');
    if (raw == null) return;
    try {
      for (final e in jsonDecode(raw) as List) {
        final p = Product.fromJson(e['p'] as Map<String, dynamic>);
        _lines[p.id] = CartLine(p, (e['q'] as num).toDouble());
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persist() async {
    final data = [for (final l in _lines.values) {'q': l.qty, 'p': l.product.toJson()}];
    await (await SharedPreferences.getInstance()).setString('cart', jsonEncode(data));
  }

  void add(Product p, double qty) {
    final cur = _lines[p.id];
    _lines[p.id] = CartLine(p, _clamp(p, (cur?.qty ?? 0) + qty));
    _changed();
  }

  /// +1 / -1 buttons. Going below the minimum order removes the line (same as the website).
  void change(int id, double delta) {
    final l = _lines[id];
    if (l == null) return;
    final n = l.qty + delta;
    if (n < l.product.minQty - 0.0001) {
      _lines.remove(id);
    } else {
      l.qty = _clamp(l.product, n);
    }
    _changed();
  }

  void remove(int id) {
    _lines.remove(id);
    _changed();
  }

  void clear() {
    _lines.clear();
    notice = null;
    _changed();
  }

  void dismissNotice() {
    notice = null;
    notifyListeners();
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  Future<void> sync() async {
    if (_lines.isEmpty) return;
    try {
      final r = await Api.instance.post('cart_sync', {
        'items': [for (final l in _lines.values) {'product_id': l.product.id}]
      });
      final fresh = {for (final p in (r['products'] as List)) (p['id'] as num).toInt(): Product.fromJson(p as Map<String, dynamic>)};
      var removed = 0, adjusted = 0;
      for (final id in _lines.keys.toList()) {
        final np = fresh[id];
        if (np == null || np.stock <= 0) {
          _lines.remove(id);
          removed++;
          continue;
        }
        final l = _lines[id]!;
        final oldQty = l.qty, oldPrice = l.product.price;
        l.product = np;
        l.qty = _clamp(np, l.qty);
        if (l.qty != oldQty || np.price != oldPrice) adjusted++;
      }
      notice = (removed + adjusted) == 0
          ? null
          : [
              if (removed > 0) '$removed item${removed == 1 ? '' : 's'} no longer available were removed.',
              if (adjusted > 0) 'Some prices or quantities were updated.',
            ].join(' ');
      _changed();
    } catch (_) {/* offline: keep what we have; checkout re-validates on the server */}
  }
}
