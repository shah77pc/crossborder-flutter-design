import 'package:crossborder_design/crossborder_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (name, c) in [('light', CbColors.light), ('dark', CbColors.dark)]) {
    group('$name palette contrast', () {
      void expectRatio(String pair, Color fg, Color bg, double min) {
        final ratio = cbContrastRatio(fg, Color.alphaBlend(bg, c.backgroundPrimary));
        expect(ratio, greaterThanOrEqualTo(min), reason: '$pair is ${ratio.toStringAsFixed(2)}:1, needs $min:1');
      }

      test('text roles keep 4.5:1 on primary and secondary grounds', () {
        final text = {
          'content-primary': c.contentPrimary,
          'content-secondary': c.contentSecondary,
          'content-tertiary': c.contentTertiary,
          'content-placeholder': c.contentPlaceholder,
          'content-brand': c.contentBrand,
          'positive': c.positive,
          'warning': c.warning,
          'negative': c.negative,
          'info': c.info,
        };
        for (final MapEntry(:key, :value) in text.entries) {
          expectRatio('$key on background-primary', value, c.backgroundPrimary, 4.5);
          expectRatio('$key on background-secondary', value, c.backgroundSecondary, 4.5);
          expectRatio('$key on field-fill', value, c.fieldFill, 4.5);
        }
        expectRatio('content-primary on background-tertiary', c.contentPrimary, c.backgroundTertiary, 4.5);
        expectRatio('content-secondary on background-tertiary', c.contentSecondary, c.backgroundTertiary, 4.5);
        expectRatio('content-inverse on background-inverse', c.contentInverse, c.backgroundInverse, 4.5);
        expectRatio('map-label on map-ground', c.mapLabel, c.mapGround, 4.5);
      });

      test('labels on fills keep 4.5:1', () {
        expectRatio('content-on-accent on accent', c.contentOnAccent, c.accent, 4.5);
        expectRatio('content-on-accent on accent-hover', c.contentOnAccent, c.accentHover, 4.5);
        expectRatio('content-on-signature on signature', c.contentOnSignature, c.signature, 4.5);
        expectRatio('content-on-signature on signature-hover', c.contentOnSignature, c.signatureHover, 4.5);
        expectRatio('white on brand', CbPalette.white, c.brand, 4.5);
        expectRatio('content-on-whatsapp on whatsapp', c.contentOnWhatsapp, c.whatsapp, 4.5);
        expectRatio('content-on-bitcoin on bitcoin', c.contentOnBitcoin, c.bitcoin, 4.5);
        for (final solid in [c.positive, c.warning, c.negative, c.info]) {
          expectRatio('background-primary on a tone solid', c.backgroundPrimary, solid, 4.5);
        }
      });

      test('tone and selection text keeps 4.5:1 on subtle fills', () {
        expectRatio('positive on positive-subtle', c.positive, c.positiveSubtle, 4.5);
        expectRatio('warning on warning-subtle', c.warning, c.warningSubtle, 4.5);
        expectRatio('negative on negative-subtle', c.negative, c.negativeSubtle, 4.5);
        expectRatio('info on info-subtle', c.info, c.infoSubtle, 4.5);
        expectRatio('content-brand on brand-subtle', c.contentBrand, c.brandSubtle, 4.5);
        expectRatio('content-primary on accent-subtle', c.contentPrimary, c.accentSubtle, 4.5);
        expectRatio('content-primary on signature-subtle', c.contentPrimary, c.signatureSubtle, 4.5);
      });

      test('meaningful graphics keep 3:1', () {
        for (final ground in [c.backgroundPrimary, c.backgroundSecondary]) {
          expectRatio('focus-ring', c.focusRing, ground, 3);
          expectRatio('border-input', c.borderInput, ground, 3);
          expectRatio('border-selected', c.borderSelected, ground, 3);
          expectRatio('brass', c.brass, ground, 3);
          expectRatio('signature', c.signature, ground, 3);
        }
        expectRatio('map-border-line on map-ground', c.mapBorderLine, c.mapGround, 3);
      });

      test('content on photo pills reads over any photo', () {
        for (final photo in [CbPalette.white, CbPalette.black, const Color(0xFF808080)]) {
          final pill = Color.alphaBlend(c.backgroundOnPhoto, photo);
          expect(cbContrastRatio(c.contentOnPhoto, pill), greaterThanOrEqualTo(4.5));
        }
      });
    });
  }

  test('lerp hits both ends and equality covers every role', () {
    expect(CbColors.lerp(CbColors.light, CbColors.dark, 0), CbColors.light);
    expect(CbColors.lerp(CbColors.light, CbColors.dark, 1), CbColors.dark);
    expect(CbColors.light.copyWith(mapLabel: CbPalette.black) == CbColors.light, isFalse);
    expect(CbColors.light.values.length, CbColors.dark.values.length);
  });

  test('color math', () {
    expect(cbContrastRatio(CbPalette.black, CbPalette.white), closeTo(21, 0.01));
    final fixed = cbEnsureContrast(CbPalette.brassOnLight, CbPalette.white, 4.5);
    expect(cbContrastRatio(fixed, CbPalette.white), greaterThanOrEqualTo(4.5));
    expect(cbOnColor(CbPalette.brassOnDark), CbPalette.black);
    expect(cbOnColor(CbPalette.slate), CbPalette.white);
    expect(cbLerpOklch(CbPalette.slate, CbPalette.brassOnDark, 0), CbPalette.slate);
  });

  test('window classes follow the breakpoints', () {
    expect(CbWindowClass.of(390), CbWindowClass.compact);
    expect(CbWindowClass.of(600), CbWindowClass.medium);
    expect(CbWindowClass.of(1024), CbWindowClass.expanded);
    expect(CbWindowClass.of(1440), CbWindowClass.wide);
    expect(CbWindowClass.expanded.isDesktop, isTrue);
    expect(CbWindowClass.medium.isDesktop, isFalse);
  });

  testWidgets('context.cb follows the theme and dark islands', (tester) async {
    late CbColors outer, inner;
    late bool innerDark;
    await tester.pumpWidget(MaterialApp(
      theme: cbThemeData(Brightness.light),
      home: Builder(builder: (context) {
        outer = context.cb;
        return CbThemeIsland(child: Builder(builder: (context) {
          inner = context.cb;
          innerDark = context.cbIsDark;
          return const SizedBox();
        }));
      }),
    ));
    expect(outer, CbColors.light);
    expect(inner, CbColors.dark);
    expect(innerDark, isTrue);
  });

  testWidgets('an island keeps the app\'s other theme extensions', (tester) async {
    late _AppExt? seen;
    await tester.pumpWidget(MaterialApp(
      theme: cbThemeData(Brightness.light).copyWith(extensions: [
        ...cbThemeData(Brightness.light).extensions.values,
        const _AppExt(),
      ]),
      home: CbThemeIsland(child: Builder(builder: (context) {
        seen = Theme.of(context).extension<_AppExt>();
        return const SizedBox();
      })),
    ));
    expect(seen, isNotNull);
  });

  testWidgets('an inverse island flips the ambient palette', (tester) async {
    final seen = <CbColors>[];
    Widget probe() => Builder(builder: (context) {
          seen.add(context.cb);
          return const SizedBox();
        });
    await tester.pumpWidget(MaterialApp(
      theme: cbThemeData(Brightness.light),
      home: Column(children: [
        CbThemeIsland.inverse(child: probe()),
        CbThemeIsland(child: CbThemeIsland.inverse(child: probe())),
      ]),
    ));
    expect(seen, [CbColors.dark, CbColors.light]);
  });

  testWidgets('cbDuration is zero under reduced motion', (tester) async {
    late Duration normal, reduced;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        normal = context.cbDuration(CbDuration.moderate);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: Builder(builder: (context) {
            reduced = context.cbDuration(CbDuration.moderate);
            return const SizedBox();
          }),
        );
      }),
    ));
    expect(normal, CbDuration.moderate);
    expect(reduced, Duration.zero);
  });
}

class _AppExt extends ThemeExtension<_AppExt> {
  const _AppExt();

  @override
  _AppExt copyWith() => this;

  @override
  _AppExt lerp(covariant _AppExt? other, double t) => this;
}
