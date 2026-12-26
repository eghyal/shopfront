import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../core/erp.dart';
import '../../core/operations.dart';
import '../../core/shop.dart';
import '../../core/ui.dart';
import '../auth/auth_page.dart';
import '../orders/orders_page.dart';
import '../rfq/rfq_page.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({
    super.key,
    required this.owner,
    this.recoveryOnly = false,
    this.estimatedPrices = const {},
  });
  final String owner;
  final bool recoveryOnly;
  final Map<String, num> estimatedPrices;
  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _form = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _postal = TextEditingController();
  final _note = TextEditingController();
  String method = 'PICKUP';
  String? city;
  Json? preview;
  List<Json> submittedItems = [];
  OperationOutcome? outcome;
  bool busy = false, checking = true, pending = false;
  String? error, difference;
  bool approved = false;
  Timer? _expiry;
  num? _previousTotal;

  @override
  void initState() {
    super.initState();
    _recover();
  }

  Future<void> _recover() async {
    final shop = ShopScope.read(context);
    if (shop.owner != widget.owner) return;
    setState(() {
      checking = true;
      error = null;
    });
    try {
      final result = await shop.operations.check('checkout');
      if (mounted) await _apply(result);
    } catch (e) {
      if (mounted) setState(() => error = messageFor(e));
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  Future<void> _apply(OperationOutcome? result) async {
    final shop = ShopScope.read(context);
    if (shop.owner != widget.owner) return;
    final row = await shop.store.pending(widget.owner, 'checkout');
    if (!mounted || shop.owner != widget.owner) return;
    setState(() {
      pending = row != null;
      outcome = result;
    });
    final order = displayText(result?.result?['order_number']);
    if (result?.status == 'succeeded' && order != null) {
      await shop.refreshCart();
      if (mounted && shop.owner == widget.owner) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                OrderPage(number: order, owner: widget.owner, created: true),
          ),
        );
      }
    } else if (result?.status == 'failed') {
      setState(() {
        _previousTotal = number(preview?['total_amount']) ?? _previousTotal;
        preview = null;
        error = 'ERP meminta tinjauan baru. Periksa kembali biaya dan ketersediaan.';
      });
    }
  }

  void _invalidate() {
    _expiry?.cancel();
    preview = null;
    approved = false;
    difference = null;
  }

  Future<void> _calculate() async {
    final shop = ShopScope.read(context);
    if (busy ||
        pending ||
        !(_form.currentState?.validate() ?? false) ||
        shop.owner != widget.owner ||
        shop.cart.isEmpty) {
      return;
    }
    final items = shop.cart;
    setState(() {
      busy = true;
      error = null;
      _invalidate();
    });
    try {
      final result = await shop.erp.post(
        '/api/shop/checkout/preview',
        private: true,
        data: {
          'items': [
            for (final row in items)
              {'item_id': row['item_id'], 'qty': row['qty']},
          ],
          'delivery_method': method,
          'payment_method': 'TRANSFER',
          if (method == 'DELIVERY') ...{
            'address': _address.text.trim(),
            'city_id': city,
            'postal_code': _postal.text.trim(),
          },
          if (_note.text.trim().isNotEmpty) 'notes': _note.text.trim(),
        },
      );
      final value = object(result['data'] ?? result);
      final expires = DateTime.tryParse(displayText(value['expires_at']) ?? '');
      final total = number(value['total_amount']);
      final lines = objects(value['items']);
      final quantities = {
        for (final item in items) item['item_id']: item['qty'],
      };
      final reviewed = <String>{};
      final linesMatch =
          lines.every((line) {
            final id = identifier(line['item_id']);
            final validPrice = number(line['unit_price']);
            return id != null &&
                reviewed.add(id) &&
                quantities[id] == line['qty'] &&
                displayText(line['uom']) != null &&
                validPrice != null &&
                validPrice > 0;
          }) &&
          reviewed.length == quantities.length;
      final priceChanges = <String>[];
      for (final line in lines) {
        final id = identifier(line['item_id']);
        final previous = widget.estimatedPrices[id];
        final current = number(line['unit_price']);
        if (previous != null && current != null && previous != current) {
          final label = displayText(line['name'] ?? line['item_name']) ?? id;
          priceChanges.add('$label · ${rupiah(previous)} → ${rupiah(current)}');
        }
      }
      if (displayText(value['preview_id']) == null ||
          expires == null ||
          !expires.isAfter(DateTime.now()) ||
          total == null ||
          total <= 0 ||
          number(value['shipping_fee']) == null ||
          (method == 'PICKUP' && number(value['shipping_fee']) != 0) ||
          number(value['subtotal']) == null ||
          displayText(value['tax_label']) == null ||
          !linesMatch ||
          value['payment_method'] != 'TRANSFER') {
        throw const ShopError(
          'ERP belum mengembalikan perhitungan yang lengkap.',
        );
      }
      if (!mounted || shop.owner != widget.owner) return;
      setState(() {
        preview = value;
        submittedItems = items;
        final old = _previousTotal;
        difference = [
          ...priceChanges,
          if (old != null && old != total) '${rupiah(old)} → ${rupiah(total)}',
        ].join('\n');
        approved = old == null && priceChanges.isEmpty;
      });
      _expiry = Timer(expires.difference(DateTime.now()), () {
        if (mounted && !pending && !busy) {
          setState(() {
            _previousTotal = total;
            _invalidate();
            error = 'Perhitungan kedaluwarsa. Hitung ulang sebelum memesan.';
          });
        }
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is ShopError && e.code == 'OUTSIDE_DELIVERY_ZONE'
              ? 'Alamat di luar jangkauan. Pilih pengambilan atau minta penawaran.'
              : messageFor(e),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _submit({bool retry = false}) async {
    final shop = ShopScope.read(context);
    if (busy || shop.owner != widget.owner) return;
    var id = displayText(preview?['preview_id']);
    if (!retry &&
        (!approved ||
            pending ||
            id == null ||
            DateTime.tryParse(preview?['expires_at'] as String? ?? '')
                    ?.isAfter(DateTime.now()) !=
                true)) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (retry) {
        final row = await shop.store.pending(widget.owner, 'checkout');
        final recovery = object(
          jsonDecode(row?['recovery'] as String? ?? '{}'),
        );
        id = displayText(recovery['preview_id']);
      } else {
        final current = await shop.store.cart(widget.owner);
        if (jsonEncode(current) != jsonEncode(submittedItems)) {
          setState(() {
            _invalidate();
            error = 'Keranjang berubah. Hitung ulang pesanan.';
          });
          return;
        }
      }
      if (id == null || !mounted || shop.owner != widget.owner) return;
      await _apply(
        await shop.operations.submit(
          scope: 'checkout',
          path: '/api/shop/checkout',
          body: {'preview_id': id},
          recovery: {'preview_id': id, 'cart': submittedItems},
        ),
      );
    } catch (e) {
      if (mounted) setState(() => error = messageFor(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _address.dispose();
    _postal.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    if (shop.owner != widget.owner) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: Problem(
          'Masuk lagi untuk melanjutkan.',
          retry: () async {
            if (await requireCustomer(context) && mounted) await _recover();
          },
        ),
      );
    }
    final bill = preview;
    final pickup = object(shop.settings['pickup']);
    final cities = objects(shop.settings['delivery_cities']);
    final pickupAllowed =
        shop.available('pickup') && displayText(pickup['address']) != null;
    final deliveryAllowed = shop.available('delivery') && cities.isNotEmpty;
    final fulfillmentReady = method == 'PICKUP'
        ? pickupAllowed
        : deliveryAllowed;
    return Scaffold(
      appBar: AppBar(
        title: Text(bill == null ? 'Penerimaan' : 'Tinjau pesanan'),
      ),
      body: Panel(
        child: checking
            ? progress()
            : Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (error case final message?) Problem(message),
                    if (pending) ...[
                      const Text(
                        'Kami sedang memeriksa apakah pesanan sudah tercatat.',
                      ),
                      TextButton(
                        onPressed: busy ? null : _recover,
                        child: const Text('Periksa status'),
                      ),
                      HelpAction(
                        label: 'Hubungi bantuan',
                        url: displayText(shop.settings['support_url']),
                        message:
                            'Halo, saya perlu memeriksa status checkout saya.',
                      ),

                      if (outcome?.canRetry == true)
                        PrimaryAction(
                          'Kirim ulang permintaan yang sama',
                          () => _submit(retry: true),
                          busy: busy,
                        ),
                    ] else if (widget.recoveryOnly && bill == null) ...[
                      const Problem(
                        'Tidak ada pengiriman yang perlu diperiksa.',
                      ),
                    ] else if (bill == null) ...[
                      if (displayText(
                            shop.customer?['customer_name'] ??
                                shop.customer?['name'],
                          )
                          case final name?)
                        Text(name),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (pickupAllowed)
                            ChoiceChip(
                              label: const Text('Ambil di pabrik'),
                              selected: method == 'PICKUP',
                              onSelected: busy
                                  ? null
                                  : (_) => setState(() => method = 'PICKUP'),
                            ),
                          if (deliveryAllowed)
                            ChoiceChip(
                              label: const Text('Pengiriman'),
                              selected: method == 'DELIVERY',
                              onSelected: busy
                                  ? null
                                  : (_) => setState(() => method = 'DELIVERY'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (method == 'PICKUP' && pickupAllowed) ...[
                        Text(pickup['address'] as String),
                        if (displayText(pickup['instructions'])
                            case final instructions?)
                          Text(instructions),
                        Text('Ongkir ${rupiah(0)}'),
                      ],
                      if (method == 'DELIVERY' && deliveryAllowed)
                        AbsorbPointer(
                          absorbing: busy,
                          child: Column(
                            children: [
                              DropdownButtonFormField<String>(
                                initialValue: city,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Kota',
                                ),
                                items: [
                                  for (final option in cities)
                                    if (identifier(option['id']) case final id?)
                                      DropdownMenuItem(
                                        value: id,
                                        child: Text(
                                          displayText(option['name']) ?? id,
                                        ),
                                      ),
                                ],
                                validator: requiredText,
                                onChanged: (value) => city = value,
                              ),
                              const SizedBox(height: 16),
                              ShopField(
                                'Alamat lengkap',
                                _address,
                                validator: requiredText,
                                lines: 2,
                              ),
                              ShopField(
                                'Kode pos',
                                _postal,
                                keyboard: TextInputType.number,
                                validator: (value) =>
                                    RegExp(r'^\d{5}$').hasMatch(value ?? '')
                                    ? null
                                    : 'Gunakan lima digit',
                              ),
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text('Ongkir belum dihitung'),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),
                      if (fulfillmentReady)
                        AbsorbPointer(
                          absorbing: busy,
                          child: ShopField(
                            'Catatan (opsional)',
                            _note,
                            lines: 2,
                          ),
                        ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => push(context, const RfqPage()),
                        child: const Text('Minta penawaran'),
                      ),
                    ] else ...[
                      Text(
                        method == 'PICKUP'
                            ? 'Ambil di pabrik'
                            : _address.text.trim(),
                      ),
                      const Text('Transfer bank penuh'),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => setState(() {
                                _previousTotal = number(bill['total_amount']);
                                _invalidate();
                              }),
                        child: const Text('Ubah penerimaan'),
                      ),
                      for (final row in objects(bill['items']))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            displayText(row['name'] ?? row['item_name']) ??
                                identifier(row['item_id']) ??
                                'Produk',
                          ),
                          subtitle: Text(
                            '${row['qty'] ?? ''} ${row['uom'] ?? ''}'
                            '${number(row['unit_price']) == null ? '' : ' × ${rupiah(number(row['unit_price'])!)}'}',
                          ),
                        ),
                      if (!approved)
                        CheckboxListTile(
                          value: approved,
                          onChanged: (value) =>
                              setState(() => approved = value ?? false),
                          title: const Text('Setujui perhitungan terbaru'),
                          subtitle: displayText(difference) == null
                              ? null
                              : Text(difference!),
                        ),
                      OrderSummary(bill),
                    ],
                  ],
                ),
              ),
      ),
      bottomNavigationBar:
          checking || pending || widget.recoveryOnly && bill == null
          ? null
          : ActionBar(
              child: PrimaryAction(
                bill == null ? 'Tinjau pesanan' : 'Buat pesanan',
                bill == null
                    ? fulfillmentReady
                          ? _calculate
                          : null
                    : approved
                    ? _submit
                    : null,
                busy: busy,
                error: error != null,
              ),
            ),
    );
  }
}

class OrderSummary extends StatelessWidget {
  const OrderSummary(this.amounts, {super.key});
  final Json amounts;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (label, key) in [
        ('Subtotal', 'subtotal'),
        ('Diskon', 'discount_amount'),
        ('Ongkir', 'shipping_fee'),
        ('Pajak', 'tax_amount'),
      ])
        if (number(amounts[key]) case final value?)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Wrap(
              spacing: 12,
              children: [Text(label), Text(rupiah(value))],
            ),
          ),
      if (displayText(amounts['tax_label']) case final tax?) Text(tax),
      const Divider(),
      if (number(amounts['total_amount']) case final total?)
        Wrap(
          spacing: 12,
          children: [
            const Text(
              'Total pesanan',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(
              rupiah(total),
              style: const TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 20,
              ),
            ),
          ],
        ),
    ],
  );
}
