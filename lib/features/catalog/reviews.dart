import 'package:material_ui/material_ui.dart';

import '../../core/erp.dart';
import '../../core/shop.dart';
import '../../core/ui.dart';

class ProductReviews extends StatefulWidget {
  const ProductReviews({super.key, required this.id, required this.login});
  final String id;
  final Future<bool> Function() login;
  @override
  State<ProductReviews> createState() => _ProductReviewsState();
}

class _ProductReviewsState extends State<ProductReviews> {
  final comment = TextEditingController();
  final rows = <Json>[];
  String get path => '/api/shop/products/${segment(widget.id)}/reviews';
  bool loading = false, saving = false, editing = false;
  int stars = 0, count = 0;
  String? average, error;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  Future<void> load({bool more = false}) async {
    if (loading) return;
    final shop = ShopScope.read(context), owner = shop.owner;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final response = await shop.erp.get(
        path,
        private: shop.signedIn,
        query: {'offset': more ? rows.length : 0},
      );
      if (!mounted || shop.owner != owner) return;
      final summary = object(response['summary']);
      count = number(summary['review_count'])?.toInt() ?? 0;
      average = number(summary['rating'])?.toStringAsFixed(1);
      if (!more) {
        rows.clear();
        final mine = object(response['mine']);
        stars = number(mine['rating'])?.toInt() ?? 0;
        editing = stars > 0;
        comment.text = displayText(mine['comment']) ?? '';
      }
      rows.addAll(objects(response['data']));
    } catch (e) {
      error = messageFor(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> submit() async {
    if (saving || loading || stars < 1 || comment.text.trim().isEmpty) return;
    final shop = ShopScope.read(context), owner = shop.owner;
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    try {
      await shop.erp.post(
        path,
        private: true,
        data: {'rating': stars, 'comment': comment.text.trim()},
      );
      if (!mounted || owner != shop.owner) return;
      notice(context, 'Ulasan tersimpan.');
      await load();
    } catch (e) {
      if (mounted) notice(context, messageFor(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 42),
        Text('Ulasan produk', style: Theme.of(context).textTheme.titleLarge),
        if (loading)
          const LinearProgressIndicator()
        else if (error != null)
          TextButton(onPressed: load, child: const Text('Muat ulang ulasan'))
        else
          Text(
            average == null
                ? 'Belum ada ulasan'
                : '★ $average / 5  ·  $count ulasan',
          ),
        if (!shop.signedIn)
          OutlinedButton(
            onPressed: widget.login,
            child: const Text('Masuk untuk memberi ulasan'),
          )
        else if (error == null) ...[
          Wrap(
            children: [
              for (int i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i bintang',
                  onPressed: saving || loading
                      ? null
                      : () => setState(() => stars = i),
                  icon: Icon(
                    i <= stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: i <= stars ? const Color(0xffcb7900) : authOutline,
                  ),
                ),
            ],
          ),
          TextField(
            controller: comment,
            enabled: !saving && !loading,
            maxLength: 500,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Bagaimana pengalaman Anda dengan produk ini?',
            ),
          ),
          ValueListenableBuilder(
            valueListenable: comment,
            builder: (_, value, _) => FilledButton(
              onPressed:
                  saving || loading || stars < 1 || value.text.trim().isEmpty
                  ? null
                  : submit,
              child: Text(
                saving
                    ? 'Menyimpan…'
                    : editing
                    ? 'Perbarui ulasan'
                    : 'Kirim ulasan',
              ),
            ),
          ),
        ],
        for (final row in rows) ...[
          const Divider(height: 24),
          Text(
            '★ ${row['rating']}   ·   ${(displayText(row['updated_at']) ?? '').split(' ').first}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          Text(displayText(row['comment']) ?? ''),
        ],
        if (!loading && rows.length < count)
          TextButton(
            onPressed: () => load(more: true),
            child: const Text('Lihat ulasan berikutnya'),
          ),
      ],
    );
  }
}
