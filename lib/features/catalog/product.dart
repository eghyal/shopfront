import '../../core/erp.dart';

enum PurchaseState {
  unavailable,
  quote,
  unverified,
  belowMinimum,
  aboveStock,
  invalid,
  ready,
}

class Product {
  Product(this.data)
    : id =
          identifier(data['id'] ?? data['item_id']) ??
          (throw const ShopError('Produk belum dapat dibaca.'));

  final Json data;
  final String id;

  String get name => displayText(data['name'] ?? data['item_name']) ?? 'Produk';
  String? get code => displayText(data['code'] ?? data['item_code']);
  String? get uom => displayText(data['uom']);
  String? get category => displayText(data['category']);
  String? get specification =>
      displayText(data['specification'] ?? data['description']);
  bool get published =>
      data['is_active'] != false &&
      data['is_published'] != false &&
      data['is_active'] != 0 &&
      data['is_published'] != 0 &&
      data['deleted_at'] == null;
  num? get listPrice => number(data['unit_price']);
  num? get price {
    final base = listPrice;
    if (base == null || base <= 0) return null;
    final promo = number(data['promo_price']);
    return promo != null && promo > 0 ? promo : base;
  }

  int get minimum {
    final moq = number(data['moq']);
    return moq != null && moq > 0 ? moq.ceil() : 1;
  }

  String get priceLabel => quoteOnly
      ? 'Penawaran'
      : price == null || uom == null
      ? 'Cek harga'
      : rupiah(price!);
  String get ratingLabel {
    final rating = number(data['rating']);
    return rating == null
        ? 'Belum dinilai'
        : '${rating.toStringAsFixed(1)} (${data['review_count'] ?? 0})';
  }

  num? get stock => number(data['available_qty']);
  bool get quoteOnly =>
      data['availability_type'] == 'MAKE_TO_ORDER' ||
      data['fulfillment_type'] == 'MAKE_TO_ORDER' ||
      data['fulfillment_mode'] == 'MAKE_TO_ORDER' ||
      (listPrice != null && listPrice! <= 0);

  List<String> get gallery {
    final gallery = data['gallery_urls'];
    final values = [
      if (gallery is List) ...gallery.map(displayText).nonNulls,
      ?displayText(data['image_url'] ?? data['photo_url']),
    ];
    return values.toSet().toList();
  }

  PurchaseState purchase(int? qty) {
    if (!published) return PurchaseState.unavailable;
    if (quoteOnly) return PurchaseState.quote;
    if (stock == null || price == null || uom == null) {
      return PurchaseState.unverified;
    }
    if (stock! < minimum) return PurchaseState.quote;
    if (qty == null || qty <= 0) return PurchaseState.invalid;
    if (qty < minimum) return PurchaseState.belowMinimum;
    if (qty > stock!) return PurchaseState.aboveStock;
    final multiple = number(data['qty_multiple']);
    if (multiple != null && multiple > 0 && qty % multiple != 0) {
      return PurchaseState.invalid;
    }
    return PurchaseState.ready;
  }

  String explain(PurchaseState state) => switch (state) {
    PurchaseState.unavailable => 'Produk ini sudah tidak dijual.',
    PurchaseState.quote =>
      quoteOnly
          ? 'Dibuat sesuai pesanan'
          : 'Stok di bawah minimum pembelian. Minta penawaran.',
    PurchaseState.unverified => 'Harga, satuan atau stok belum terverifikasi.',
    PurchaseState.belowMinimum => 'Minimum pembelian $minimum ${uom ?? ''}.',
    PurchaseState.aboveStock =>
      'Tersedia ${stock ?? ''} ${uom ?? ''}. Ubah jumlah atau minta penawaran.',
    PurchaseState.invalid =>
      'Gunakan jumlah bulat positif sesuai kelipatan pembelian.',
    PurchaseState.ready => 'Siap stok',
  };

  static int? quantity(String value) {
    if (!RegExp(r'^[0-9]+$').hasMatch(value.trim())) return null;
    return int.tryParse(value.trim());
  }
}

class Catalog {
  const Catalog(this.erp);
  final Erp erp;

  Future<(List<Product>, List<String>)> list({
    String query = '',
    String? category,
    String sort = 'popular',
    bool featured = false,
  }) async {
    final result = await erp.get(
      '/api/shop/products',
      query: {
        if (query.isNotEmpty) 'q': query,
        'category': ?category,
        'sort': sort,
        if (featured) 'featured': 'true',
      },
    );
    if (result['data'] is! List) {
      throw const ShopError('Katalog belum bisa dimuat.');
    }
    final rows = objects(result['data'])
        .map(Product.new)
        .where((p) => p.published)
        .toList();
    final raw = result['categories'];
    final categories = raw is List
        ? raw
              .map((e) => displayText(e is Map ? e['name'] : e))
              .nonNulls
              .toSet()
              .toList()
        : <String>[];
    return (rows, categories);
  }

  Future<Product> detail(String id) async {
    final result = await erp.get('/api/shop/products/${segment(id)}');
    final product = Product(
      object(result['data'] ?? result['product'] ?? result),
    );
    if (product.id != id || !product.published) {
      throw const ShopError('Produk ini sudah tidak dijual.', status: 404);
    }
    return product;
  }
}
