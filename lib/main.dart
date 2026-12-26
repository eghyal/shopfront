import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'core/erp.dart';
import 'core/shop.dart';
import 'core/store.dart';
import 'core/ui.dart';
import 'features/account/account_page.dart';
import 'features/auth/social.dart';
import 'features/cart/cart_page.dart';
import 'features/catalog/catalog_page.dart';
import 'features/catalog/home_page.dart';
import 'features/orders/orders_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ShopBootstrap());
}

class ShopBootstrap extends StatefulWidget {
  const ShopBootstrap({super.key});
  @override
  State<ShopBootstrap> createState() => _ShopBootstrapState();
}

class _ShopBootstrapState extends State<ShopBootstrap> {
  late Future<Shop> _open = _init();
  Future<Shop> _init() async {
    final origin = Erp.buildOrigin;
    final namespace = sha256
        .convert(utf8.encode(origin?.origin ?? 'offline'))
        .toString()
        .substring(0, 16);
    final store = await ShopStore.open(namespace: namespace);
    return Shop(Erp(origin), store);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Shop>(
    future: _open,
    builder: (context, result) {
      if (result.data case final shop?) return ShopApp(shop: shop);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: shopTheme(),
        themeMode: ThemeMode.light,
        themeAnimationDuration: ShopMotion.duration(
          context,
          MotionTokens.theme,
        ),
        themeAnimationCurve: MotionTokens.moveInPlace,
        home: Scaffold(
          body: result.hasError
              ? Problem(
                  'Penyimpanan perangkat belum dapat dibuka.',
                  retry: () => setState(() => _open = _init()),
                )
              : progress(),
        ),
      );
    },
  );
}

class ShopApp extends StatefulWidget {
  const ShopApp({super.key, required this.shop, this.start = true});
  final Shop shop;
  final bool start;
  @override
  State<ShopApp> createState() => _ShopAppState();
}

class _ShopAppState extends State<ShopApp> with WidgetsBindingObserver {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.start) unawaited(_init());
  }

  Future<void> _init() async {
    await widget.shop.start();
    if (!mounted) return;
    _initialized = true;
    await discardLegacyAuthAttempt(widget.shop.erp).catchError((Object _) {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_initialized) return;
    final shop = widget.shop;
    unawaited(shop.loadSettings());
    if (shop.erp.hasSession) unawaited(shop.verify());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ShopScope(
    shop: widget.shop,
    child: MaterialApp(
      title: 'Paving Joss Shop',
      debugShowCheckedModeBanner: false,
      theme: shopTheme(),
      themeMode: ThemeMode.light,
      themeAnimationDuration: ShopMotion.duration(context, MotionTokens.theme),
      themeAnimationCurve: MotionTokens.moveInPlace,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const ShopHome(),
    ),
  );
}

class ShopHome extends StatefulWidget {
  const ShopHome({super.key});
  @override
  State<ShopHome> createState() => _ShopHomeState();
}

class _ShopHomeState extends State<ShopHome> {
  final _search = TextEditingController();
  int _tab = 0;
  void _select(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_tab == index) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = index);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: _tab == 0 ? brandRed : null,
      foregroundColor: _tab == 0 ? Colors.white : null,
      shape: _tab == 0
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
            )
          : null,
      scrolledUnderElevation: 0,
      leading: _tab == 0 ? const CartIcon() : null,
      centerTitle: _tab == 0,
      titleSpacing: _tab == 0 ? 0 : 16,
      title: _tab == 0
          ? FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Image.asset(
                      'assets/brand/paving_mark.png',
                      width: 26,
                      height: 26,
                      semanticLabel: 'Paving Joss',
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Spesialis Jangka Panjang',
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      letterSpacing: -.6,
                    ),
                  ),
                ],
              ),
            )
          : Text(['Beranda', 'Katalog', 'Pesanan', 'Akun'][_tab]),
      actions: _tab < 2
          ? [
              IconButton(
                tooltip: 'Wishlist',
                onPressed: () => push(context, const WishlistPage()),
                icon: const Icon(Icons.favorite_border_rounded),
              ),
              if (_tab == 1) const CartIcon(),
            ]
          : null,
    ),
    body: SafeArea(
      top: false,
      bottom: false,
      child: _ShopTabs(
        index: _tab,
        children: [
          HomePage(catalog: () => _select(1), visible: _tab == 0),
          CatalogPage(search: _search),
          OrdersPage(visible: _tab == 2),
          const AccountPage(),
        ],
      ),
    ),
    bottomNavigationBar: Stack(
      children: [
        NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _select,
          animationDuration: ShopMotion.duration(context, ShopMotion.enter),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view),
              label: 'Katalog',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Pesanan',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Akun',
            ),
          ],
        ),
        PositionedDirectional(
          start: 0,
          end: 0,
          top: 0,
          child: IgnorePointer(
            child: TabMarker(
              position: _tab * 2 / 3 - 1,
              child: FractionallySizedBox(
                widthFactor: .25,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: brandRed,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const SizedBox(width: 28, height: 3),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ShopTabs extends StatelessWidget {
  const _ShopTabs({required this.index, required this.children});
  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IndexedStack(
    index: index,
    children: [
      for (var i = 0; i < children.length; i++)
        TickerMode(
          enabled: index == i,
          child: HeroMode(
            enabled: index == i,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: index == i ? 1.0 : 0.0),
              duration: index == i
                  ? ShopMotion.duration(context, ShopMotion.enter)
                  : Duration.zero,
              curve: ShopMotion.curve,
              builder: (_, t, child) => Transform.translate(
                offset: Offset(0, 12 * (1 - t)),
                child: Transform.scale(scale: .982 + .018 * t, child: child),
              ),
              child: children[i],
            ),
          ),
        ),
    ],
  );
}
