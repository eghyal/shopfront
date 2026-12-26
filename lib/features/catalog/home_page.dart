import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/shop.dart';
import '../../core/ui.dart';
import '../cart/cart_page.dart';
import '../rfq/rfq_page.dart';
import 'catalog_page.dart';
import 'catalog_motion.dart';
import 'product.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.catalog, required this.visible});
  final VoidCallback catalog;
  final bool visible;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final pages = PageController();
  List<Product> products = [];
  String? error;
  int serial = 0;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.visible && state == AppLifecycleState.resumed) load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    pages.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final request = ++serial;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final (items, _) = await Catalog(ShopScope.read(context).erp).list();
      if (!mounted || request != serial) return;
      products = items;
    } catch (e) {
      if (mounted && request == serial) error = messageFor(e);
    } finally {
      if (mounted && request == serial) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      if (loading) return progress();
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Image.asset('assets/brand/paving-single-640.webp', height: 160),
              Text(
                error ?? 'Belum ada produk yang ditayangkan.',
                textAlign: TextAlign.center,
              ),
              TextButton(onPressed: load, child: const Text('Muat ulang')),
              FilledButton(
                onPressed: widget.catalog,
                child: const Text('Lihat katalog'),
              ),
              TextButton(
                onPressed: () => push(context, const RfqPage()),
                child: const Text('Minta penawaran proyek'),
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: load,
      child: PageView.builder(
        controller: pages,
        scrollDirection: Axis.vertical,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: products.length,
        allowImplicitScrolling: true,
        itemBuilder: (context, i) => _Slide(
          key: ValueKey(products[i].id),
          product: products[i],
          index: i,
          count: products.length,
          openCatalog: widget.catalog,
        ),
      ),
    );
  }
}

class _Slide extends StatefulWidget {
  const _Slide({
    super.key,
    required this.product,
    required this.index,
    required this.count,
    required this.openCatalog,
  });
  final Product product;
  final int index, count;
  final VoidCallback openCatalog;
  @override
  State<_Slide> createState() => _SlideState();
}

