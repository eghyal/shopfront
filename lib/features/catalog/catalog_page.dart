import 'dart:async';

import 'reviews.dart';
import 'campaign.dart';
import '../auth/auth_page.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/erp.dart';
import '../../core/shop.dart';
import '../../core/ui.dart';
import '../cart/cart_page.dart';
import '../rfq/rfq_page.dart';
import 'product.dart';
import 'catalog_motion.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    required this.search,
    this.featured = false,
    this.wishlist = false,
  });
  final TextEditingController search;
  final bool featured, wishlist;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  static const sorts = {
    'popular': 'Unggulan',
    'price_asc': 'Harga terendah',
    'price_desc': 'Harga tertinggi',
    'name_asc': 'Nama A–Z',
  };
  Timer? _delay;
  int _request = 0;
  bool loading = true;
  String? error;
  String? category;
  bool onlyFavorites = false;
  String sort = 'popular';
  List<String> categories = [];
  List<Product> products = [];

  @override
  void initState() {
    super.initState();
    onlyFavorites = widget.wishlist;
    grid = !widget.wishlist;
    widget.search.addListener(_schedule);
    _load();
  }

  void _schedule() {
    _delay?.cancel();
    _request++;
    _delay = Timer(const Duration(milliseconds: 300), _load);
  }

  Future<void> _load() async {
    _delay?.cancel();
    final request = ++_request;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final (rows, filters) = await Catalog(ShopScope.read(context).erp).list(
        query: widget.search.text.trim(),
        category: category,
        sort: sort,
        featured: widget.featured,
      );
      if (!mounted || request != _request) return;
      setState(() {
        products = rows;
        if (filters.isNotEmpty) categories = filters;
        loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        error = messageFor(e);
        loading = false;
      });
    }
  }

  Future<void> _filter() async {
    var pendingCategory = category;
    var pendingSort = sort;
    var favorites = onlyFavorites;
    final selected = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      sheetAnimationStyle: ShopMotion.reduced(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: MotionTokens.moderate,
              reverseDuration: MotionTokens.fast,
            ),
      useSafeArea: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        minChildSize: .35,
        initialChildSize: .65,
        maxChildSize: .95,
        snap: !ShopMotion.reduced(context),
        snapSizes: const [.65],
        builder: (context, scrollController) => StatefulBuilder(
          builder: (context, update) => SafeArea(
            child: SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Filter katalog',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (!widget.wishlist)
                    SwitchListTile.adaptive(
                      title: const Text('Hanya favorit'),
                      contentPadding: EdgeInsets.zero,
                      value: favorites,
                      onChanged: (value) => update(() => favorites = value),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      ChoiceChip(
                        label: const Text('Semua'),
                        selected: pendingCategory == null,
                        onSelected: (_) => update(() => pendingCategory = null),
                      ),
                      for (final value in categories)
                        ChoiceChip(
                          label: Text(value),
                          selected: value == pendingCategory,
                          onSelected: (_) =>
                              update(() => pendingCategory = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: pendingSort,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Urutan'),
                    items: [
                      for (final entry in sorts.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) =>
                        update(() => pendingSort = value ?? 'popular'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () {
                      pendingCategory = null;
                      pendingSort = 'popular';
                      favorites = widget.wishlist;
                      Navigator.pop(context, true);
                    },
                    child: const Text('Atur ulang'),
                  ),
                  PrimaryAction('Terapkan', () => Navigator.pop(context, true)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted || selected != true) return;
    setState(() {
      category = pendingCategory;
      sort = pendingSort;
      onlyFavorites = favorites;
    });
    await _load();
  }

  @override
  void dispose() {
    _delay?.cancel();
    widget.search.removeListener(_schedule);
    super.dispose();
  }

  bool grid = true;
  late Future<Json> campaign = shopCampaign(ShopScope.read(context).erp);
  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final visible = onlyFavorites
        ? products.where((p) => shop.isFavorite(p.id)).toList()
        : products;
    return Panel(
      width: 1060,
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final cols = !grid
              ? 1
              : (box.maxWidth / (102 * scale.clamp(1, 2))).floor().clamp(
                  1,
                  box.maxWidth >= 650 ? 6 : 3,
                );
          final list = cols == 1;
          final controls = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: grid ? 'Tampilan daftar' : 'Tampilan grid',
                onPressed: () => setState(() => grid = !grid),
                icon: Icon(
                  grid ? Icons.view_list_outlined : Icons.grid_view_rounded,
                ),
              ),
              IconButton(
                tooltip: 'Filter',
                onPressed: _filter,
                icon: Badge(
                  isLabelVisible: onlyFavorites || category != null,
                  child: const Icon(Icons.tune),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Urutkan',
                icon: Icon(
                  Icons.swap_vert_rounded,
                  color: sort == 'popular' ? authInk : brandRed,
                ),
                initialValue: sort,
                onSelected: (value) {
                  sort = value;
                  _load();
                },
                itemBuilder: (_) => [
                  for (final s in sorts.entries)
                    PopupMenuItem(value: s.key, child: Text(s.value)),
                ],
              ),
            ],
          );
          final field = SearchField(controller: widget.search, submit: _load);
          return RefreshIndicator(
            onRefresh: () async {
              if (!widget.wishlist) campaign = shopCampaign(shop.erp);
              await _load();
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                if (!widget.wishlist)
                  SliverToBoxAdapter(
                    child: FutureBuilder<Json>(
                      future: campaign,
                      builder: (_, snapshot) =>
                          CampaignBanner(snapshot.data ?? const {}),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 48 + 16 * (scale - 1),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: categories.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final name = i == 0 ? null : categories[i - 1];
                        final selected = category == name;
                        return Center(
                          child: ChoiceChip(
                            label: Text(name ?? 'Semua'),
                            selected: selected,
                            showCheckmark: false,
                            shape: const StadiumBorder(),
                            side: BorderSide(
                              color: selected ? brandRed : authLines,
                            ),
                            selectedColor: brandRed,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : authInk,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                            onSelected: (_) {
                              category = name;
                              _load();
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 6, 12),
                    child: box.maxWidth < 350 || scale > 1.25
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [field, controls],
                          )
                        : Row(
                            children: [
                              Expanded(child: field),
                              controls,
                            ],
                          ),
                  ),
                ),
                if (loading)
                  const SliverToBoxAdapter(
                    child: LinearProgressIndicator(minHeight: 2),
                  )
                else if (error != null)
                  SliverToBoxAdapter(child: Problem(error!, retry: _load))
                else if (visible.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          Text(
                            onlyFavorites
                                ? 'Belum ada produk wishlist yang cocok.'
                                : 'Produk tidak ditemukan.',
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: () {
                              widget.search.clear();
                              category = null;
                              onlyFavorites = widget.wishlist;
                              sort = 'popular';
                              _load();
                            },
                            child: const Text('Atur ulang pencarian'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    sliver: SliverList.builder(
                      itemCount: (visible.length / cols).ceil(),
                      itemBuilder: (context, row) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (int i = row * cols; i < (row + 1) * cols; i++)
                              Expanded(
                                child: i >= visible.length
                                    ? const SizedBox.shrink()
                                    : Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                        ),
                                        child: ShopReveal(
                                          index: row,
                                          child: ProductTile(
                                            visible[i],
                                            key: ValueKey(visible[i].id),
                                            compact: list,
                                            refresh: _load,
                                          ),
                                        ),
                                      ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (!widget.wishlist)
                  SliverToBoxAdapter(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () =>
                              push(context, const WishlistPage(recent: true)),
                          child: const Text('Terakhir dilihat'),
                        ),
                        TextButton(
                          onPressed: () => push(context, const RfqPage()),
                          child: const Text('Minta penawaran'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key, this.recent = false});
  final bool recent;
  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.recent ? 'Terakhir dilihat' : 'Wishlist'),
      actions: const [CartIcon()],
    ),
    body: widget.recent
        ? FutureBuilder<List<String>>(
            future: ShopScope.read(context).store.recent(),
            builder: (_, result) {
              if (!result.hasData) {
                return result.hasError
                    ? const Center(child: Text('Riwayat tidak tersedia'))
                    : progress();
              }
              if (result.data!.isEmpty) {
                return const Center(child: Text('Belum ada riwayat produk.'));
              }
              return ListView(
                children: [
                  for (final id in result.data!)
                    FutureBuilder<Product>(
                      future: Catalog(ShopScope.read(context).erp).detail(id),
                      builder: (_, p) => p.hasData
                          ? ProductTile(p.data!, compact: true)
                          : const SizedBox.shrink(),
                    ),
                ],
              );
            },
          )
        : CatalogPage(search: search, wishlist: true),
  );
}

class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    this.submit,
    this.onBrand = false,
  });
  final bool onBrand;
  final TextEditingController controller;
  final VoidCallback? submit;
  @override
  Widget build(BuildContext context) {
    final ink = onBrand ? Colors.white : authInk;
    OutlineInputBorder edge(bool focus) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(focus ? 18 : 30),
      borderSide: BorderSide(
        width: focus ? 1.6 : 1,
        color: onBrand
            ? (focus ? Colors.white : Colors.white60)
            : (focus ? brandRed : authOutline),
      ),
    );
    return TextField(
      controller: controller,
      style: TextStyle(color: ink, fontSize: 15, fontWeight: FontWeight.w600),
      cursorColor: onBrand ? Colors.white : brandRed,
      onSubmitted: (_) => submit?.call(),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        fillColor: onBrand ? const Color(0x25000000) : Colors.white,
        enabledBorder: edge(false),
        focusedBorder: edge(true),
        hintText: 'Cari produk',
        hintStyle: TextStyle(
          color: onBrand ? Colors.white : const Color(0xff57534e),
          fontSize: 14,
        ),
        prefixIcon: Icon(Icons.search_rounded, color: ink),
        suffixIcon: ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) => AnimatedSwitcher(
            duration: ShopMotion.duration(context, ShopMotion.fast),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: controller.clear,
                    icon: Icon(Icons.close_rounded, color: ink),
                  ),
          ),
        ),
      ),
    );
  }
}

