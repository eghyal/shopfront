import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/erp.dart';
import '../../core/shop.dart';
import '../../core/ui.dart';
import '../auth/auth_page.dart';
import '../cart/cart_page.dart';
import '../catalog/product.dart';
import '../checkout/checkout_page.dart';
import '../payments/payment_page.dart';
import '../rfq/rfq_page.dart';

class ShopOrder {
  const ShopOrder(this.data);
  final Json data;
  String? get number => displayText(data['order_number']);
  String? get status => displayText(data['order_status'] ?? data['status']);
  String? get payment => displayText(data['payment_status']);
  String? get production => displayText(data['production_status']);
  bool get pickup => data['delivery_method'] == 'PICKUP';
  bool get terminal => {'COMPLETED', 'CANCELLED'}.contains(status);
  bool get paid => {'PAID', 'VERIFIED'}.contains(payment);
  bool get reviewing =>
      status == 'PAYMENT_SUBMITTED' ||
      {'PAYMENT_SUBMITTED', 'AWAITING_VERIFICATION'}.contains(payment);
  bool get payable =>
      !terminal &&
      !paid &&
      !reviewing &&
      status == 'PENDING_PAYMENT' &&
      data['payment_method'] == 'TRANSFER';
  List<Json> get items => objects(data['items']);
  DateTime? get updated => DateTime.tryParse(
    displayText(data['updated_at'] ?? data['created_at']) ?? '',
  );
  String get label {
    if (status == 'CANCELLED') return 'Dibatalkan';
    if (status == 'COMPLETED') return 'Selesai';
    if (reviewing && !paid) return 'Bukti sedang diperiksa';
    if (payable ||
        (!paid &&
            status == 'PENDING_PAYMENT' &&
            {'TRANSFER_MANUAL', 'QRIS'}.contains(data['payment_method']))) {
      return 'Menunggu pembayaran';
    }
    return switch (status) {
      'PENDING_VERIFICATION' when data['payment_method'] == 'COD' =>
        'Menunggu konfirmasi toko',
      'PROCESSING' when production == 'IN_PRODUCTION' => 'Sedang diproduksi',
      'PROCESSING' => 'Sedang diproses',
      'READY_TO_SHIP' => pickup ? 'Siap diambil' : 'Siap dikirim',
      'DISPATCHED' when !pickup => 'Dalam pengiriman',
      'PAID' when paid => 'Pembayaran diterima',
      _ => 'Status perlu diperbarui',
    };
  }
}

Future<List<ShopOrder>> customerOrders(Erp erp) async {
  final result = await erp.get(
    '/api/shop/customer-orders',
    query: {'scope': 'owned'},
    private: true,
  );
  final rows = result['data'] ?? result['orders'];
  if (result['scope'] != 'owned' || rows is! List) {
    throw const ShopError('Daftar pesanan belum dapat dibaca.');
  }
  final orders = objects(rows)
      .map(ShopOrder.new)
      .where((o) => o.number != null)
      .toList();
  orders.sort(
    (a, b) => (b.updated?.millisecondsSinceEpoch ?? 0).compareTo(
      a.updated?.millisecondsSinceEpoch ?? 0,
    ),
  );
  return orders;
}