class _SlideState extends State<_Slide> {
  double dx = 0;
  bool busy = false;
  Product get product => widget.product;
  final tag = Object();
  Future<void> save(bool cart) async {
    if (busy) return;
    final shop = ShopScope.read(context), owner = shop.owner;
    final p = product;
    setState(() => busy = true);
    try {
      if (!cart) {
        if (!shop.isFavorite(p.id)) await shop.toggleFavorite(p.id);
        if (mounted && shop.owner == owner && shop.isFavorite(p.id)) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              const SnackBar(
                duration: Duration(milliseconds: 1100),
                content: Text('Tersimpan di wishlist'),
              ),
            );
        }
      } else {
        final old = shop.cart.where((r) => r['item_id'] == p.id).firstOrNull;
        final total = (old?['qty'] as int? ?? 0) + p.minimum;
        final state = p.purchase(total);
        if (state != PurchaseState.ready) {
          if (state == PurchaseState.quote) {
            await push(context, RfqPage(product: p, initialQty: p.minimum));
          } else {
            notice(context, p.explain(state));
          }
          return;
        }
        await shop.setQty(p.id, total);
        if (!mounted || owner != shop.owner) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              persist: false,
              duration: const Duration(seconds: 2),
              content: Text('+ ${p.minimum} ${p.uom} di keranjang'),
              action: SnackBarAction(
                label: 'Lihat',
                onPressed: () {
                  if (mounted) openCart(context);
                },
              ),
            ),
          );
      }
      HapticFeedback.lightImpact();
    } catch (e) {
      if (mounted && shop.owner == owner) notice(context, messageFor(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = product;
    final uri = ShopScope.read(context).erp.mediaUri(p.gallery.firstOrNull);
    final reduced = ShopMotion.reduced(context);
    final photoTag = uri == null || reduced ? null : tag;
    void detail() =>
        push(context, ProductPage(p.id, photoTag: photoTag, preview: uri));
    return LayoutBuilder(
      builder: (context, box) {
        final threshold = (box.maxWidth * .22).clamp(64, 116);
        final small = box.maxHeight < 420;
        final image = uri == null
            ? _Fallback(p.name)
            : Image.network(
                uri.toString(),
                fit: BoxFit.cover,
                cacheWidth:
                    (box.maxWidth * MediaQuery.devicePixelRatioOf(context))
                        .ceil()
                        .clamp(1, 1440),
                errorBuilder: (_, _, _) => _Fallback(p.name),
              );
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) =>
              setState(() => dx = (dx + d.delta.dx).clamp(-165, 165)),
          onHorizontalDragCancel: () => setState(() => dx = 0),
          onHorizontalDragEnd: (d) {
            final distance = dx;
            setState(() => dx = 0);
            if (distance.abs() >= threshold ||
                distance.abs() > 32 &&
                    d.velocity.pixelsPerSecond.dx * distance.sign > 700) {
              save(distance > 0);
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                button: true,
                label: 'Detail ${p.name}',
                child: GestureDetector(
                  onTap: detail,
                  child: AnimatedSlide(
                    offset: Offset(reduced ? 0 : dx / box.maxWidth * .14, 0),
                    duration: dx == 0
                        ? ShopMotion.duration(context, ShopMotion.enter)
                        : Duration.zero,
                    child: photoTag == null
                        ? image
                        : Hero(tag: photoTag, child: image),
                  ),
                ),
              ),
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x55000000),
                        Colors.transparent,
                        Colors.transparent,
                        Color(0xe8110e0b),
                        Color(0xff151211),
                      ],
                      stops: [0, .22, .42, .85, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 18,
                right: 12,
                child: Row(
                  children: [
                    Text(
                      '${(widget.index + 1).toString().padLeft(2, "0")}  /  ${widget.count}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        shadows: [Shadow(blurRadius: 6, color: Colors.black54)],
                        fontSize: 12,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    IconButton.filledTonal(
                      tooltip: 'Buka katalog',
                      onPressed: widget.openCatalog,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black38,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.grid_view_rounded, size: 20),
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: small ? 10 : 24,
                left: 18,
                right: 16,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: detail,
                        child: DefaultTextStyle(
                          style: const TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            color: Colors.white,
                          ),
                          child: FittedBox(
                            alignment: Alignment.bottomLeft,
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: box.maxWidth - 108,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!small)
                                    Text(
                                      (p.category ?? 'Paving Joss')
                                          .toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                  const SizedBox(height: 6),
                                  Text(
                                    p.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: small ? 22 : 31,
                                      fontWeight: FontWeight.w800,
                                      height: 1.14,
                                      letterSpacing: -1,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${p.priceLabel}${p.quoteOnly || p.uom == null ? "" : " / ${p.uom}"}',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (!small) ...[
                                    const SizedBox(height: 20),
                                    const Text(
                                      '← Wishlist     •     Keranjang →',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FavoriteButton(p.id),
                        const SizedBox(height: 10),
                        IconButton.filled(
                          tooltip: p.purchase(p.minimum) == PurchaseState.quote
                              ? 'Minta penawaran'
                              : 'Tambah ke keranjang',
                          onPressed: busy ? null : () => save(true),
                          style: IconButton.styleFrom(
                            minimumSize: const Size.square(50),
                          ),
                          icon: Icon(
                            p.purchase(p.minimum) == PurchaseState.quote
                                ? Icons.request_quote_outlined
                                : Icons.add_shopping_cart_rounded,
                          ),
                        ),
                        if (!small)
                          IconButton(
                            tooltip: 'Detail produk',
                            onPressed: detail,
                            color: Colors.white,
                            icon: const Icon(Icons.arrow_outward_rounded),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (dx.abs() > 12)
                Center(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: (dx.abs() / threshold).clamp(.35, 1.0),
                      child: Chip(
                        avatar: Icon(
                          dx > 0 ? Icons.shopping_bag_outlined : Icons.favorite,
                          color: brandRed,
                        ),
                        label: Text(dx > 0 ? 'Keranjang' : 'Wishlist'),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback(this.name);
  final String name;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xffe2dbd0), Color(0xffa79a8b)],
      ),
    ),
    child: Align(
      alignment: const Alignment(0, -.28),
      child: !name.toLowerCase().contains('paving')
          ? Image.asset(
              'assets/brand/paving_mark.png',
              width: 92,
              semanticLabel: 'Foto produk belum tersedia',
            )
          : Image.asset(
              name.toLowerCase().contains('hexa')
                  ? 'assets/brand/paving-hex.webp'
                  : 'assets/brand/paving-single-640.webp',
              semanticLabel:
                  'Ilustrasi Paving Joss, foto produk belum tersedia',
            ),
    ),
  );
}
