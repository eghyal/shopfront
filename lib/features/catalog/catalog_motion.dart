import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/shop.dart';
import '../../core/ui.dart';

class FavoriteButton extends StatefulWidget {
  const FavoriteButton(this.id, {super.key});
  final String id;
  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton>
    with SingleTickerProviderStateMixin {
  late final burst = AnimationController(
    vsync: this,
    duration: MotionTokens.moderate,
  );
  @override
  void dispose() {
    burst.dispose();
    super.dispose();
  }

  Future<void> toggle(Shop shop) async {
    final owner = shop.owner;
    final id = widget.id;
    if (shop.savingFavorite(id)) return;
    try {
      await shop.toggleFavorite(id);
      if (!mounted || owner != shop.owner || widget.id != id) return;
      HapticFeedback.selectionClick();
      if (shop.isFavorite(id) && !ShopMotion.reduced(context)) {
        burst.forward(from: 0);
      } else {
        burst.reset();
      }
    } catch (error) {
      if (mounted) notice(context, messageFor(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = ShopScope.of(context);
    final active = shop.isFavorite(widget.id);
    final enabled = !shop.savingFavorite(widget.id);
    final reduced = ShopMotion.reduced(context);
    return Semantics(
      toggled: active,
      child: ShopPress(
        enabled: enabled,
        child: IconButton(
          tooltip: active ? 'Hapus dari favorit' : 'Simpan sebagai favorit',
          onPressed: enabled ? () => toggle(shop) : null,
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            minimumSize: const Size.square(48),
          ),
          icon: AnimatedBuilder(
            animation: burst,
            child: Icon(
              active ? Icons.favorite : Icons.favorite_border,
              color: active ? brandRed : authInk,
            ),
            builder: (_, child) {
              if (reduced || !active) return child!;
              final t = burst.value;
              return CustomPaint(
                painter: _SparkPainter(t),
                child: Transform.scale(
                  scale: t == 0
                      ? 1
                      : .72 + .28 * MotionTokens.celebrate.transform(t),
                  child: child,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  const _SparkPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final center = size.center(Offset.zero);
    final paint = Paint()..color = brandRed.withValues(alpha: 1 - t);
    for (var i = 0; i < 8; i++) {
      canvas.drawCircle(
        center +
            Offset.fromDirection(
              i * math.pi / 4,
              11 + 10 * Curves.easeOut.transform(t),
            ),
        2 * (1 - t),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.t != t;
}

class CatalogSkeleton extends StatefulWidget {
  const CatalogSkeleton({
    super.key,
    required this.columns,
    required this.spacing,
    required this.compact,
  });
  final int columns;
  final double spacing;
  final bool compact;
  @override
  State<CatalogSkeleton> createState() => _CatalogSkeletonState();
}

class _CatalogSkeletonState extends State<CatalogSkeleton>
    with SingleTickerProviderStateMixin {
  late final sheen = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ShopMotion.reduced(context) || !TickerMode.valuesOf(context).enabled) {
      sheen.stop();
    } else if (!sheen.isAnimating) {
      sheen.repeat();
    }
  }

  @override
  void dispose() {
    sheen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const block = DecoratedBox(
      decoration: BoxDecoration(
        color: authLines,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    );
    const lines = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 14, width: double.infinity, child: block),
        SizedBox(height: 10),
        FractionallySizedBox(
          widthFactor: .65,
          child: SizedBox(height: 12, child: block),
        ),
        SizedBox(height: 16),
        FractionallySizedBox(
          widthFactor: .8,
          child: SizedBox(height: 14, child: block),
        ),
      ],
    );
    final card = Padding(
      padding: const EdgeInsets.all(10),
      child: widget.compact
          ? const Row(
              children: [
                SizedBox.square(dimension: 94, child: block),
                SizedBox(width: 12),
                Expanded(child: lines),
              ],
            )
          : const Column(
              children: [
                AspectRatio(aspectRatio: 1.12, child: block),
                SizedBox(height: 12),
                lines,
              ],
            ),
    );
    final rows = Column(
      spacing: widget.spacing + 8,
      children: [
        for (var row = 0; row < (widget.compact ? 4 : 2); row++)
          Row(
            spacing: widget.spacing,
            children: [
              for (var i = 0; i < widget.columns; i++) Expanded(child: card),
            ],
          ),
      ],
    );
    return Semantics(
      label: 'Memuat produk',
      liveRegion: true,
      child: RepaintBoundary(
        child: ShopMotion.reduced(context)
            ? rows
            : AnimatedBuilder(
                animation: sheen,
                child: rows,
                builder: (_, child) {
                  final x =
                      MotionTokens.moveInPlace.transform(sheen.value) * 4 - 2;
                  return ShaderMask(
                    blendMode: BlendMode.srcATop,
                    shaderCallback: (bounds) => LinearGradient(
                      begin: Alignment(x - 1, 0),
                      end: Alignment(x + 1, 0),
                      colors: const [authLines, authStone, authLines],
                    ).createShader(bounds),
                    child: child,
                  );
                },
              ),
      ),
    );
  }
}
