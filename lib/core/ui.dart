import 'package:paving_motion/paving_motion.dart';
import 'package:material_ui/material_ui.dart';

import 'erp.dart';
import 'motion.dart';

import 'package:flutter/services.dart';
export 'package:paving_motion/paving_motion.dart';

export 'motion.dart';

const brandRed = Color(0xffb02524);
const authOutline = Color(0xff807872);
const authInk = Color(0xff1c1917);
const authStone = Color(0xfff5f5f4);
const authLines = Color(0xffe7e5e4);

class ShopColors extends ThemeExtension<ShopColors> {
  const ShopColors(this.subtle, this.line, this.success, this.warning);
  final Color subtle, line, success, warning;
  static ShopColors of(BuildContext context) =>
      Theme.of(context).extension<ShopColors>()!;
  @override
  ShopColors copyWith({
    Color? subtle,
    Color? line,
    Color? success,
    Color? warning,
  }) => ShopColors(
    subtle ?? this.subtle,
    line ?? this.line,
    success ?? this.success,
    warning ?? this.warning,
  );
  @override
  ShopColors lerp(covariant ShopColors? other, double t) => other == null
      ? this
      : ShopColors(
          Color.lerp(subtle, other.subtle, t)!,
          Color.lerp(line, other.line, t)!,
          Color.lerp(success, other.success, t)!,
          Color.lerp(warning, other.warning, t)!,
        );
}

ThemeData shopTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: brandRed).copyWith(
    primary: brandRed,
    onPrimary: Colors.white,
    primaryContainer: const Color(0xfffce8e5),
    secondary: brandRed,
    secondaryContainer: const Color(0xfffce8e5),
    onSecondaryContainer: brandRed,
    surfaceTint: Colors.transparent,
    surface: Colors.white,
    onSurface: authInk,
    onSurfaceVariant: const Color(0xff57534e),
    outline: authOutline,
    error: const Color(0xffb02524),
  );
  const colors = ShopColors(
    authStone,
    authLines,
    Color(0xff047857),
    Color(0xff92400e),
  );
  const canvas = Color(0xfffaf9f6);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: canvas,
    fontFamily: 'Plus Jakarta Sans',
    extensions: [colors],
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        ...const PageTransitionsTheme().builders,
        TargetPlatform.android: const ShopTransitions(),
      },
    ),
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 21,
        letterSpacing: -.65,
        color: authInk,
      ),
      titleMedium: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 16,
        letterSpacing: -.35,
        color: authInk,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: Colors.white,
      elevation: 0,
      indicatorColor: scheme.primaryContainer,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? brandRed
              : scheme.onSurfaceVariant,
          size: 23,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? brandRed
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      backgroundColor: Colors.white,
      side: const BorderSide(color: authLines),
      labelStyle: const TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: authInk,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontFamily: 'Plus Jakarta Sans',
        ),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: canvas,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontFamily: 'Plus Jakarta Sans',
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    dividerColor: colors.line,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outline),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.width = 560});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

class PrimaryAction extends StatelessWidget {
  const PrimaryAction(
    this.label,
    this.onPressed, {
    super.key,
    this.busy = false,
    this.status,
    this.error = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final ActionStatus? status;
  final bool error;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: ShopPress(
      enabled: !busy && onPressed != null,
      child: FilledButton(
        onPressed: busy || onPressed == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                status?.clear();
                onPressed!();
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: ListenableBuilder(
            listenable: status ?? kAlwaysCompleteAnimation,
            builder: (_, child) {
              final result = error ? ActionResult.failed : status?.result;
              return ActionFeedback(
                busy: busy,
                result: result,
                loadingLabel: 'Sedang memproses',
                resultLabel: result == ActionResult.success
                    ? 'Tersimpan'
                    : result == ActionResult.queued
                    ? 'Menunggu sinkronisasi'
                    : label,
                child: child!,
              );
            },
            child: AnimatedSwitcher(
              duration: ShopMotion.duration(context, ShopMotion.fast),
              switchInCurve: MotionTokens.enterScreen,
              switchOutCurve: MotionTokens.exitScreen,
              child: Text(
                label,
                key: ValueKey(label),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border(top: BorderSide(color: ShopColors.of(context).line)),
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: MediaQuery.sizeOf(context).height * 0.35,
          ),
          child: SingleChildScrollView(primary: false, child: child),
        ),
      ),
    ),
  );
}

class ShopField extends StatelessWidget {
  const ShopField(
    this.label,
    this.controller, {
    super.key,
    this.keyboard,
    this.changed,
    this.validator,
    this.lines = 1,
  });
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboard;
  final ValueChanged<String>? changed;
  final FormFieldValidator<String>? validator;
  final int lines;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      onChanged: changed,
      validator: validator,
      maxLines: lines,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
    ),
  );
}

String? requiredText(String? value) =>
    value == null || value.trim().isEmpty ? 'Wajib diisi' : null;

class Problem extends StatelessWidget {
  const Problem(this.message, {super.key, this.retry});
  final String message;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (retry != null)
            TextButton(onPressed: retry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}

Widget progress() =>
    const Center(child: CircularProgressIndicator(semanticsLabel: 'Memuat'));

void notice(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String messageFor(Object? error) =>
    error is ShopError ? error.message : 'Terjadi gangguan. Coba lagi.';

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

class ProductPhoto extends StatelessWidget {
  const ProductPhoto(
    this.uri, {
    super.key,
    this.productName,
    this.fit = BoxFit.contain,
  });
  final String? productName;
  final Uri? uri;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: ColoredBox(
      color: ShopColors.of(context).subtle,
      child: uri == null
          ? _PhotoPlaceholder(productName)
          : LayoutBuilder(
              builder: (context, constraints) => Image.network(
                uri.toString(),
                fit: fit,
                width: double.infinity,
                height: double.infinity,
                cacheWidth: constraints.hasBoundedWidth
                    ? (constraints.maxWidth *
                              MediaQuery.devicePixelRatioOf(context))
                          .ceil()
                          .clamp(1, 1600)
                    : null,
                errorBuilder: (_, _, _) => _PhotoPlaceholder(productName),
                excludeFromSemantics: true,
              ),
            ),
    ),
  );
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder(this.productName);
  final String? productName;
  @override
  Widget build(BuildContext context) {
    final name = productName?.toLowerCase() ?? '';
    final asset =
        name.contains('paving') &&
            (name.contains('hexa') || name.contains('segi enam'))
        ? 'paving-hex'
        : name.contains('paving') && name.contains('bata')
        ? 'paving-single-640'
        : null;
    return Center(
      child: Semantics(
        label: 'Foto belum tersedia',
        child: asset == null
            ? const Icon(Icons.layers_outlined, size: 32)
            : Padding(
                padding: const EdgeInsets.all(8),
                child: Image.asset(
                  'assets/brand/$asset.webp',
                  excludeFromSemantics: true,
                ),
              ),
      ),
    );
  }
}
