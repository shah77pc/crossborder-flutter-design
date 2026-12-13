import 'dart:ui' show PointerDeviceKind, Tristate;

import 'package:crossborder_design/crossborder_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(theme: cbThemeData(Brightness.light), home: Scaffold(body: Center(child: child)));

Widget _box(BuildContext context, CbInteraction state) =>
    Container(width: 24, height: 24, color: state.active ? context.cb.accentHover : context.cb.accent);

void main() {
  testWidgets('tap, Enter and Space activate; the hit area is at least 44px', (tester) async {
    var count = 0;
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(_host(CbPressable(onPressed: () => count++, focusNode: node, semanticLabel: 'Save', builder: _box)));
    expect(tester.getSize(find.byType(CbPressable)), const Size(44, 44));
    await tester.tap(find.byType(CbPressable));
    expect(count, 1);
    expect(node.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(count, 3);
  });

  testWidgets('disabled ignores input and reports itself disabled', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const CbPressable(semanticLabel: 'Book', builder: _box)));
    await tester.tap(find.byType(CbPressable), warnIfMissed: false);
    final semantics = tester.getSemantics(find.bySemanticsLabel('Book'));
    expect(semantics.flagsCollection.isButton, isTrue);
    expect(semantics.flagsCollection.isEnabled, Tristate.isFalse);
    handle.dispose();
  });

  testWidgets('one semantics node carries label, hint and state flags', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(CbPressable(
      onPressed: () {},
      semanticLabel: 'Sample apartment',
      hint: 'Opens the listing',
      link: true,
      selected: true,
      builder: _box,
    )));
    final node = tester.getSemantics(find.bySemanticsLabel('Sample apartment'));
    expect(node.hint, 'Opens the listing');
    expect(node.flagsCollection.isLink, isTrue);
    expect(node.flagsCollection.isButton, isFalse);
    expect(node.flagsCollection.isSelected, Tristate.isTrue);
    handle.dispose();
  });

  testWidgets('keyboard focus shows the ring; pointer focus does not', (tester) async {
    await tester.pumpWidget(_host(CbPressable(onPressed: () {}, builder: _box)));
    Finder ring() => find.descendant(of: find.byType(CbFocusRing), matching: find.byType(DecoratedBox));
    await tester.tap(find.byType(CbPressable));
    await tester.pump();
    expect(ring(), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(ring(), findsOneWidget);
  });

  testWidgets('hover and press reach the builder', (tester) async {
    final states = <CbInteraction>[];
    await tester.pumpWidget(_host(CbPressable(
      onPressed: () {},
      builder: (context, state) {
        states.add(state);
        return const SizedBox(width: 44, height: 44);
      },
    )));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(CbPressable)));
    await tester.pump();
    expect(states.last.hovered, isTrue);
    await mouse.down(tester.getCenter(find.byType(CbPressable)));
    await tester.pump();
    expect(states.last.pressed, isTrue);
    expect(states.last.active, isTrue);
    await mouse.up();
    await tester.pump();
    expect(states.last.pressed, isFalse);
  });

  testWidgets('centered: false passes tight constraints to the visual', (tester) async {
    await tester.pumpWidget(_host(SizedBox(
      width: 300,
      height: 72,
      child: CbPressable(
        onPressed: () {},
        centered: false,
        builder: (context, state) => const ColoredBox(key: Key('row'), color: Color(0xFF000000)),
      ),
    )));
    expect(tester.getSize(find.byKey(const Key('row'))), const Size(300, 72));
  });

  testWidgets('roving focus keeps one tab stop and arrows move within the group', (tester) async {
    await tester.pumpWidget(_host(const _Segments()));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final state = tester.state<_SegmentsState>(find.byType(_Segments));
    expect(state.focusNodes[1].hasFocus, isTrue, reason: 'Tab lands on the selected option');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(state.focusNodes[2].hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(state.focusNodes[0].hasFocus, isTrue, reason: 'wraps at the end');
  });

  testWidgets('the option count can change without touching disposed nodes; arrows skip disabled options', (tester) async {
    await tester.pumpWidget(_host(const _Segments(count: 3)));
    await tester.pumpWidget(_host(const _Segments(count: 2)));
    await tester.pump();
    await tester.pumpWidget(_host(const _Segments(count: 4, disabled: 2)));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final state = tester.state<_SegmentsState>(find.byType(_Segments));
    expect(state.focusNodes[1].hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(state.focusNodes[3].hasFocus, isTrue, reason: 'option 2 is disabled');
  });

  testWidgets('tones resolve for every value', (tester) async {
    late List<CbToneColors> tones;
    await tester.pumpWidget(_host(Builder(builder: (context) {
      tones = [for (final t in CbTone.values) cbToneColors(context, t)];
      return const SizedBox();
    })));
    expect(tones, hasLength(CbTone.values.length));
    for (final t in CbTone.values) {
      expect(cbToneIcon(t), isA<IconData>());
    }
  });

  testWidgets('caption is upper-cased on screen and read as written', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const CbCaption('Border wait')));
    expect(find.text('BORDER WAIT'), findsOneWidget);
    expect(find.bySemanticsLabel('Border wait'), findsOneWidget);
    handle.dispose();
  });
}

class _Segments extends StatefulWidget {
  const _Segments({this.count = 3, this.disabled});

  final int count;
  final int? disabled;

  @override
  State<_Segments> createState() => _SegmentsState();
}

class _SegmentsState extends State<_Segments> with CbRovingFocus {
  int selected = 1;
  int focused = 1;

  @override
  Widget build(BuildContext context) {
    syncFocusNodes(widget.count);
    syncTabStop(selected);
    return Focus(
      skipTraversal: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
          focused = moveFocus(focused, 1);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < widget.count; i++)
            CbPressable(
              focusNode: focusNodes[i],
              onPressed: i == widget.disabled ? null : () => setState(() => selected = focused = i),
              inMutuallyExclusiveGroup: true,
              checked: i == selected,
              builder: _box,
            ),
        ],
      ),
    );
  }
}
