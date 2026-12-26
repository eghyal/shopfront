import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

typedef Json = Map<String, dynamic>;

Json object(Object? value) => value is Map<String, dynamic> ? value : {};
List<Json> objects(Object? value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : [];
String? displayText(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;
String? identifier(Object? value) =>
    value is int ? value.toString() : displayText(value);
num? number(Object? value) {
  final parsed = value is num ? value : num.tryParse(value?.toString() ?? '');
  return parsed != null && parsed.isFinite ? parsed : null;
}

String rupiah(num value) => NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: value % 1 == 0 ? 0 : 2,
).format(value);

String segment(String value) => Uri.encodeComponent(value);

class ShopError implements Exception {
  const ShopError(this.message, {this.status, this.code, this.retryAfter});
  final String message;
  final int? status;
  final String? code;
  final Duration? retryAfter;
}

class Erp {
  static const hostedOrigin = 'https://pavingjoss.onrender.com';

  static Uri? get buildOrigin => configuredOrigin(
    const String.fromEnvironment('ERP_ORIGIN', defaultValue: hostedOrigin),
  );

  Erp(this.origin, {Dio? transport, FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          ),
      _dio =
          transport ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(seconds: 20),
              followRedirects: false,
            ),
          );

  final Uri? origin;
  final Dio _dio;
  final FlutterSecureStorage _storage;
  static const _cookieName = 'shop_customer_token';
  String? _cookie;
  DateTime? sessionExpiry;
  int _generation = 0;
  Future<void> _storageWrites = Future.value();
  void Function()? onUnauthorized;

  bool get configured => origin != null;
  String get _storageKey => 'erp-session:${origin?.origin}';
  bool get hasSession => _cookie != null;
  int get sessionGeneration => _generation;
  void invalidateRequests() => _generation++;

  static Uri? configuredOrigin(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path != '' && uri.path != '/')) {
      return null;
    }
    return uri.replace(path: '');
  }

  Future<void> restore() async {
    if (!configured) return;
    final generation = _generation;
    final stored = await _storage.read(key: _storageKey);
    if (generation != _generation || stored == null) return;
    if (stored.startsWith('{')) {
      final session = object(jsonDecode(stored));
      _cookie = displayText(session['cookie']);
      sessionExpiry = DateTime.tryParse(displayText(session['expiry']) ?? '');
    } else {
      _cookie = displayText(stored);
    }
    if (sessionExpiry?.isAfter(DateTime.now()) == false) await clear();
  }

  Future<void> _writeSession(String? value) {
    final write = _storageWrites.then(
      (_) => value == null
          ? _storage.delete(key: _storageKey)
          : _storage.write(key: _storageKey, value: value),
    );
    _storageWrites = write.catchError((Object _) {});
    return write;
  }

  Future<void> clear() {
    invalidateRequests();
    _cookie = null;
    sessionExpiry = null;
    return configured ? _writeSession(null) : Future.value();
  }

  Uri? mediaUri(String? value) {
    if (value == null) return null;
    final path = Uri.tryParse(value);
    if (path == null) return null;
    final uri = path.hasScheme ? path : origin?.resolveUri(path);
    return uri?.scheme == 'https' &&
            uri!.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? uri
        : null;
  }

  Future<Json> get(String path, {Json? query, bool private = false}) =>
      _request('GET', path, query: query, private: private);

  Future<Json> patch(String path, {required Json data, bool private = false}) =>
      _request('PATCH', path, data: data, private: private);

  Future<Json> post(
    String path, {
    Object? data,
    bool private = false,
    String? key,
    bool Function()? acceptSession,
  }) => _request(
    'POST',
    path,
    data: data,
    private: private,
    key: key,
    acceptSession: acceptSession,
  );

  Future<Json> _request(
    String method,
    String path, {
    Json? query,
    Object? data,
    bool private = false,
    String? key,
    bool Function()? acceptSession,
  }) async {
    final base = origin;
    if (base == null) {
      throw const ShopError('Alamat ERP untuk aplikasi belum dikonfigurasi.');
    }
    final target = base.resolve(path);
    if (target.origin != base.origin) {
      throw const ShopError('Alamat layanan tidak valid.');
    }
    if (private && _cookie == null) {
      throw const ShopError('Masuk lagi untuk melanjutkan.', status: 401);
    }
    final generation = _generation;
    try {
      final response = await _dio.request<Object?>(
        target.toString(),
        queryParameters: query,
        data: data,
        options: Options(
          method: method,
          headers: {
            'Accept': 'application/json',
            'X-Requested-With': 'XMLHttpRequest',
            if (private) 'Cookie': '$_cookieName=$_cookie',
            'Idempotency-Key': ?key,
          },
        ),
      );
      if (generation != _generation) {
        throw const ShopError('Sesi telah berubah.', status: 401);
      }
      if (response.data is! Json) {
        throw const ShopError('Respons ERP belum bisa dibaca.');
      }
      final body = object(response.data);
      if (acceptSession != null) {
        if (!acceptSession()) {
          throw const ShopError('Proses masuk telah dibatalkan.');
        }
        Cookie? session;
        for (final header in response.headers['set-cookie'] ?? <String>[]) {
          if (!header.startsWith('$_cookieName=')) continue;
          session = Cookie.fromSetCookieValue(header);
          break;
        }
        if (session == null ||
            !session.httpOnly ||
            session.value.isEmpty ||
            (session.maxAge ?? 1) <= 0) {
          throw const ShopError('ERP belum menerbitkan sesi pelanggan.');
        }
        final maxAge = session.maxAge;
        final expiry =
            DateTime.tryParse(displayText(body['session_expires_at']) ?? '') ??
            (maxAge == null
                ? session.expires
                : DateTime.now().add(Duration(seconds: maxAge)));
        await _writeSession(
          jsonEncode({
            'cookie': session.value,
            if (expiry != null) 'expiry': expiry.toIso8601String(),
          }),
        );
        if (generation != _generation || !acceptSession()) {
          if (generation == _generation) await clear();
          throw const ShopError('Proses masuk telah dibatalkan.');
        }
        _cookie = session.value;
        sessionExpiry = expiry;
      }
      return body;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 && private && generation == _generation) {
        final cleared = clear();
        onUnauthorized?.call();
        await cleared;
      }
      final body = object(error.response?.data);
      final code = displayText(body['code']);
      final seconds =
          int.tryParse(error.response?.headers.value('retry-after') ?? '') ??
          number(body['retryAfterSeconds'])?.toInt();
      throw ShopError(
        switch (code) {
          'INVALID_OTP_CODE' => 'Kode OTP salah. Periksa dan coba lagi.',
          'OTP_EXPIRED' => 'Kode OTP kedaluwarsa. Kirim kode baru.',
          'OTP_MAX_ATTEMPTS' => 'Batas percobaan tercapai. Kirim kode baru.',
          'OTP_ALREADY_USED' ||
          'OTP_CHALLENGE_NOT_FOUND' => 'Kirim kode OTP baru.',
          'ACCOUNT_ALREADY_EXISTS' => 'Kontak sudah terdaftar. Pilih Masuk.',
          'LEGACY_REQUIRES_REREGISTER' =>
            'Pilih Daftar untuk memulihkan akun dengan OTP.',
          'ACCOUNT_NOT_FOUND' => 'Akun belum ditemukan. Pilih Daftar.',
          'PHONE_ALREADY_IN_USE' => 'Nomor WhatsApp sudah digunakan akun lain.',
          'VALIDATION_ERROR' =>
            'Periksa nama, email, nomor WhatsApp, dan perusahaan.',
          _ => switch (status) {
            401 => 'Masuk lagi untuk melanjutkan.',
            403 => 'Akses ke data ini tidak tersedia.',
            404 => 'Data ini tidak tersedia.',
            409 => 'Data telah berubah. Segarkan untuk meninjau kembali.',
            422 => 'Periksa kembali data yang diisi.',
            429 => 'Tunggu sebelum mencoba kembali.',
            _ => 'Layanan belum dapat dihubungi. Coba lagi.',
          },
        },
        status: status,
        code: code,
        retryAfter: status == 429
            ? Duration(seconds: seconds?.clamp(1, 3600) ?? 30)
            : null,
      );
    }
  }
}
