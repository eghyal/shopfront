import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/erp.dart';
import '../../core/shop.dart';

const _channel = MethodChannel('id.pavingjoss.shop/google');
const _clientId = String.fromEnvironment('SHOP_GOOGLE_SERVER_CLIENT_ID');

Future<void> discardLegacyAuthAttempt(Erp erp) async {
  if (!erp.configured) return;
  const storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  await storage.delete(key: 'social-attempt:${erp.origin!.origin}');
}

Future<bool?> signInWithGoogle(Shop shop, bool Function() isCurrent) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    throw const ShopError('Login Google tersedia di aplikasi Android.');
  }
  if (_clientId.isEmpty) {
    throw const ShopError(
      'Login Google belum dikonfigurasi pada versi aplikasi ini.',
    );
  }
  final generation = shop.erp.sessionGeneration;
  bool accept() =>
      isCurrent() &&
      !shop.signingOut &&
      generation == shop.erp.sessionGeneration;
  if (!shop.available('google_id_token')) await shop.loadSettings();
  if (!accept()) return null;
  if (!shop.available('google_id_token')) {
    throw const ShopError('Login Google belum aktif di server Shopfront.');
  }
  final random = Random.secure();
  final nonce = base64UrlEncode(List.generate(32, (_) => random.nextInt(256)));
  final idToken = await _channel.invokeMethod<String>('signIn', {
    'clientId': _clientId,
    'nonce': sha256.convert(utf8.encode(nonce)).toString(),
  });
  if (!accept() || idToken == null) return null;
  await shop.erp.post(
    '/api/shop/auth/oauth/exchange',
    data: {
      'provider': 'GOOGLE',
      'id_token': idToken,
      'nonce': nonce,
      'consents': {'marketing': false, 'profiling': false},
    },
    acceptSession: accept,
  );
  return shop.verify();
}
