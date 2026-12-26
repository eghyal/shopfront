import 'package:material_ui/material_ui.dart';

import '../../core/erp.dart';
import '../../core/shop.dart';
import '../../core/ui.dart';
import '../auth/auth_page.dart';
import '../catalog/catalog_page.dart';
import '../catalog/product.dart';
import '../checkout/checkout_page.dart';

import 'package:url_launcher/url_launcher.dart';

Future<void> openCart(BuildContext context) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Tutup keranjang',
  barrierColor: const Color(0x66000000),
  transitionDuration: ShopMotion.duration(context, ShopMotion.enter),
  transitionBuilder: (_, a, _, child) => SlideTransition(
    position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(
      CurvedAnimation(
        parent: a,
        curve: ShopMotion.curve,
        reverseCurve: Curves.easeIn,
      ),
    ),
    child: child,
  ),
  pageBuilder: (context, _, _) => Align(
    alignment: Alignment.centerRight,
    child: SizedBox(
      width: (MediaQuery.sizeOf(context).width * .90).clamp(0.0, 460.0),
      child: const ClipRRect(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(24)),
        child: CartPage(),
      ),
    ),
  ),
);

class CartIcon extends StatelessWidget {
  const CartIcon({super.key});
  @override
  Widget build(BuildContext context) {
    final count = ShopScope.of(context).cart.length;
    return IconButton(
      tooltip: 'Keranjang, $count jenis produk',
      onPressed: () => openCart(context),
      icon: Badge(
        isLabelVisible: count > 0,
        label: AnimatedSwitcher(
          duration: ShopMotion.duration(context, ShopMotion.fast),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: Text(count > 99 ? '99+' : '$count', key: ValueKey(count)),
        ),
        child: const Icon(Icons.shopping_bag_outlined),
      ),
    );
  }
}

class CartPage extends StatefulWidget {
  const CartPage({super.key});
  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final _catalog = <String, Product?>{};
  final _errors = <String, int?>{};
  final _fields = <String, TextEditingController>{};
  final _lastSaved = <String, int>{};
  bool _loading = false, _opening = false;
  final _removing = <String>{};
  String? _loadedOwner;
  String? _covered;
  List<Json> _snapshot = [];

