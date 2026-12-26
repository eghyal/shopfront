import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/shop.dart';
import '../../core/ui.dart';
import 'social.dart';

Future<bool> requireCustomer(BuildContext context) async {
  final shop = ShopScope.read(context);
  if (shop.signedIn) return true;
  final intendedOwner = shop.expiredOwner;
  final result = await push<bool>(context, const AuthPage());
  return result == true &&
      shop.signedIn &&
      (intendedOwner == null || intendedOwner == shop.owner);
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool _busy = false;
  String? _error;

  Future<void> _google() async {
    if (_busy) return;
    final shop = ShopScope.read(context);
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    bool isCurrent() => mounted && route?.isCurrent == true;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final signedIn = shop.erp.hasSession
          ? await shop.verify()
          : await signInWithGoogle(shop, isCurrent);
      if (!isCurrent()) return;
      if (signedIn == true) {
        navigator.pop(true);
      } else if (signedIn == false) {
        setState(() => _error = 'Sesi belum dapat dikonfirmasi. Coba lagi.');
      }
    } on PlatformException {
      if (isCurrent()) {
        setState(() => _error = 'Google tidak dapat dibuka. Coba lagi.');
      }
    } catch (error) {
      if (isCurrent()) setState(() => _error = messageFor(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      AuthScaffold(busy: _busy, error: _error, continueWithGoogle: _google);
}

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.busy,
    required this.continueWithGoogle,
    this.error,
  });

  final bool busy;
  final String? error;
  final VoidCallback continueWithGoogle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        automaticallyImplyLeading: false,
        leadingWidth: 72,
        leading: Navigator.canPop(context)
            ? Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: BackButton(
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xf5ffffff),
                    foregroundColor: authInk,
                  ),
                ),
              )
            : null,
      ),
      body: LayoutBuilder(
        builder: (context, viewport) => CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(
                    child: SizedBox(height: 120, child: AuthHero()),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: viewport.maxHeight * 0.23,
                    ),
                    child: IntrinsicHeight(
                      child: _AuthPanel(
                        busy: busy,
                        error: error,
                        continueWithGoogle: continueWithGoogle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthPanel extends StatelessWidget {
  const _AuthPanel({
    required this.busy,
    required this.error,
    required this.continueWithGoogle,
  });

  final bool busy;
  final String? error;
  final VoidCallback continueWithGoogle;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.symmetric(horizontal: 24),
      child: Panel(
        width: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Masuk atau daftar',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
            ShopPress(
              enabled: !busy,
              child: _GoogleButton(
                onPressed: busy
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        continueWithGoogle();
                      },
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (busy)
                    ShopMotion.reduced(context)
                        ? const Text('Sedang masuk…')
                        : const LinearProgressIndicator(),
                  if (error case final message?) Problem(message),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    const iconSize = 20.0;
    const gap = 12.0;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.all(12),
        backgroundColor: Colors.white,
        disabledBackgroundColor: Colors.white,
        foregroundColor: const Color(0xff1f1f1f),
        side: const BorderSide(color: Color(0xff747775)),
        textStyle: const TextStyle(
          fontFamily: 'Google Sans',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/brand/google_g.png',
            width: iconSize,
            height: iconSize,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
          const SizedBox(width: gap),
          const Flexible(
            child: Text('Lanjutkan dengan Google', textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

class AuthHero extends StatefulWidget {
  const AuthHero({super.key});
  @override
  State<AuthHero> createState() => _AuthHeroState();
}

class _AuthHeroState extends State<AuthHero> {
  Offset tilt = Offset.zero;
  @override
  Widget build(BuildContext context) {
    final reduced = ShopMotion.reduced(context);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(.25, .18),
            radius: 1.1,
            colors: [Color(0xffea5745), brandRed, Color(0xff821214)],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final compact = box.maxHeight < 330;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: reduced
                  ? null
                  : (d) => setState(
                      () => tilt = Offset(
                        (d.localPosition.dx / box.maxWidth * 2 - 1).clamp(
                          -1,
                          1,
                        ),
                        (d.localPosition.dy / box.maxHeight * 2 - 1).clamp(
                          -1,
                          1,
                        ),
                      ),
                    ),
              onPanEnd: (_) => setState(() => tilt = Offset.zero),
              onPanCancel: () => setState(() => tilt = Offset.zero),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: compact ? 16 : 76,
                    left: compact ? 72 : 26,
                    right: compact ? box.maxWidth * .48 : 24,
                    height: box.maxHeight * (compact ? .72 : .27),
                    child: const FittedBox(
                      fit: BoxFit.contain,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Spesialis\nJangka Panjang.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          height: 1.06,
                          letterSpacing: -2.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: compact ? 0 : box.maxHeight * .37,
                    left: compact ? box.maxWidth * .51 : 0,
                    right: 0,
                    bottom: 0,
                    child: TweenAnimationBuilder<Offset>(
                      tween: Tween(
                        begin: reduced ? Offset.zero : const Offset(-.7, .45),
                        end: reduced ? Offset.zero : tilt,
                      ),
                      duration: ShopMotion.duration(
                        context,
                        tilt == Offset.zero
                            ? const Duration(milliseconds: 560)
                            : const Duration(milliseconds: 110),
                      ),
                      curve: Curves.easeOutCubic,
                      builder: (_, t, _) => Stack(
                        children: [
                          Positioned.fill(
                            left: box.maxWidth * .10,
                            bottom: box.maxHeight * .12,
                            child: Transform.translate(
                              offset: t * -17,
                              child: Image.asset(
                                'assets/brand/paving-hex.webp',
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            right: box.maxWidth * .05,
                            top: box.maxHeight * .15,
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, .001)
                                ..rotateY(.27 * t.dx)
                                ..rotateX(-.22 * t.dy)
                                ..rotateZ(-.12),
                              child: Transform.translate(
                                offset: t * 24,
                                child: Image.asset(
                                  'assets/brand/paving-single-640.webp',
                                  excludeFromSemantics: true,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