Future<ShopOrder> customerOrder(Erp erp, String order) async {
  for (final details in await customerOrders(erp)) {
    if (details.number == order) return details;
  }
  throw const ShopError('Pesanan belum dapat dibaca.');
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key, required this.visible});
  final bool visible;
  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> with WidgetsBindingObserver {
  final _search = TextEditingController();
  Timer? _timer;
  bool _foreground = true, _history = false, _loading = false;
  String? _owner, _error;
  List<ShopOrder> _orders = [];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (widget.visible &&
          _foreground &&
          !_history &&
          ModalRoute.of(context)?.isCurrent == true) {
        _load();
      }
    });
  }

  @override
  void didUpdateWidget(covariant OrdersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground &&
        widget.visible &&
        ModalRoute.of(context)?.isCurrent == true) {
      _load();
    }
  }

  Future<void> _load() async {
    final shop = ShopScope.read(context);
    if (!widget.visible ||
        !shop.signedIn ||
        !shop.available('orders') ||
        _loading) {
      return;
    }
    final owner = shop.owner;
    setState(() {
      if (_owner != owner) {
        _orders = [];
        _search.clear();
      }
      _loading = true;
      _owner = owner;
      _error = null;
    });
    try {
      final results = await customerOrders(shop.erp);
      if (mounted && shop.owner == owner) setState(() => _orders = results);
    } catch (e) {
      if (mounted && shop.owner == owner) {
        setState(() => _error = messageFor(e));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    if (!shop.signedIn) {
      return Problem(
        'Masuk untuk melihat pesanan.',
        retry: () => requireCustomer(context),
      );
    }
    if (!shop.available('orders')) {
      return const Problem('Riwayat pelanggan belum tersedia di ERP.');
    }
    if (_owner != shop.owner && widget.visible && !_loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
    final orders = _owner == shop.owner
        ? _orders
              .where(
                (order) =>
                    order.terminal == _history &&
                    order.number!.toLowerCase().contains(
                      _search.text.trim().toLowerCase(),
                    ),
              )
              .toList()
        : <ShopOrder>[];
    return Panel(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Aktif'),
                  selected: !_history,
                  onSelected: (_) => setState(() => _history = false),
                ),
                ChoiceChip(
                  label: const Text('Riwayat'),
                  selected: _history,
                  onSelected: (_) => setState(() => _history = true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ShopField(
              'Cari nomor pesanan',
              _search,
              changed: (_) => setState(() {}),
            ),
            if (_loading) const LinearProgressIndicator(),
            if (_error case final error?) Problem(error, retry: _load),
            if (orders.isEmpty && !_loading && _error == null)
              Problem(
                _history
                    ? 'Belum ada riwayat pesanan.'
                    : 'Belum ada pesanan aktif.',
              ),
            for (final order in orders)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(order.number!),
                subtitle: Text(
                  '${order.label}${number(order.data['total_amount']) == null ? '' : ' · ${rupiah(number(order.data['total_amount'])!)}'}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await push(
                    context,
                    OrderPage(number: order.number!, owner: shop.owner),
                  );
                  if (mounted) await _load();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class OrderPage extends StatefulWidget {
  const OrderPage({
    super.key,
    required this.number,
    required this.owner,
    this.created = false,
  });
  final String number, owner;
  final bool created;
  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> with WidgetsBindingObserver {
  ShopOrder? order;
  bool loading = true;
  String? error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ModalRoute.of(context)?.isCurrent == true) {
      _load();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _load() async {
    final shop = ShopScope.read(context);
    if (shop.owner != widget.owner || !shop.available('orders')) return;
    final gen = ++_generation;
    setState(() {
      loading = true;
      error = null;
      order = null;
    });
    try {
      final details = await customerOrder(shop.erp, widget.number);
      if (mounted && gen == _generation && shop.owner == widget.owner) {
        setState(() => order = details);
      }
    } on ShopError catch (e) {
      if (!mounted || gen != _generation) return;
      if (e.status == 403 || e.status == 404) {
        Navigator.maybePop(context);
      } else {
        setState(() => error = e.message);
      }
    } finally {
      if (mounted && gen == _generation) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final details = order;
    return Scaffold(
      appBar: AppBar(
        title: widget.created && shop.owner == widget.owner
            ? const Row(
                children: [
                  SuccessMark(size: 32),
                  SizedBox(width: 8),
                  Flexible(child: Text('Pesanan dibuat')),
                ],
              )
            : const Text('Detail pesanan'),
      ),
      body: shop.owner != widget.owner
          ? Problem(
              'Masuk lagi untuk melihat pesanan.',
              retry: () async {
                if (await requireCustomer(context) && mounted) await _load();
              },
            )
          : loading
          ? progress()
          : details == null
          ? Problem(error ?? 'Pesanan belum tersedia.', retry: _load)
          : Panel(
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        widget.number,
                        style: const TextStyle(fontFamily: 'JetBrains Mono'),
                      ),
                      trailing: IconButton(
                        tooltip: 'Salin nomor',
                        icon: const Icon(Icons.copy),
                        onPressed: () => Clipboard.setData(
                          ClipboardData(text: widget.number),
                        ),
                      ),
                    ),
                    Text(
                      details.label,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (details.updated case final updated?)
                      Text(
                        MaterialLocalizations.of(context)
                            .formatFullDate(updated.toLocal()),
                      ),
                    const SizedBox(height: 16),
                    if (details.payable && shop.available('payments'))
                      PrimaryAction('Lihat cara bayar', () async {
                        await push(
                          context,
                          PaymentPage(
                            number: widget.number,
                            owner: widget.owner,
                          ),
                        );
                        if (mounted) await _load();
                      }),
                    if (details.paid)
                      const ListTile(
                        leading: Icon(Icons.check_circle_outline),
                        title: Text('Pembayaran diterima'),
                      ),
                    if (details.reviewing && !details.paid)
                      const ListTile(
                        leading: Icon(Icons.schedule),
                        title: Text('Bukti sedang diperiksa'),
                      ),
                    const Divider(),
                    Text(
                      details.pickup ? 'Ambil di pabrik' : 'Pengiriman',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (details.status != 'CANCELLED') ...[
                      if ({
                            'MTO',
                            'HYBRID',
                          }.contains(details.data['fulfillment_type']) &&
                          {
                            'PENDING_SPK',
                            'IN_PRODUCTION',
                          }.contains(details.production))
                        ListTile(
                          leading: const Icon(Icons.factory_outlined),
                          title: Text(
                            details.production == 'IN_PRODUCTION'
                                ? 'Sedang diproduksi'
                                : 'Menunggu produksi',
                          ),
                        ),
                      if ({
                        'READY_TO_SHIP',
                        'DISPATCHED',
                        'COMPLETED',
                      }.contains(details.status))
                        ListTile(
                          leading: const Icon(Icons.local_shipping_outlined),
                          title: Text(details.label),
                        ),
                      if (displayText(details.data['tracking_number'])
                          case final tracking? when !details.pickup)
                        ListTile(
                          leading: const Icon(Icons.pin_outlined),
                          title: Text(tracking),
                        ),
                    ],
                    for (final line in details.items)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          displayText(line['item_name'] ?? line['name']) ??
                              'Produk',
                        ),
                        subtitle: Text(
                          '${line['qty'] ?? ''} ${line['uom'] ?? ''}',
                        ),
                      ),
                    OrderSummary(details.data),
                    if (details.status == 'COMPLETED')
                      TextButton(
                        onPressed: () =>
                            push(context, _Reorder(details, widget.owner)),
                        child: const Text('Beli lagi'),
                      ),
                    HelpAction(
                      label: 'Hubungi bantuan',
                      url: displayText(shop.settings['support_url']),
                      message:
                          'Halo, saya ingin menanyakan pesanan ${widget.number}.',
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _Reorder extends StatefulWidget {
  const _Reorder(this.order, this.owner);
  final ShopOrder order;
  final String owner;
  @override
  State<_Reorder> createState() => _ReorderState();
}

class _ReorderState extends State<_Reorder> {
  final Map<String, Product?> _products = {};
  final _selected = <String>{};
  final _snapshot = <String, int>{};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final shop = ShopScope.read(context);
    if (shop.owner != widget.owner) return;
    for (final row in shop.cart) {
      _snapshot[row['item_id'] as String] = row['qty'] as int;
    }
    for (final row in widget.order.items) {
      final id = identifier(row['item_id']);
      if (id == null || _products.containsKey(id)) continue;
      try {
        _products[id] = await Catalog(shop.erp).detail(id);
      } catch (_) {
        _products[id] = null;
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Map<String, int> get wants {
    final result = <String, int>{};
    for (final row in widget.order.items) {
      final id = identifier(row['item_id']);
      final qty = Product.quantity('${row['qty']}');
      if (id != null && qty != null && qty > 0) {
        result.update(id, (n) => n + qty, ifAbsent: () => qty);
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Beli lagi')),
      body: shop.owner != widget.owner
          ? const Problem('Sesi pelanggan telah berubah.')
          : _loading
          ? progress()
          : Panel(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final entry in wants.entries)
                    Builder(
                      builder: (context) {
                        final product = _products[entry.key];
                        final combined =
                            (_snapshot[entry.key] ?? 0) + entry.value;
                        final state = product?.purchase(combined);
                        final previous = widget.order.items
                            .where((r) => identifier(r['item_id']) == entry.key)
                            .firstOrNull;
                        final oldPrice = number(previous?['unit_price']);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CheckboxListTile(
                              value: _selected.contains(entry.key),
                              onChanged: state == PurchaseState.ready
                                  ? (value) => setState(() {
                                      if (value == true) {
                                        _selected.add(entry.key);
                                      } else {
                                        _selected.remove(entry.key);
                                      }
                                    })
                                  : null,
                              title: Text(
                                product?.name ??
                                    displayText(previous?['item_name']) ??
                                    entry.key,
                              ),
                              subtitle: Text(
                                'Jumlah lama ${entry.value} · Gabungan $combined ${product?.uom ?? ''}\n'
                                '${oldPrice == null ? '' : 'Harga lama ${rupiah(oldPrice)}\n'}'
                                '${product?.price != null && product?.quoteOnly == false ? 'Harga kini ${rupiah(product!.price!)}\n' : ''}'
                                '${state == null ? 'SKU belum dapat diverifikasi' : product!.explain(state)}',
                              ),
                            ),
                            if (product != null &&
                                (state == PurchaseState.quote ||
                                    state == PurchaseState.aboveStock))
                              TextButton(
                                onPressed: () => push(
                                  context,
                                  RfqPage(
                                    product: product,
                                    initialQty: entry.value,
                                  ),
                                ),
                                child: const Text('Minta penawaran'),
                              ),
                          ],
                        );
                      },
                    ),
                  PrimaryAction(
                    'Tambahkan yang dipilih',
                    _selected.isEmpty
                        ? null
                        : () async {
                            if (_loading || shop.owner != widget.owner) return;
                            setState(() => _loading = true);
                            try {
                              final changed = await shop.store.addReview(
                                widget.owner,
                                {
                                  for (final id in _selected)
                                    id: (_snapshot[id] ?? 0, wants[id]!),
                                },
                              );
                              if (!context.mounted) return;
                              if (!changed) {
                                notice(
                                  context,
                                  'Keranjang berubah. Tinjau ulang jumlah gabungan.',
                                );
                                _snapshot.clear();
                                _selected.clear();
                                await _load();
                                return;
                              }
                              await shop.refreshCart();
                              if (context.mounted) {
                                await openCart(context);
                              }
                            } catch (e) {
                              if (context.mounted) {
                                notice(context, messageFor(e));
                              }
                            } finally {
                              if (mounted) setState(() => _loading = false);
                            }
                          },
                  ),
                ],
              ),
            ),
    );
  }
}
