import 'package:material_ui/material_ui.dart';

import '../../core/erp.dart';
import '../../core/shop.dart';
import '../../core/ui.dart';
import '../rfq/rfq_page.dart';

Future<Json> shopCampaign(Erp erp) async {
  try {
    final response = await erp.get('/api/cms/shop');
    final cms = object(response['data'] ?? response);
    if (cms['promo_banner_enabled'] == false) return {'hidden': true};
    if (cms['promo_banner_enabled'] == true) {
      return {
        'image_url': cms['promo_mobile_image_url'],
        'title': cms['promo_title'],
        'badge': cms['promo_badge'],
        'description': cms['promo_subtitle'],
        'cta': cms['promo_cta_text'],
      };
    }
    return objects(cms['campaigns'])
            .where(
              (c) =>
                  c['active'] == true &&
                  erp.mediaUri(displayText(c['image_url'])) != null,
            )
            .firstOrNull ??
        {};
  } on ShopError {
    return {};
  }
}

class CampaignBanner extends StatelessWidget {
  const CampaignBanner(this.data, {super.key});
  final Json data;
  @override
  Widget build(BuildContext context) {
    if (data['hidden'] == true) return const SizedBox.shrink();
    final photo = ShopScope.read(context).erp
        .mediaUri(displayText(data['image_url']));
    final title = displayText(data['title']) ?? 'Rencanakan proyek Anda';
    final description = displayText(data['description']);
    final cta = displayText(data['cta']) ?? 'Minta penawaran';
    Future<void> open() async {
      if (description != null) {
        final proceed = await showModalBottomSheet<bool>(
          context: context,
          showDragHandle: true,
          useSafeArea: true,
          builder: (ctx) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Text(description),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(cta),
                  ),
                ],
              ),
            ),
          ),
        );
        if (proceed != true || !context.mounted) return;
      }
      await push(
        context,
        RfqPage(
          packageId: identifier(data['package_id']),
          packageName: displayText(data['title']),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      child: Semantics(
        button: true,
        label: '$title. $cta',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: open,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 2.6,
              child: LayoutBuilder(
                builder: (context, box) {
                  final fallback = DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xff92171b),
                          brandRed,
                          Color(0xffda453b),
                        ],
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -26,
                          top: -6,
                          bottom: -12,
                          width: box.maxWidth * .54,
                          child: Image.asset(
                            'assets/brand/paving-single-640.webp',
                          ),
                        ),
                        Positioned.fill(
                          left: 18,
                          right: box.maxWidth * .42,
                          top: 14,
                          bottom: 14,
                          child: FittedBox(
                            fit: BoxFit.contain,
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 202,
                              child: MediaQuery.withNoTextScaling(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayText(data['badge']) ??
                                          'PAVING JOSS',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                        letterSpacing: 1.6,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      title,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 25,
                                        height: 1.08,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -.8,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      description == null
                                          ? '$cta   →'
                                          : 'Lihat promo   →',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (photo == null) return fallback;
                  return Image.network(
                    photo.toString(),
                    fit: BoxFit.contain,
                    cacheWidth:
                        (box.maxWidth * MediaQuery.devicePixelRatioOf(context))
                            .ceil()
                            .clamp(1, 1600),
                    errorBuilder: (_, _, _) => fallback,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