  Future<void> _openBrowserShop(Uri web) async {
    try {
      if (await launchUrl(web, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The browser may be missing or unavailable.
    }
    if (mounted) {
      notice(
        context,
        'Toko belum bisa dibuka. Coba lagi setelah browser siap.',
      );
    }
  }

  Future<void> _load({List<Json>? snapshot}) async {
    final shop = ShopScope.read(context);
    final owner = shop.owner;
    final rows = [...shop.cart, ...?snapshot];
    final ids = rows.map((row) => row['item_id'] as String).toSet();
    final repository = Catalog(shop.erp);
    final items = <String, Product?>{};
    final errors = <String, int?>{};
    setState(() {
      _loading = true;
      _covered = shop.cart.map((row) => row['item_id']).join('|');
      _loadedOwner = owner;
    });
    final iterator = ids.iterator;
    Future<void> worker() async {
      while (iterator.moveNext()) {
        final id = iterator.current;
        try {
          items[id] = await repository.detail(id);
        } on ShopError catch (e) {
          errors[id] = e.status;
        }
      }
    }

    await Future.wait(List.generate(4, (_) => worker()));
    if (!mounted) return;
    if (shop.owner != owner) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = false;
      _catalog
        ..clear()
        ..addAll(items);
      _errors
        ..clear()
        ..addAll(errors);
      if (snapshot != null) _snapshot = snapshot;
    });
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _checkout({bool recoveryOnly = false}) async {
    final shop = ShopScope.read(context);
    if (!shop.available('checkout') || !shop.available('durable_operations')) {
      return;
    }
    setState(() => _opening = true);
    try {
      if (await requireCustomer(context) && mounted) {
        if (shop.guestMerged) {
          shop.guestMerged = false;
          notice(
            context,
            'Keranjang tamu digabung. Periksa jumlah sebelum melanjutkan.',
          );
          await _load();
          return;
        }
        if (!shop.available('checkout') ||
            !shop.available('durable_operations')) {
          notice(context, 'Pemesanan belum diaktifkan oleh ERP.');
          return;
        }
        if (mounted) {
          await push(
            context,
            CheckoutPage(
              owner: shop.owner,
              recoveryOnly: recoveryOnly,
              estimatedPrices: {
                for (final entry in _catalog.entries)
                  entry.key: ?entry.value?.price,
              },
            ),
          );
        }
        if (mounted) await _load();
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _save(String id, int qty) async {
    try {
      await ShopScope.read(context).setQty(id, qty);
    } catch (e) {
      if (mounted) notice(context, messageFor(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final rows = shop.cart;
    final owner = shop.owner;
    final nativeCheckout =
        shop.available('checkout') && shop.available('durable_operations');
    final browserShop = nativeCheckout
        ? null
        : shop.erp.origin?.resolve('/shop');
    final coverage = rows.map((row) => row['item_id']).join('|');
    if (!_loading &&
        (_loadedOwner != owner || _covered != coverage && _snapshot.isEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_loading) {
          if (_loadedOwner != ShopScope.read(context).owner) _snapshot = [];
          _load();
        }
      });
    }
    final snapshot = objects(shop.customer?['cart_snapshot']);
    final restore = _loadedOwner == owner ? _snapshot : const <Json>[];
    var valid = rows.isNotEmpty && !_loading && _loadedOwner == owner;
    num total = 0;
    final tiles = <Widget>[];
    for (final row in rows) {
      final id = row['item_id'] as String;
      final saved = row['qty'] as int;
      final fieldKey = '$owner/$id';
      final field = _fields.putIfAbsent(
        fieldKey,
        () => TextEditingController(text: '$saved'),
      );
      final previousSaved = _lastSaved[fieldKey];
      _lastSaved[fieldKey] = saved;
      final updateField =
          previousSaved != null &&
          previousSaved != saved &&
          Product.quantity(field.text) == previousSaved;
      if (updateField) {
        final oldText = field.text;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted ||
              ShopScope.read(context).owner != owner ||
              _lastSaved[fieldKey] != saved ||
              field.text != oldText) {
            return;
          }
          setState(() {
            field.value = TextEditingValue(
              text: '$saved',
              selection: TextSelection.collapsed(offset: '$saved'.length),
            );
          });
        });
      }
      final product = _loadedOwner == owner ? _catalog[id] : null;
      final qty = Product.quantity(field.text);
      final state = product?.purchase(qty);
      if (state != PurchaseState.ready || qty != saved) valid = false;
      if (product?.price case final price?) {
        if (state == PurchaseState.ready) total += price * qty!;
      }
      Future<void> remove() async {
        if (shop.owner != owner || !_removing.add(fieldKey)) return;
        try {
          await shop.setQty(id, null);
          if (!context.mounted || shop.owner != owner) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Produk dihapus.'),
              action: SnackBarAction(
                label: MediaQuery.textScalerOf(context).scale(14) > 22
                    ? 'Batal'
                    : 'Urungkan',
                onPressed: () {
                  if (mounted &&
                      shop.owner == owner &&
                      !shop.cart.any((row) => row['item_id'] == id)) {
                    field.text = '$saved';
                    _save(id, saved);
                  }
                },
              ),
            ),
          );
        } catch (error) {
          if (context.mounted && shop.owner == owner) {
            notice(context, messageFor(error));
          }
        } finally {
          _removing.remove(fieldKey);
        }
      }

      tiles.add(
        Dismissible(
          key: ValueKey(fieldKey),
          direction: ShopMotion.reduced(context)
              ? DismissDirection.none
              : DismissDirection.endToStart,
          movementDuration: MotionTokens.fast,
          background: Container(
            alignment: AlignmentDirectional.centerEnd,
            padding: const EdgeInsetsDirectional.only(end: 24),
            color: brandRed,
            child: const Icon(Icons.delete_outline, color: Colors.white),
          ),
          // SQLite owns row removal. A failed write leaves the original row in place.
          confirmDismiss: (_) async {
            await remove();
            return false;
          },
          child: Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox.square(
                      dimension: 80,
                      child: ProductPhoto(
                        shop.erp.mediaUri(product?.gallery.firstOrNull),
                        productName: product?.name,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product?.name ?? 'Produk $id',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          if (product != null &&
                              product.price != null &&
                              !product.quoteOnly &&
                              product.uom != null)
                            Text('${rupiah(product.price!)} / ${product.uom}'),
                          if (state == PurchaseState.ready)
                            MotionNumber(product!.price! * qty!, rupiah),
                          if (product == null)
                            Text(
                              _errors[id] == 404
                                  ? 'Produk sudah tidak dijual.'
                                  : 'Katalog belum terverifikasi.',
                            ),
                          if (state != null && state != PurchaseState.ready)
                            Text(product!.explain(state)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus produk',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: remove,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                QuantityField(
                  controller: field,
                  unit: product?.uom,
                  changed: () {
                    final parsed = Product.quantity(field.text);
                    setState(() {});
                    if (parsed != null && parsed > 0) _save(id, parsed);
                  },
                ),
                if (product != null)
                  TextButton(
                    onPressed: () => push(context, ProductPage(id)),
                    child: const Text('Lihat produk'),
                  ),
                const Divider(),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Keranjang')),
      body: Panel(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (shop.guestMerged)
                const Text(
                  'Draf tamu sudah digabung. Periksa jumlah sebelum checkout.',
                ),
              if (snapshot.isNotEmpty && restore.isEmpty)
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => _load(
                          snapshot: snapshot
                              .where(
                                (row) =>
                                    row['item_id'] is String &&
                                    row['qty'] is int,
                              )
                              .toList(),
                        ),
                  child: const Text('Tinjau draf dari ERP'),
                ),
              if (restore.isNotEmpty) ...[
                const Text(
                  'Periksa jumlah draf dari ERP sebelum menggunakannya.',
                ),
                for (final row in restore)
                  Text(
                    '${_catalog[row['item_id']]?.name ?? row['item_id']} · ${row['qty']}',
                  ),
                TextButton(
                  onPressed:
                      restore.every(
                        (row) =>
                            _catalog[row['item_id']]?.purchase(
                              row['qty'] as int,
                            ) ==
                            PurchaseState.ready,
                      )
                      ? () async {
                          await shop.store.replaceCart(owner, restore);
                          if (!mounted || shop.owner != owner) return;
                          for (final field in _fields.entries.where(
                            (entry) => entry.key.startsWith('$owner/'),
                          )) {
                            final item = field.key.substring(owner.length + 1);
                            final row = _snapshot
                                .where((row) => row['item_id'] == item)
                                .firstOrNull;
                            if (row != null) field.value.text = '${row['qty']}';
                          }
                          setState(() => _snapshot = []);
                          await shop.refreshCart();
                        }
                      : null,
                  child: const Text('Gunakan isi draf ERP'),
                ),
                TextButton(
                  onPressed: () => setState(() => _snapshot = []),
                  child: const Text('Pertahankan draf ini'),
                ),
              ],
              if (_loading) const LinearProgressIndicator(),
              if (rows.isEmpty) ...[
                const Problem('Keranjang masih kosong.'),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Lanjut belanja'),
                ),
              ],
              ...tiles,
              if (rows.isNotEmpty && browserShop != null)
                const Text(
                  'Keranjang aplikasi tersimpan di perangkat ini. '
                  'Pilih produk kembali di browser sebelum checkout.',
                ),
              if (shop.signedIn && shop.available('durable_operations'))
                FutureBuilder(
                  future: shop.store.pending(owner, 'checkout'),
                  builder: (context, result) => result.data == null
                      ? const SizedBox.shrink()
                      : TextButton(
                          onPressed: _opening
                              ? null
                              : () => _checkout(recoveryOnly: true),
                          child: const Text('Periksa status pemesanan'),
                        ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: rows.isEmpty
          ? null
          : ActionBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (valid)
                    MotionNumber(
                      total,
                      (n) => 'Subtotal perkiraan · ${rupiah(n)}',
                    ),
                  if (nativeCheckout)
                    PrimaryAction(
                      'Lanjut ke checkout',
                      valid ? _checkout : null,
                      busy: _opening,
                    )
                  else ...[
                    const Text('Checkout di aplikasi belum tersedia.'),
                    if (browserShop case final web?)
                      TextButton(
                        onPressed: () => _openBrowserShop(web),
                        child: const Text('Buka toko di browser'),
                      ),
                  ],
                ],
              ),
            ),
    );
  }
}
