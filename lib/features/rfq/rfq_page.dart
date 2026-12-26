import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/erp.dart';
import '../../core/operations.dart';
import '../../core/shop.dart';
import '../../core/ui.dart';
import '../auth/auth_page.dart';
import '../catalog/product.dart';

class RfqPage extends StatefulWidget {
  const RfqPage({
    super.key,
    this.product,
    this.initialQty,
    this.packageId,
    this.packageName,
  });
  final Product? product;
  final int? initialQty;
  final String? packageId, packageName;
  @override
  State<RfqPage> createState() => _RfqPageState();
}

class _RfqPageState extends State<RfqPage> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(
    text: widget.product?.name ?? widget.packageName,
  );
  late final qty = TextEditingController(text: widget.initialQty?.toString());
  late final unit = TextEditingController(text: widget.product?.uom);
  final location = TextEditingController();
  final notes = TextEditingController();
  Json? payload;
  OperationOutcome? outcome;
  String? activeOwner;
  bool busy = false, pending = false;
  String? error;

  Future<void> _check() async {
    final shop = ShopScope.read(context);
    if (busy ||
        !shop.signedIn ||
        !shop.available('rfq') ||
        !shop.available('durable_operations')) {
      return;
    }
    final owner = shop.owner;
    setState(() {
      busy = true;
      activeOwner = owner;
    });
    try {
      await _update(shop, owner, await shop.operations.check('rfq'));
    } catch (e) {
      if (mounted) setState(() => error = messageFor(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _update(Shop shop, String owner, OperationOutcome? next) async {
    final row = await shop.store.pending(owner, 'rfq');
    if (!mounted || owner != shop.owner) return;
    setState(() {
      outcome = next;
      pending = row != null;
      error = next?.status == 'failed'
          ? 'ERP menolak permintaan. Periksa kembali isian.'
          : null;
      if (next?.status == 'failed') payload = null;
    });
  }

  Future<void> _send() async {
    final shop = ShopScope.read(context);
    if (busy || payload == null || shop.owner != activeOwner) return;
    final owner = shop.owner;
    setState(() => busy = true);
    try {
      await _update(
        shop,
        owner,
        await shop.operations.submit(
          scope: 'rfq',
          path: '/api/public/rfq',
          body: payload!,
        ),
      );
    } catch (e) {
      if (mounted) setState(() => error = messageFor(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _review() async {
    if (!form.currentState!.validate() ||
        !await requireCustomer(context) ||
        !mounted) {
      return;
    }
    final shop = ShopScope.read(context);
    if (!shop.available('rfq') || !shop.available('durable_operations')) {
      notice(context, 'Penawaran belum diaktifkan oleh ERP.');
      return;
    }
    await _check();
    if (!mounted ||
        pending ||
        outcome?.status == 'succeeded' ||
        activeOwner != shop.owner) {
      return;
    }
    setState(
      () => payload = {
        if (widget.product != null) 'item_id': widget.product!.id,
        if (widget.product?.code != null) 'item_code': widget.product!.code,
        if (widget.packageId != null) 'package_id': widget.packageId,
        'item_name': name.text.trim(),
        'uom': unit.text.trim(),
        'qty': Product.quantity(qty.text),
        'project_location': location.text.trim(),
        'notes': notes.text.trim(),
        'source_module': 'SHOP',
      },
    );
  }

  @override
  void dispose() {
    for (final controller in [name, qty, unit, location, notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final scopeChanged = activeOwner != null && shop.owner != activeOwner;
    final reference = scopeChanged || outcome?.status != 'succeeded'
        ? null
        : displayText(outcome?.result?['quotation_number']);
    final review = scopeChanged ? null : payload;
    return Scaffold(
      appBar: AppBar(title: const Text('Penawaran proyek')),
      body: Panel(
        child: scopeChanged
            ? Problem(
                'Masuk dengan akun yang memulai permintaan.',
                retry: () async {
                  if (await requireCustomer(context) &&
                      mounted &&
                      shop.owner == activeOwner) {
                    await _check();
                  }
                },
              )
            : Form(
                key: form,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (error case final message?) Problem(message),
                    if (reference != null) ...[
                      const Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: SuccessMark(size: 32),
                      ),
                      Text(
                        'Permintaan diterima',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(reference),
                        subtitle: const Text('Di perangkat ini'),
                        trailing: IconButton(
                          tooltip: 'Salin nomor penawaran',
                          icon: const Icon(Icons.copy),
                          onPressed: () =>
                              Clipboard.setData(ClipboardData(text: reference)),
                        ),
                      ),
                      if (review != null)
                        Text(
                          '${review['qty']} ${review['uom']} · ${review['project_location']}',
                        ),
                      HelpAction(
                        label: 'Hubungi Sales',
                        url: displayText(shop.settings['sales_url']),
                        message:
                            'Halo, saya ingin menanyakan penawaran $reference.',
                      ),
                    ] else if (pending) ...[
                      const Text(
                        'Kami sedang memeriksa apakah permintaan sudah tercatat.',
                      ),
                      TextButton(
                        onPressed: busy ? null : _check,
                        child: const Text('Periksa status'),
                      ),
                      if (outcome?.canRetry == true && review != null)
                        PrimaryAction(
                          'Kirim ulang permintaan yang sama',
                          _send,
                          busy: busy,
                        ),
                      if (review == null)
                        HelpAction(
                          label: 'Hubungi Sales',
                          url: displayText(shop.settings['sales_url']),
                          message: 'Halo, saya ingin memeriksa pengajuan penawaran saya.',
                        ),
                    ] else if (review != null) ...[
                      Text(
                        '${review['item_name']}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        '${review['qty']} ${review['uom']} · ${review['project_location']}',
                      ),
                      if (displayText(review['notes']) case final value?)
                        Text(value),
                      const SizedBox(height: 16),
                      PrimaryAction(
                        'Kirim permintaan',
                        _send,
                        busy: busy,
                        error: error != null,
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => setState(() => payload = null),
                        child: const Text('Ubah isian'),
                      ),
                    ] else ...[
                      if (widget.product != null)
                        Text(
                          widget.product!.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        )
                      else
                        ShopField(
                          'Nama kebutuhan',
                          name,
                          validator: requiredText,
                        ),
                      ShopField(
                        'Jumlah',
                        qty,
                        keyboard: TextInputType.number,
                        validator: (value) =>
                            (Product.quantity(value ?? '') ?? 0) > 0
                            ? null
                            : 'Gunakan jumlah bulat positif',
                      ),
                      if (widget.product?.uom case final uom?)
                        Text(uom)
                      else
                        ShopField('Satuan', unit, validator: requiredText),
                      const SizedBox(height: 12),
                      ShopField(
                        'Lokasi proyek',
                        location,
                        validator: requiredText,
                      ),
                      ShopField('Catatan spesifikasi', notes, lines: 3),
                      PrimaryAction(
                        'Tinjau permintaan',
                        _review,
                        busy: busy,
                        error: error != null,
                      ),
                      if (shop.signedIn && shop.available('durable_operations'))
                        TextButton(
                          onPressed: busy ? null : _check,
                          child: const Text('Periksa pengajuan sebelumnya'),
                        ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class HelpAction extends StatelessWidget {
  const HelpAction({
    super.key,
    required this.label,
    required this.message,
    this.url,
  });
  final String label, message;
  final String? url;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () async {
      final uri = Uri.tryParse(url ?? '');
      if (uri != null &&
          uri.scheme == 'https' &&
          uri.hasAuthority &&
          uri.userInfo.isEmpty) {
        try {
          if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
            return;
          }
        } catch (_) {
          // Fall back to a message the customer can copy.
        }
      }
      await Clipboard.setData(ClipboardData(text: message));
      if (context.mounted) notice(context, 'Pesan disalin.');
    },
    child: Text(url == null ? 'Salin pesan bantuan' : label),
  );
}