class ProductTile extends StatefulWidget {
  const ProductTile(
    this.product, {
    super.key,
    this.compact = false,
    this.refresh,
  });
  final Product product;
  final bool compact;
  final VoidCallback? refresh;
  @override
  State<ProductTile> createState() => _ProductTileState();
}

class _ProductTileState extends State<ProductTile> {
  final photoTag = Object();
  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final list = widget.compact;
    final uri = ShopScope.read(context).erp.mediaUri(p.gallery.firstOrNull);
    final tag = uri == null || ShopMotion.reduced(context) ? null : photoTag;
    final photo = _productImage(uri, tag, name: p.name);
    final description = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          p.name,
          style: TextStyle(
            fontSize: list ? 15 : 12,
            fontWeight: FontWeight.w800,
            height: 1.35,
            letterSpacing: -.25,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            p.priceLabel,
            style: TextStyle(
              fontSize: list ? 14 : 12,
              color: brandRed,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (list) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.star_rounded,
                color: Color(0xffdd8700),
                size: 18,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  p.ratingLabel,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ],
    );
    return ShopPress(
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: authLines),
        ),
        child: InkWell(
          onTap: () async {
            await push<void>(
              context,
              ProductPage(p.id, preview: uri, photoTag: tag),
            );
            if (mounted) widget.refresh?.call();
          },
          child: list
              ? Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      SizedBox.square(dimension: 90, child: photo),
                      const SizedBox(width: 14),
                      Expanded(child: description),
                      FavoriteButton(p.id),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AspectRatio(aspectRatio: 1, child: photo),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(9, 9, 9, 12),
                      child: description,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

Widget _productImage(Uri? uri, Object? tag, {String? name}) {
  final photo = ProductPhoto(uri, productName: name);
  return tag == null ? photo : Hero(tag: tag, child: photo);
}

class ProductPage extends StatefulWidget {
  const ProductPage(this.id, {super.key, this.photoTag, this.preview});
  final Object? photoTag;
  final Uri? preview;
  final String id;
  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  late Future<Product> _load;
  final _quantity = TextEditingController();
  int _photo = 0;
  bool _adding = false;
  final _cartStatus = ActionStatus(haptic: true);

  @override
  void initState() {
    super.initState();
    _load = _refresh();
  }

  Future<Product> _refresh() async {
    final shop = ShopScope.read(context);
    try {
      final item = await Catalog(shop.erp).detail(widget.id);
      await shop.store.viewed(item.id);
      if (mounted && _quantity.text.isEmpty) _quantity.text = '${item.minimum}';
      return item;
    } on ShopError catch (e) {
      if (e.status == 404) await shop.store.forgetRecent(widget.id);
      rethrow;
    }
  }

  @override
  void dispose() {
    _cartStatus.dispose();
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Product>(
    future: _load,
    builder: (context, result) {
      final product = result.data;
      final shop = ShopScope.of(context);
      if (result.connectionState != ConnectionState.done || product == null) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail produk'),
            actions: [FavoriteButton(widget.id), const CartIcon()],
          ),
          body: result.connectionState != ConnectionState.done
              ? widget.preview == null
                    ? progress()
                    : Panel(
                        width: 1060,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            AspectRatio(
                              aspectRatio: 1,
                              child: _productImage(
                                widget.preview,
                                widget.photoTag,
                              ),
                            ),
                            const SizedBox(height: 20),
                            const LinearProgressIndicator(
                              semanticsLabel: 'Memuat detail produk',
                            ),
                          ],
                        ),
                      )
              : Problem(
                  messageFor(result.error),
                  retry: () => setState(() => _load = _refresh()),
                ),
        );
      }
      final qty = Product.quantity(_quantity.text);
      final state = product.purchase(qty);
      final photos = product.gallery;
      final photoIndex = photos.isEmpty ? 0 : _photo % photos.length;
      final price = product.price;
      final quote = state == PurchaseState.quote;
      final ready = state == PurchaseState.ready;
      final draft =
          state == PurchaseState.unverified &&
          qty != null &&
          qty >= product.minimum;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Detail produk'),
          actions: [FavoriteButton(widget.id), const CartIcon()],
        ),
        body: Panel(
          width: 1060,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              LayoutBuilder(
                builder: (context, box) {
                  final gallery = Column(
                    children: [
                      AspectRatio(
                        aspectRatio: 1,
                        child: _productImage(
                          shop.erp.mediaUri(
                            photos.isEmpty ? null : photos[photoIndex],
                          ),
                          widget.photoTag,
                          name: product.name,
                        ),
                      ),
                      if (photos.length > 1)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('${photoIndex + 1} dari ${photos.length}'),
                            IconButton(
                              tooltip: 'Foto berikutnya',
                              onPressed: () => setState(() => _photo++),
                              icon: const Icon(Icons.arrow_forward),
                            ),
                          ],
                        ),
                    ],
                  );
                  final details = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      if (product.code case final code?)
                        Text(
                          code,
                          style: const TextStyle(fontFamily: 'JetBrains Mono'),
                        ),
                      const SizedBox(height: 12),
                      if (price != null &&
                          !product.quoteOnly &&
                          product.uom != null) ...[
                        if (price != product.listPrice)
                          Text(
                            rupiah(product.listPrice!),
                            semanticsLabel:
                                'Harga semula ${rupiah(product.listPrice!)}',
                            style: const TextStyle(
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        Text(
                          '${rupiah(price)} / ${product.uom}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ] else
                        Text(
                          product.quoteOnly
                              ? 'Harga sesuai penawaran'
                              : 'Harga belum terverifikasi',
                        ),
                      const SizedBox(height: 12),
                      Text(
                        product.explain(state),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (product.stock != null && !product.quoteOnly)
                        Text('Tersedia ${product.stock} ${product.uom ?? ''}'),
                      Text(
                        'Minimum pembelian ${product.minimum} ${product.uom ?? ''}',
                      ),
                      const SizedBox(height: 16),
                      QuantityField(
                        controller: _quantity,
                        unit: product.uom,
                        changed: () => setState(() {}),
                      ),
                      if (product.specification case final specification?) ...[
                        const SizedBox(height: 20),
                        Text(
                          'Spesifikasi',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(specification),
                      ],
                      if (state == PurchaseState.aboveStock)
                        TextButton(
                          onPressed: () => push(
                            context,
                            RfqPage(product: product, initialQty: qty),
                          ),
                          child: const Text('Minta penawaran'),
                        ),
                    ],
                  );
                  return box.maxWidth >= 808
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: gallery),
                            const SizedBox(width: 32),
                            Expanded(child: details),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            gallery,
                            const SizedBox(height: 16),
                            details,
                          ],
                        );
                },
              ),
              ProductReviews(
                key: ValueKey(shop.owner),
                id: product.id,
                login: () => requireCustomer(context),
              ),
            ],
          ),
        ),
        bottomNavigationBar: ActionBar(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ready)
                Text(
                  '$qty ${product.uom} · ${rupiah(qty! * price!)} sebelum ongkir',
                ),
              PrimaryAction(
                quote
                    ? 'Minta penawaran'
                    : draft
                    ? 'Simpan draf'
                    : state == PurchaseState.unverified
                    ? 'Periksa kembali'
                    : state == PurchaseState.belowMinimum
                    ? 'Gunakan ${product.minimum} ${product.uom ?? ''}'
                    : 'Tambah ke keranjang',
                busy: _adding,
                status: _cartStatus,
                quote
                    ? () => push(
                        context,
                        RfqPage(product: product, initialQty: qty),
                      )
                    : state == PurchaseState.belowMinimum
                    ? () =>
                          setState(() => _quantity.text = '${product.minimum}')
                    : ready || draft
                    ? () async {
                        if (_adding) return;
                        final owner = shop.owner;
                        setState(() => _adding = true);
                        try {
                          final previous = shop.cart
                              .where((row) => row['item_id'] == product.id)
                              .firstOrNull;
                          final total = (previous?['qty'] as int? ?? 0) + qty!;
                          if (ready &&
                              product.purchase(total) != PurchaseState.ready) {
                            _cartStatus.show(ActionResult.failed);
                            notice(
                              context,
                              'Jumlah gabungan melebihi ketersediaan. Periksa keranjang.',
                            );
                            return;
                          }
                          await shop.setQty(product.id, total);
                          if (context.mounted && shop.owner == owner) {
                            _cartStatus.show(ActionResult.success);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                persist: false,
                                content: const Text(
                                  'Jumlah tersimpan di keranjang.',
                                ),
                                action: SnackBarAction(
                                  label: 'Lihat keranjang',
                                  onPressed: () => openCart(context),
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted && shop.owner == owner) {
                            _cartStatus.show(ActionResult.failed);
                            notice(context, messageFor(e));
                          }
                        } finally {
                          if (mounted) setState(() => _adding = false);
                        }
                      }
                    : state == PurchaseState.unverified
                    ? () => setState(() => _load = _refresh())
                    : null,
              ),
            ],
          ),
        ),
      );
    },
  );
}

class QuantityField extends StatelessWidget {
  const QuantityField({
    super.key,
    required this.controller,
    required this.changed,
    this.unit,
  });
  final TextEditingController controller;
  final VoidCallback changed;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    void shift(int delta) {
      final current = Product.quantity(controller.text);
      if (current == null || current + delta < 1) return;
      controller.text = '${current + delta}';
      changed();
    }

    return Row(
      children: [
        IconButton(
          tooltip: 'Kurangi jumlah',
          onPressed: () => shift(-1),
          icon: const Icon(Icons.remove),
        ),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => changed(),
            decoration: InputDecoration(labelText: 'Jumlah', suffixText: unit),
          ),
        ),
        IconButton(
          tooltip: 'Tambah jumlah',
          onPressed: () => shift(1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
