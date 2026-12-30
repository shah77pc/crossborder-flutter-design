import 'dart:io';
import 'dart:ui' as ui;
import 'package:crossborder_design/crossborder_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _capture = GlobalKey();

Future<void> _loadGalleryFonts() async {
  const fonts = <String, String>{
    'packages/crossborder_design/Inter': 'fonts/Inter-Variable.ttf',
    'packages/crossborder_design/InterTight': 'fonts/InterTight-Variable.ttf',
    'packages/crossborder_design/IBMPlexMono': 'fonts/IBMPlexMono-Medium.ttf',
  };
  for (final entry in fonts.entries) {
    final loader = FontLoader(entry.key)
      ..addFont(
        Future.value(ByteData.sublistView(File(entry.value).readAsBytesSync())),
      );
    await loader.load();
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icon = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icon.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(icon.readAsBytesSync())));
      await loader.load();
    }
  }
}

class _GalleryPanel extends StatefulWidget {
  const _GalleryPanel({required this.lang, required this.brightness});
  final CbLang lang;
  final Brightness brightness;
  @override
  State<_GalleryPanel> createState() => _GalleryPanelState();
}

class _GalleryPanelState extends State<_GalleryPanel> {
  CbCrossingMode mode = CbCrossingMode.vehicle;
  CbCrossingLane lane = CbCrossingLane.ready;
  String copy(String en, String es) => widget.lang == CbLang.es ? es : en;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: cbThemeData(widget.brightness),
      child: CbLangScope(
        lang: widget.lang,
        child: Builder(
          builder: (context) {
            final c = context.cb;
            final slots = List.generate(24, (i) {
              final wait = <int>[
                12,
                11,
                10,
                8,
                7,
                6,
                10,
                18,
                26,
                32,
                29,
                21,
                25,
                36,
                41,
                35,
                28,
                34,
                38,
                24,
                19,
                15,
                12,
                11,
              ][i];
              return CbForecastSlot(wait: wait, low: wait - 3, high: wait + 8);
            });
            return Container(
              color: c.backgroundPrimary,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    copy(
                      'CROSSBORDER DESIGN  /  EN + LIGHT',
                      'CROSSBORDER DESIGN  /  ES + OSCURO',
                    ),
                    style: CbType.labelSmall.copyWith(
                      color: c.contentSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    copy('Plan a crossing', 'Planea tu cruce'),
                    style: CbType.headingLarge.copyWith(
                      color: c.contentPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    copy(
                      'Component gallery · sample data only',
                      'Galería de componentes · datos de ejemplo',
                    ),
                    style: CbType.paragraphMedium.copyWith(
                      color: c.contentSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  CbBanner(
                    title: copy(
                      'Illustrative information',
                      'Información ilustrativa',
                    ),
                    message: copy(
                      'All waits and projections are fictional, not live border conditions.',
                      'Los tiempos y estimaciones son ficticios, no son datos en vivo.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  CbBorderWaitCard(
                    crossing: copy('Sample crossing A', 'Cruce de ejemplo A'),
                    updatedLabel: copy(
                      'Sample snapshot · not live',
                      'Ejemplo · sin datos en vivo',
                    ),
                    groups: [
                      CbLaneGroup(
                        title: copy('By car', 'En auto'),
                        icon: Icons.directions_car_rounded,
                        lanes: const [
                          CbLaneWait(
                            name: 'General',
                            minutes: 32,
                            lanesOpen: 3,
                          ),
                          CbLaneWait(
                            name: 'Ready Lane',
                            minutes: 18,
                            lanesOpen: 2,
                          ),
                          CbLaneWait(
                            name: 'SENTRI',
                            state: CbLaneState.pending,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  CbBestTimeCard(
                    title: copy('Best time to cross', 'Mejor hora para cruzar'),
                    headline: copy(
                      'An illustrative early window',
                      'Una ventana temprana de ejemplo',
                    ),
                    detail: copy(
                      'Sample ranges are for UI testing only.',
                      'Los rangos son solo para pruebas de interfaz.',
                    ),
                    confidence: CbForecastConfidence.medium,
                    basis: copy('Synthetic sample', 'Ejemplo sintético'),
                    picker: CbCrossingTypePicker(
                      mode: mode,
                      lane: lane,
                      onChanged: (m, l) => setState(() {
                        mode = m;
                        lane = l;
                      }),
                    ),
                    chart: CbCrossingForecastChart(
                      title: copy(
                        'Example wait ranges',
                        'Rangos de espera de ejemplo',
                      ),
                      slots: slots,
                      summary: copy(
                        'Fictional estimates for the gallery only.',
                        'Estimaciones ficticias para esta galería.',
                      ),
                      bestSlot: 5,
                      nowSlot: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  CbButton(
                    label: copy('Refresh sample', 'Actualizar ejemplo'),
                    leadingIcon: Icons.refresh_rounded,
                    onPressed: () {},
                    kind: CbButtonKind.signature,
                    fullWidth: true,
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

Widget _gallery({required bool compact}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: cbThemeData(Brightness.light),
  home: Scaffold(
    body: RepaintBoundary(
      key: _capture,
      child: compact
          ? ColoredBox(
              color: CbColors.light.backgroundPrimary,
              child: const SingleChildScrollView(
                child: _GalleryPanel(
                  lang: CbLang.en,
                  brightness: Brightness.light,
                ),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ColoredBox(
                    color: CbColors.light.backgroundPrimary,
                    child: const SingleChildScrollView(
                      child: _GalleryPanel(
                        lang: CbLang.en,
                        brightness: Brightness.light,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ColoredBox(
                    color: CbColors.dark.backgroundPrimary,
                    child: const SingleChildScrollView(
                      child: _GalleryPanel(
                        lang: CbLang.es,
                        brightness: Brightness.dark,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    ),
  ),
);

Future<void> _save(WidgetTester tester, String file) async {
  if (Platform.environment['CB_CAPTURE_GALLERY'] != '1') return;
  final boundary =
      _capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final directory = Directory('build/gallery-preview')
      ..createSync(recursive: true);
    File(
      '${directory.path}/$file',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(_loadGalleryFonts);

  testWidgets('actual bilingual light/dark border component gallery', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1320, 960);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_gallery(compact: false));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Plan a crossing'), findsOneWidget);
    expect(find.text('Planea tu cruce'), findsOneWidget);
    expect(find.text('Update pending'), findsOneWidget);
    expect(find.text('Actualización pendiente'), findsOneWidget);
    expect(find.byType(CbCrossingForecastChart), findsNWidgets(2));
    await _save(tester, 'crossborder-gallery-desktop.png');
  });

  testWidgets('compact panel and crossing-mode interaction', (tester) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(420, 1010);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_gallery(compact: true));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Plan a crossing'), findsOneWidget);
    await tester.ensureVisible(find.text('On foot'));
    await tester.tap(find.text('On foot'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CbCrossingTypePicker>(find.byType(CbCrossingTypePicker))
          .mode,
      CbCrossingMode.pedestrian,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('By car').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CbCrossingTypePicker>(find.byType(CbCrossingTypePicker))
          .mode,
      CbCrossingMode.vehicle,
    );
    await tester.ensureVisible(find.text('CROSSBORDER DESIGN  /  EN + LIGHT'));
    await tester.pumpAndSettle();
    await _save(tester, 'crossborder-gallery-compact.png');
  });
}
