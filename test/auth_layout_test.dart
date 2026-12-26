import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shop/core/ui.dart';
import 'package:shop/features/auth/auth_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(
            Future.value(ByteData.view(icons.readAsBytesSync().buffer)),
          ))
          .load();
    }
    final font = FontLoader('Plus Jakarta Sans');
    for (final weight in [400, 600, 700, 800]) {
      font.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'Google Sans',
    )..addFont(rootBundle.load('assets/fonts/GoogleSans.ttf'))).load();
  });

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(360, 780), 1.5),
    (const Size(412, 960), 1.0),
    (const Size(768, 1024), 1.0),
    (const Size(720, 320), 2.0),
  ]) {
    testWidgets('auth controls at ${size.width}×${size.height} scale $scale', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final pixelRatio = tester.view.devicePixelRatio;
      tester.view.padding = FakeViewPadding(
        top: 24 * pixelRatio,
        bottom: 28 * pixelRatio,
      );
      addTearDown(tester.view.resetPadding);
      var attempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: shopTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const Scaffold(body: Text('Beranda')),
        ),
      );
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      await tester.runAsync(
        () => Future.wait([
          for (final asset in [
            'assets/brand/paving-single-640.webp',
            'assets/brand/paving-hex.webp',
            'assets/brand/google_g.png',
          ])
            precacheImage(AssetImage(asset), navigator.context),
        ]),
      );
      final closed = navigator.push<void>(
        MaterialPageRoute(
          builder: (_) =>
              AuthScaffold(busy: false, continueWithGoogle: () => attempts++),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (size.width == 412) {
        await expectLater(
          find.byType(AuthScaffold),
          matchesGoldenFile('goldens/login.png'),
        );
      }
      final photo = find.byType(AuthHero);
      final button = find.byType(OutlinedButton);
      final label = find.text('Lanjutkan dengan Google');
      final icon = find.image(const AssetImage('assets/brand/google_g.png'));
      final back = find.byType(BackButton);
      expect(find.text('Masuk atau daftar'), findsOneWidget);
      expect(photo, findsOneWidget);
      expect(button, findsOneWidget);
      expect(label, findsOneWidget);
      expect(icon, findsOneWidget);
      expect(back, findsOneWidget);
      expect(find.textContaining('OTP'), findsNothing);
      expect(find.byType(TextButton), findsNothing);
      final photoBounds = tester.getRect(photo);
      expect(photoBounds.top, 0);
      expect(photoBounds.left, 0);
      expect(photoBounds.right, size.width);
      if (scale == 1.0) {
        expect(photoBounds.height, closeTo(size.height * 0.77, 1));
      } else {
        expect(photoBounds.height, lessThanOrEqualTo(size.height * 0.77 + 1));
      }
      final backBounds = tester.getRect(back);
      expect(photoBounds.contains(backBounds.center), isTrue);
      expect(photoBounds.bottom, greaterThan(backBounds.bottom));
      expect(backBounds.top, greaterThanOrEqualTo(24));
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      final panelBottom = size.height + scroll.position.maxScrollExtent - 28;
      final buttonCenter = tester.getCenter(button);
      expect(
        buttonCenter.dy,
        closeTo((photoBounds.bottom + panelBottom) / 2, 1),
      );
      final iconBounds = tester.getRect(icon);
      final labelBounds = tester.getRect(label);
      expect(
        (iconBounds.left + labelBounds.right) / 2,
        closeTo(buttonCenter.dx, 1),
      );
      expect(iconBounds.center.dy, closeTo(labelBounds.center.dy, 1));
      expect(tester.widget<Text>(label).textAlign, TextAlign.center);
      expect(
        DefaultTextStyle.of(tester.element(label)).style.fontWeight,
        FontWeight.w700,
      );
      expect(iconBounds.right, lessThan(labelBounds.left));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      expect(attempts, 1);
      await tester.tap(back);
      await tester.pumpAndSettle();
      await closed;
      expect(find.text('Beranda'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
