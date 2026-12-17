double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
String? _s(dynamic v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

class Product {
  final int id;
  final String slug, name, unit, type;
  final String? description, image, categoryName, categorySlug;
  final double price, stock, minQty;
  final double? oldPrice;
  final List<String> gallery;
  final bool featured;

  Product({
    required this.id, required this.slug, required this.name, required this.unit, required this.type,
    required this.price, required this.stock, required this.minQty, required this.gallery, required this.featured,
    this.description, this.image, this.categoryName, this.categorySlug, this.oldPrice,
  });

  bool get hasSale => oldPrice != null && oldPrice! > price && price > 0;
  int get discountPct => hasSale ? (((oldPrice! - price) / oldPrice!) * 100).round() : 0;
  bool get inStock => stock > 0;
  bool get lowStock => inStock && stock <= minQty * 3;
  List<String> get images => [if (image != null) image!, ...gallery.where((g) => g != image)];

  factory Product.fromJson(Map<String, dynamic> j) {
    final min = _d(j['min_qty']);
    return Product(
      id: _i(j['id']),
      slug: '${j['slug'] ?? ''}',
      name: '${j['name'] ?? ''}',
      unit: _s(j['unit']) ?? 'kg',
      type: _s(j['type']) ?? 'raw',
      description: _s(j['description']),
      image: _s(j['image']),
      categoryName: _s(j['category_name']),
      categorySlug: _s(j['category_slug']),
      price: _d(j['price']),
      oldPrice: j['old_price'] == null ? null : _d(j['old_price']),
      stock: _d(j['stock']),
      minQty: min > 0 ? min : 1,
      gallery: [for (final g in (j['gallery'] as List? ?? const [])) '$g'],
      featured: j['featured'] == true || j['featured'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'slug': slug, 'name': name, 'unit': unit, 'type': type, 'description': description,
        'image': image, 'category_name': categoryName, 'category_slug': categorySlug, 'price': price,
        'old_price': oldPrice, 'stock': stock, 'min_qty': minQty, 'gallery': gallery, 'featured': featured,
      };
}

class Category {
  final int id;
  final String name, slug, group;
  final String? image;
  Category({required this.id, required this.name, required this.slug, required this.group, this.image});
  factory Category.fromJson(Map<String, dynamic> j) => Category(
      id: _i(j['id']), name: '${j['name'] ?? ''}', slug: '${j['slug'] ?? ''}', group: '${j['group'] ?? 'both'}', image: _s(j['image']));
}

class HeroSlide {
  final String title;
  final String? subtitle, priceLabel, bgImage, bgColor, overlay, btnText, btnLink, btnBg, btnColor, tag, decoImage, bigNumber;
  HeroSlide({required this.title, this.subtitle, this.priceLabel, this.bgImage, this.bgColor, this.overlay, this.btnText,
      this.btnLink, this.btnBg, this.btnColor, this.tag, this.decoImage, this.bigNumber});
  factory HeroSlide.fromJson(Map<String, dynamic> j) => HeroSlide(
        title: '${j['title'] ?? ''}', subtitle: _s(j['subtitle']), priceLabel: _s(j['price_label']), bgImage: _s(j['bg_image']),
        bgColor: _s(j['bg_color']), overlay: _s(j['overlay']), btnText: _s(j['btn_text']), btnLink: _s(j['btn_link']),
        btnBg: _s(j['btn_bg']), btnColor: _s(j['btn_color']), tag: _s(j['tag']), decoImage: _s(j['deco_image']), bigNumber: _s(j['big_number']),
      );
}

class AppUser {
  final int id;
  final String fullName, email, phone, address, city, state;
  AppUser({required this.id, required this.fullName, required this.email, required this.phone,
      this.address = '', this.city = '', this.state = ''});
  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
      id: _i(j['id']), fullName: '${j['full_name'] ?? ''}', email: '${j['email'] ?? ''}', phone: '${j['phone'] ?? ''}',
      address: '${j['address'] ?? ''}', city: '${j['city'] ?? ''}', state: '${j['state'] ?? ''}');
  String get initials {
    final p = fullName.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (p.isEmpty) return '?';
    return (p.first[0] + (p.length > 1 ? p.last[0] : '')).toUpperCase();
  }
}

class OrderLine {
  final String name;
  final double qty, lineTotal;
  OrderLine(this.name, this.qty, this.lineTotal);
}

class OrderSummary {
  final String ref, paymentStatus, orderStatus, createdAt;
  final double subtotal, deliveryFee, total;
  final List<OrderLine> items;
  OrderSummary({required this.ref, required this.paymentStatus, required this.orderStatus, required this.createdAt,
      required this.subtotal, required this.deliveryFee, required this.total, required this.items});
  factory OrderSummary.fromJson(Map<String, dynamic> j) => OrderSummary(
        ref: '${j['ref']}', paymentStatus: '${j['payment_status']}', orderStatus: '${j['order_status']}',
        createdAt: '${j['created_at'] ?? ''}', subtotal: _d(j['subtotal']), deliveryFee: _d(j['delivery_fee']), total: _d(j['total']),
        items: [for (final i in (j['items'] as List? ?? const [])) OrderLine('${i['name']}', _d(i['qty']), _d(i['line_total']))],
      );
}

class StoreSettings {
  final String siteName, callNumber, symbol;
  final double deliveryFee;
  const StoreSettings({this.siteName = 'Agrixmart', this.callNumber = '+2349079445605', this.symbol = '₦', this.deliveryFee = 1500});
  factory StoreSettings.fromJson(Map<String, dynamic> j) => StoreSettings(
      siteName: _s(j['site_name']) ?? 'Agrixmart', callNumber: _s(j['call_number']) ?? '+2349079445605',
      symbol: _s(j['currency_symbol']) ?? '₦', deliveryFee: _d(j['delivery_fee']));
}
