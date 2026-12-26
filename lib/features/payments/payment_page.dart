import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/erp.dart';
import '../../core/shop.dart';
import '../../core/ui.dart';
import '../orders/orders_page.dart';
import '../rfq/rfq_page.dart';

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key, required this.number, required this.owner});
  final String number, owner;
  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  static const _limit = 5 * 1024 * 1024;
  ShopOrder? order;
  String? proof, message;
  Uint8List? bytes;
  bool busy = true,
      uploadPending = false,
      confirmPending = false,
      retryAllowed = false;
  bool confirmed = false;

  String get _proofScope => 'proof:${widget.number}';
  String get _paymentScope => 'payment:${widget.number}';
  String get _path => '/api/shop/orders/${segment(widget.number)}';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final shop = ShopScope.read(context);
    if (widget.owner != shop.owner ||
        !shop.available('payments') ||
        !shop.available('durable_operations')) {
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final current = await customerOrder(shop.erp, widget.number);
      final payment = await shop.operations.check(_paymentScope);
      final upload = await shop.operations.check(_proofScope);
      final pendingConfirmation = await shop.store.pending(
        widget.owner,
        _paymentScope,
      );
      final pendingUpload = await shop.store.pending(widget.owner, _proofScope);
      final reference = await shop.store.proof(widget.owner, widget.number);
      if (!mounted || shop.owner != widget.owner) return;
      setState(() {
        order = current;
        proof = reference ?? displayText(current.data['pending_proof_id']);
        confirmed =
            confirmed ||
            payment?.status == 'succeeded' ||
            current.reviewing ||
            current.paid;
        uploadPending = pendingUpload != null;
        confirmPending = pendingConfirmation != null;
        retryAllowed = upload?.canRetry == true || payment?.canRetry == true;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          order = null;
          message = messageFor(e);
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? _mime(Uint8List data) {
    if (data.length < 12) return null;
    if (data[0] == 0xff && data[1] == 0xd8 && data[2] == 0xff) {
      return 'image/jpeg';
    }
    if (data[0] == 0x89 &&
        data[1] == 0x50 &&
        data[2] == 0x4e &&
        data[3] == 0x47 &&
        data[4] == 0x0d &&
        data[5] == 0x0a &&
        data[6] == 0x1a &&
        data[7] == 0x0a) {
      return 'image/png';
    }
    if (ascii.decode(data.sublist(0, 4), allowInvalid: true) == 'RIFF' &&
        ascii.decode(data.sublist(8, 12), allowInvalid: true) == 'WEBP') {
      return 'image/webp';
    }
    return null;
  }

  Future<void> _choose() async {
    if (busy || confirmPending || uploadPending) return;
    final shop = ShopScope.read(context);
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 88,
        requestFullMetadata: false,
      );
      if (picked == null) return;
      try {
        if (await picked.length() > _limit) {
          throw const ShopError('Gunakan foto maksimal 5 MB.');
        }
        final data = await picked.readAsBytes();
        if (_mime(data) == null || data.length > _limit) {
          throw const ShopError('Gunakan JPEG, PNG atau WebP maksimal 5 MB.');
        }
        if (mounted && shop.owner == widget.owner) setState(() => bytes = data);
      } finally {
        final cache = await getTemporaryDirectory();
        if (p.isWithin(cache.path, picked.path)) {
          try {
            await File(picked.path).delete();
          } on FileSystemException {
            // The OS may already have removed the picker cache file.
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => message = e is ShopError
              ? e.message
              : 'Foto belum dapat dipilih.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _send({bool retry = false}) async {
    final shop = ShopScope.read(context);
    if (busy ||
        shop.owner != widget.owner ||
        order?.payable != true ||
        confirmed ||
        (!retry && (uploadPending || confirmPending))) {
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      var reference = proof;
      final data = bytes;
      if (reference == null && data != null) {
        final upload = await shop.operations.submit(
          scope: _proofScope,
          path: '$_path/proofs',
          body: {
            'content_type': _mime(data),
            'content_base64': base64Encode(data),
          },
        );
        if (!mounted || shop.owner != widget.owner) return;
        reference = displayText(upload.result?['proof_id']);
        if (upload.status != 'succeeded' || reference == null) {
          await _refresh();
          if (mounted) {
            setState(
              () => message = upload.status == 'failed'
                  ? 'ERP menolak berkas ini. Pilih foto lain.'
                  : 'Periksa status unggahan sebelum mencoba lagi.',
            );
          }
          return;
        }
        setState(() {
          proof = reference;
          bytes = null;
        });
      }
      if (reference == null) return;
      final result = await shop.operations.submit(
        scope: _paymentScope,
        path: '$_path/confirm-payment',
        body: {'proof_id': reference},
      );
      if (!mounted || shop.owner != widget.owner) return;
      if (result.status == 'succeeded') setState(() => confirmed = true);
      await _refresh();
      if (mounted && result.status == 'failed') {
        setState(
          () => message = 'ERP belum menerima konfirmasi. Bukti yang sudah terunggah dapat digunakan kembali.',
        );
      }
    } catch (e) {
      if (mounted) setState(() => message = messageFor(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final record = order;
    final instructions = object(record?.data['payment_instructions']);
    final account = displayText(instructions['account_number']);
    final recipient = displayText(
      instructions['account_name'] ?? instructions['account_holder'],
    );
    final bank = displayText(instructions['bank_name']);
    final amount = number(instructions['amount_due'] ?? instructions['amount']);
    final canPay =
        record?.payable == true &&
        !confirmed &&
        !uploadPending &&
        !confirmPending;
    final ready =
        account != null &&
        recipient != null &&
        bank != null &&
        amount != null &&
        amount > 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Cara bayar')),
      body: shop.owner != widget.owner
          ? const Problem('Masuk kembali untuk melihat pembayaran.')
          : Panel(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    widget.number,
                    style: const TextStyle(fontFamily: 'JetBrains Mono'),
                  ),
                  if (busy) const LinearProgressIndicator(),
                  if (message case final text?) Problem(text),
                  if (record?.paid == true)
                    const Row(
                      children: [
                        SuccessMark(),
                        SizedBox(width: 8),
                        Expanded(child: Text('Pembayaran diterima.')),
                      ],
                    )
                  else if (confirmed)
                    const Problem('Bukti sedang diperiksa.')
                  else if (record?.terminal == true)
                    Problem(record!.label)
                  else if (uploadPending || confirmPending) ...[
                    const Text('Status bukti sedang diperiksa.'),
                    TextButton(
                      onPressed: busy ? null : _refresh,
                      child: const Text('Periksa status'),
                    ),
                    if (retryAllowed && (proof != null || bytes != null))
                      PrimaryAction(
                        'Kirim ulang permintaan yang sama',
                        () => _send(retry: true),
                        busy: busy,
                      ),
                  ] else if (canPay && ready) ...[
                    Text(
                      rupiah(amount),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    TextButton(
                      onPressed: () => Clipboard.setData(
                        ClipboardData(text: amount.toString()),
                      ),
                      child: const Text('Salin nominal'),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('$bank · $account'),
                      subtitle: Text(recipient),
                      trailing: IconButton(
                        tooltip: 'Salin rekening',
                        onPressed: () =>
                            Clipboard.setData(ClipboardData(text: account)),
                        icon: const Icon(Icons.copy),
                      ),
                    ),
                    if (bytes case final data?) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 220,
                        child: Image.memory(
                          data,
                          fit: BoxFit.contain,
                          cacheWidth: 1000,
                          semanticLabel: 'Pratinjau bukti pembayaran',
                        ),
                      ),
                      Wrap(
                        children: [
                          TextButton(
                            onPressed: busy ? null : _choose,
                            child: const Text('Ganti foto'),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => setState(() => bytes = null),
                            child: const Text('Hapus foto'),
                          ),
                        ],
                      ),
                      PrimaryAction(
                        'Kirim bukti',
                        _send,
                        busy: busy,
                        error:
                            message != null &&
                            !uploadPending &&
                            !confirmPending,
                      ),
                    ] else if (proof != null) ...[
                      const Text(
                        'Berkas sudah terunggah. Kirim konfirmasi untuk diperiksa.',
                      ),
                      PrimaryAction(
                        'Kirim bukti',
                        _send,
                        busy: busy,
                        error:
                            message != null &&
                            !uploadPending &&
                            !confirmPending,
                      ),
                    ] else
                      PrimaryAction(
                        'Pilih bukti pembayaran',
                        _choose,
                        busy: busy,
                      ),
                  ] else if (!busy)
                    Problem('Instruksi resmi belum tersedia.', retry: _refresh),
                  HelpAction(
                    label: 'Hubungi bantuan',
                    url: displayText(shop.settings['support_url']),
                    message:
                        'Halo, saya perlu bantuan untuk pesanan ${widget.number}.',
                  ),
                ],
              ),
            ),
    );
  }
}
