import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/erp.dart';
import '../../core/shop.dart';
import '../../core/ui.dart';
import '../auth/auth_page.dart';
import '../rfq/rfq_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  bool _saving = false;
  Json? _preferences;
  String? _prefsOwner;

  Future<void> _save(String field, bool value) async {
    final shop = ShopScope.read(context);
    final owner = shop.owner;
    if (_saving || !shop.signedIn || !shop.available('privacy')) return;
    setState(() => _saving = true);
    try {
      await shop.erp.post(
        '/api/auth/consent',
        private: true,
        data: {field: value},
      );
      if (mounted && owner == shop.owner) {
        setState(() {
          final existing = _prefsOwner == owner
              ? _preferences!
              : _consents(shop.customer);
          _prefsOwner = owner;
          _preferences = {...existing, field: value};
        });
      }
    } catch (e) {
      if (mounted) notice(context, messageFor(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final owner = shop.owner;
    final profile = shop.customer;
    final consents = _prefsOwner == owner ? _preferences! : _consents(profile);
    return Panel(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (profile != null) ...[
            Text(
              displayText(profile['customer_name'] ?? profile['name']) ??
                  'Akun pelanggan',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (displayText(profile['masked_contact']) case final contact?)
              Text(contact),
            if (displayText(profile['phone']) == null)
              const Text('Lengkapi nomor WhatsApp di profil.'),
            TextButton(
              onPressed: () => push(context, _EditProfile(owner, profile)),
              child: const Text('Edit profil'),
            ),
            const SizedBox(height: 24),
            Text('Privasi', style: Theme.of(context).textTheme.titleLarge),
            SwitchListTile(
              value: consents['marketing'] == true,
              contentPadding: EdgeInsets.zero,
              onChanged: _saving || !shop.available('privacy')
                  ? null
                  : (v) => _save('marketing', v),
              title: const Text('Terima promosi'),
            ),
            SwitchListTile(
              value: consents['profiling'] == true,
              contentPadding: EdgeInsets.zero,
              onChanged: _saving || !shop.available('privacy')
                  ? null
                  : (v) => _save('profiling', v),
              title: const Text('Personalisasi'),
            ),
            FutureBuilder(
              key: ValueKey(owner),
              future: shop.store.rfqs(owner),
              builder: (context, result) {
                if (result.data?.isNotEmpty != true) {
                  return const SizedBox.shrink();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    Text(
                      'Referensi penawaran',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    for (final row in result.data!)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${row['quotation_number']}'),
                        subtitle: const Text('Di perangkat ini'),
                        trailing: IconButton(
                          tooltip: 'Salin nomor',
                          icon: const Icon(Icons.copy),
                          onPressed: () => Clipboard.setData(
                            ClipboardData(text: '${row['quotation_number']}'),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ] else ...[
            const Text('Masuk untuk melanjutkan pesanan dan penawaran proyek.'),
            const SizedBox(height: 12),
            PrimaryAction('Masuk', () => requireCustomer(context)),
          ],
          const SizedBox(height: 16),
          if (shop.erp.mediaUri(displayText(shop.settings['privacy_url']))
              case final uri?)
            TextButton(
              onPressed: () =>
                  launchUrl(uri, mode: LaunchMode.externalApplication),
              child: const Text('Kebijakan privasi'),
            ),
          HelpAction(
            label: 'Hubungi bantuan',
            url: displayText(shop.settings['support_url']),
            message: 'Halo, saya membutuhkan bantuan Paving Joss Shop.',
          ),
          if (shop.signedIn) ...[
            TextButton(
              onPressed: _saving
                  ? null
                  : () async {
                      setState(() => _saving = true);
                      try {
                        await shop.logout();
                      } catch (e) {
                        if (context.mounted) notice(context, messageFor(e));
                      } finally {
                        if (mounted) setState(() => _saving = false);
                      }
                    },
              child: const Text('Keluar'),
            ),
            if (shop.available('account_erasure')) ...[
              const Divider(),
              TextButton(
                onPressed: () => push(context, _EraseAccount(owner)),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                child: const Text('Hapus akun'),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

Json _consents(Json? profile) => {
  'marketing': profile?['marketing_consent'] == true,
  'profiling': profile?['profiling_consent'] == true,
  ...object(profile?['consents']),
};

class _EditProfile extends StatefulWidget {
  const _EditProfile(this.owner, this.profile);

  final String owner;
  final Json profile;

  @override
  State<_EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<_EditProfile> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: displayText(widget.profile['customer_name']),
  );
  late final _phone = TextEditingController(
    text: displayText(widget.profile['phone']),
  );
  late final _company = TextEditingController(
    text: displayText(widget.profile['company']),
  );
  bool _saving = false;
  String? _error, _phoneError;

  Future<void> _save() async {
    final shop = ShopScope.read(context);
    if (_saving ||
        shop.owner != widget.owner ||
        !_form.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await shop.updateProfile({
        'customer_name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'company': _company.text.trim(),
      });
      if (mounted && shop.owner == widget.owner) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      if (error is ShopError && error.code == 'PHONE_ALREADY_IN_USE') {
        setState(() => _phoneError = messageFor(error));
        _form.currentState?.validate();
      } else {
        setState(() => _error = messageFor(error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [_name, _phone, _company]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profil')),
      body: Panel(
        child: shop.owner != widget.owner
            ? const Problem('Sesi pelanggan telah berubah.')
            : Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ShopField('Nama lengkap', _name, validator: requiredText),
                    ShopField(
                      'Nomor WhatsApp',
                      _phone,
                      keyboard: TextInputType.phone,
                      validator: (_) => _phoneError,
                      changed: (_) {
                        if (_phoneError == null) return;
                        setState(() => _phoneError = null);
                        _form.currentState?.validate();
                      },
                    ),
                    ShopField('Perusahaan', _company),
                    if (_error case final message?) Problem(message),
                    PrimaryAction(
                      'Simpan profil',
                      _save,
                      busy: _saving,
                      error: _error != null || _phoneError != null,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _EraseAccount extends StatefulWidget {
  const _EraseAccount(this.owner);
  final String owner;
  @override
  State<_EraseAccount> createState() => _EraseAccountState();
}

class _EraseAccountState extends State<_EraseAccount> {
  final _code = TextEditingController();
  Json challenge = {};
  bool _busy = false;
  String? _error;

  Future<void> _request() async {
    final shop = ShopScope.read(context);
    if (_busy || shop.owner != widget.owner) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await shop.erp.post(
        '/api/shop/auth/reauth/request-otp',
        private: true,
        data: {'purpose': 'erasure'},
      );
      if (mounted) setState(() => challenge = result);
    } catch (e) {
      if (mounted) setState(() => _error = messageFor(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _erase() async {
    final shop = ShopScope.read(context);
    if (_busy || shop.owner != widget.owner) return;
    if (!RegExp(r'^\d{6}$').hasMatch(_code.text.trim())) {
      setState(() => _error = 'Masukkan enam digit kode verifikasi.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await shop.erp.post(
        '/api/auth/erasure-request',
        private: true,
        data: {
          'challenge_id': challenge['challenge_id'],
          'otp_code': _code.text.trim(),
        },
      );
      if (result['completed'] != true) {
        throw const ShopError('ERP belum mengonfirmasi penghapusan.');
      }
      await shop.logout(erased: true);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = messageFor(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Hapus akun')),
      body: Panel(
        child: shop.owner != widget.owner
            ? const Problem('Sesi pelanggan telah berubah.')
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Akses toko akan dicabut. ERP dapat menyimpan arsip transaksi sesuai kewajiban.',
                  ),
                  const SizedBox(height: 16),
                  if (_error case final error?) Problem(error),
                  if (challenge['challenge_id'] == null)
                    PrimaryAction(
                      'Kirim kode verifikasi',
                      _request,
                      busy: _busy,
                      error: _error != null,
                    )
                  else ...[
                    if (displayText(challenge['masked_destination'])
                        case final destination?)
                      Text(destination),
                    ShopField(
                      'Kode verifikasi',
                      _code,
                      keyboard: TextInputType.number,
                    ),
                    PrimaryAction(
                      'Hapus akun',
                      _erase,
                      busy: _busy,
                      error: _error != null,
                    ),
                  ],
                  TextButton(
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    child: const Text('Batalkan'),
                  ),
                ],
              ),
      ),
    );
  }
}
