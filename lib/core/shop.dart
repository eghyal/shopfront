import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

import 'erp.dart';
import 'operations.dart';
import 'store.dart';

class Shop extends ChangeNotifier {
  Shop(this.erp, this.store) {
    operations = Operations(erp, store, () => owner);
    erp.onUnauthorized = expire;
  }

  final Erp erp;
  final ShopStore store;
  late final Operations operations;
  Json settings = {};
  Json? customer;
  bool sessionChecking = false;
  bool guestMerged = false;
  bool signingOut = false;
  String? expiredOwner;
  int _sessionGeneration = 0;
  Timer? _expiry;
  List<Json> cart = [];

  String get owner {
    final id = identifier(customer?['shop_customer_id'] ?? customer?['id']);
    return id == null ? ShopStore.guest : 'customer:$id';
  }

  bool get signedIn => owner != ShopStore.guest;
  bool available(String feature) {
    final capabilities = object(settings['capabilities']);
    if (feature == 'orders' && capabilities['orders_owner_scoped'] != true) {
      return false;
    }
    return capabilities[feature] == true;
  }

  Set<String> _favorites = {};
  final _pendingFavorites = <(String, String)>{};
  bool isFavorite(String id) => _favorites.contains(id);
  bool savingFavorite(String id) => _pendingFavorites.contains((owner, id));

  Future<void> _loadFavorites() async {
    final scope = owner;
    final generation = _sessionGeneration;
    Set<String> ids;
    try {
      ids = await store.favorites(scope);
    } on Exception {
      // An unavailable preference must not invalidate a verified session.
      return;
    }
    if (scope != owner || generation != _sessionGeneration) return;
    _favorites = ids;
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    final scope = owner;
    final generation = _sessionGeneration;
    final key = (scope, id);
    if (!_pendingFavorites.add(key)) return;
    final next = !isFavorite(id);
    notifyListeners();
    try {
      await store.setFavorite(scope, id, next);
      if (scope != owner || generation != _sessionGeneration) return;
      if (next) {
        _favorites.add(id);
      } else {
        _favorites.remove(id);
      }
    } finally {
      _pendingFavorites.remove(key);
      if (scope == owner && generation == _sessionGeneration) notifyListeners();
    }
  }

  Future<void> start() async {
    await Future.wait([
      loadSettings(),
      _restore(),
      refreshCart(),
      _loadFavorites(),
    ]);
  }

  Future<void> _restore() async {
    try {
      await erp.restore();
      if (erp.hasSession) await verify();
    } catch (_) {
      expire();
    }
  }

  Future<void> loadSettings() async {
    try {
      settings = await erp.get('/api/shop/mobile-config');
      notifyListeners();
    } on ShopError catch (error) {
      if (error.status == 404) {
        settings = {
          'capabilities': {'privacy': true},
        };
        notifyListeners();
      }
    }
  }

  Future<bool> verify() async {
    if (sessionChecking || signingOut) return false;
    final generation = _sessionGeneration;
    sessionChecking = true;
    notifyListeners();
    try {
      final session = await erp.get(
        '/api/shop/customer-session',
        private: true,
      );
      if (generation != _sessionGeneration) return false;
      final data = object(session['data']);
      final profile = object(session['customer'] ?? data['customer'] ?? data);
      final id = identifier(
        profile['shop_customer_id'] ?? profile['customer_id'] ?? profile['id'],
      );
      final expires =
          DateTime.tryParse(
            displayText(
                  session['session_expires_at'] ?? data['session_expires_at'],
                ) ??
                '',
          ) ??
          erp.sessionExpiry;
      if (expires?.isAfter(DateTime.now()) == false) {
        final cleared = erp.clear();
        expire();
        await cleared;
        return false;
      }
      if (id == null) return false;
      final merged = await store.activate('customer:$id', const Uuid().v4());
      if (generation != _sessionGeneration) return false;
      guestMerged = merged || (guestMerged && owner == 'customer:$id');
      if (owner != 'customer:$id') _favorites = {};
      customer = _safeProfile({
        ...profile,
        'id': id,
        'shop_customer_id': id,
        'cart_snapshot': session['cart_snapshot'] ?? profile['cart_snapshot'],
      });
      await _loadFavorites();
      if (generation != _sessionGeneration) return false;
      _expiry?.cancel();
      if (expires != null) {
        _expiry = Timer(expires.difference(DateTime.now()), () {
          final cleared = erp.clear();
          expire();
          unawaited(cleared.catchError((Object _) {}));
        });
      }
      await refreshCart();
      return owner == 'customer:$id';
    } on ShopError {
      return false;
    } finally {
      sessionChecking = false;
      notifyListeners();
    }
  }

  Json _safeProfile(Json profile) {
    final safe = {...profile};
    if (!{'GOOGLE', 'OTP'}.contains(safe['auth_provider'])) {
      safe.remove('auth_provider');
    }
    return safe;
  }

  Future<void> updateProfile(Json fields) async {
    final generation = _sessionGeneration;
    final result = await erp.patch(
      '/api/shop/customer-profile',
      data: fields,
      private: true,
    );
    if (generation != _sessionGeneration || !signedIn) return;
    final profile = object(result['data']);
    if (identifier(profile['shop_customer_id'] ?? profile['id']) !=
        owner.substring('customer:'.length)) {
      throw const ShopError('Profil pelanggan belum dapat dibaca.');
    }
    customer = _safeProfile({...?customer, ...profile});
    notifyListeners();
  }

  void expire() {
    _sessionGeneration++;
    _expiry?.cancel();
    if (signedIn) expiredOwner = owner;
    customer = null;
    _favorites = {};
    unawaited(_loadFavorites());
    cart = [];
    notifyListeners();
    refreshCart();
  }

  Future<void> logout({bool erased = false}) async {
    if (signingOut) return;
    signingOut = true;
    erp.invalidateRequests();
    _sessionGeneration++;
    final previous = owner;
    try {
      if (!erased && erp.hasSession) {
        try {
          await erp.post('/api/shop/auth/logout', private: true);
        } on ShopError catch (e) {
          if (e.status != 401) rethrow;
        }
      }
      final cleared = erp.clear();
      expire();
      expiredOwner = null;
      guestMerged = false;
      await cleared;
      if (erased) await store.forget(previous);
      await refreshCart();
    } finally {
      signingOut = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sessionGeneration++;
    _expiry?.cancel();
    erp.onUnauthorized = null;
    super.dispose();
  }

  Future<void> refreshCart() async {
    final scope = owner;
    final rows = await store.cart(scope);
    if (scope != owner) return;
    cart = rows;
    notifyListeners();
  }

  Future<void> setQty(String id, int? qty) async {
    final scope = owner;
    await store.setQty(scope, id, qty, const Uuid().v4());
    await refreshCart();
  }
}

class ShopScope extends InheritedNotifier<Shop> {
  const ShopScope({super.key, required Shop shop, required super.child})
    : super(notifier: shop);
  static Shop of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShopScope>()!.notifier!;
  static Shop read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ShopScope>()!.notifier!;
}
