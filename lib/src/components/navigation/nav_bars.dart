import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../foundation/interaction.dart';
import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';
import '../feedback/badge.dart';

/// "Main navigation"/"Navegación principal": the spoken name of the primary navigation.
const CbCopy _mainNavCopy = CbCopy('Main navigation', 'Navegación principal');

// Nav labels grow with the reader's text size up to this factor, so the bars keep their height
// (as platform tab bars do); past it the page text still grows.
const double _maxNavTextScale = 1.5;

// Header heights: one row from `breakpoint-expanded`, two rows (bar plus nav) on tablets.
const double _barHeight = 72;
const double _barHeightCompact = 60;
// The tablet nav row: a 44px target plus room for its focus ring above and below.
const double _navRowHeight = CbSize.touchTarget + 2 * (CbStroke.focusRing + CbStroke.focusOffset);

// Widest the header search grows, and the narrowest it gets before the header takes two rows.
const double _searchMaxWidth = 440;
const double _searchMinWidth = 240;

// The header's side margin, and the gap between the wordmark (or the last destination) and what
// follows it.
const double _inset = CbSpace.s600;
const double _gap = CbSpace.s800;

// Phone bars: the top bar under the status bar, the tab bar above the home indicator.
const double _phoneTopBarHeight = 56;
const double _bottomNavHeight = 64;

// The brass dot that marks the current item, under its label.
const double _dot = 4;

// Room around a scrolling nav row so the focus ring (2px, offset 2px) is not clipped.
const double _ringRoom = CbStroke.focusRing + CbStroke.focusOffset;

// How far the nav row's box starts before its first label: the ring room plus the item padding.
const double _navInset = _ringRoom + CbSpace.s300;

// Over a photo the bars lay `background-overlay` behind their contents, solid down to this share
// of their height (the tablet nav row included), then fading out, so labels keep their contrast.
const double _scrimHold = 0.85;

BoxDecoration _barGround(BuildContext context, {required bool onDark, required bool lifted}) {
  final c = context.cb;
  return BoxDecoration(
    color: onDark ? null : c.backgroundPrimary,
    gradient: onDark
        ? LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, _scrimHold, 1],
            colors: [c.backgroundOverlay, c.backgroundOverlay, c.backgroundOverlay.withValues(alpha: 0)],
          )
        : null,
    boxShadow: lifted && !onDark ? context.cbShadows.s200 : const [],
  );
}

/// The spoken label of a destination: its own [CbNavItem.semanticLabel], else the label with its
/// count ("Saved, 3").
String _spoken(CbNavItem item) {
  final count = item.badgeCount ?? 0;
  return item.semanticLabel ?? (count > 0 ? '${item.label}, $count' : item.label);
}

/// One destination in [CbSiteHeader] and [CbBottomNav]: "Apartments" / "Departamentos",
/// "The building" / "El edificio", "Saved" / "Guardados" with its count.
@immutable
class CbNavItem {
  /// Creates a destination.
  const CbNavItem({required this.label, required this.icon, this.selectedIcon, this.badgeCount, this.semanticLabel});

  /// One or two words.
  final String label;

  /// A rounded 24px glyph (shown in the bottom nav; the header shows labels only).
  final IconData icon;

  /// Glyph for the current item, e.g. a filled heart.
  final IconData? selectedIcon;

  /// A count shown with the label (saved homes, unread messages); zero or null shows none.
  final int? badgeCount;

  /// Spoken label when it should say more than [label]: "Saved, 3 homes" / "Guardados, 3".
  final String? semanticLabel;
}

/// The brass dot under the current item; space is kept for it on every item so labels never
/// shift.
class _CurrentDot extends StatelessWidget {
  const _CurrentDot({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: context.cbDuration(CbDuration.fast),
        child: Container(width: _dot, height: _dot, decoration: BoxDecoration(color: context.cb.brass, shape: BoxShape.circle)),
      );
}

/// One header destination: label, optional count, brass dot when current.
class _HeaderNavItem extends StatelessWidget {
  const _HeaderNavItem({required this.item, required this.current, required this.onPressed});

  final CbNavItem item;
  final bool current;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final count = item.badgeCount ?? 0;
    return CbPressable(
      onPressed: onPressed,
      link: true,
      selected: current,
      semanticLabel: _spoken(item),
      excludeSemantics: true,
      borderRadius: BorderRadius.circular(CbRadius.r200),
      builder: (context, s) {
        final color = current || s.active ? c.contentPrimary : c.contentSecondary;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: CbSpace.s300),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: _dot + CbSpace.s100),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(
                item.label,
                maxLines: 1,
                style: CbType.labelLarge.copyWith(color: color, fontWeight: current ? FontWeight.w600 : FontWeight.w500),
              ),
              if (count > 0) ...[const SizedBox(width: CbSpace.s100), CbBadge.count(count, tone: CbTone.accent)],
            ]),
            const SizedBox(height: CbSpace.s100),
            _CurrentDot(visible: current),
          ]),
        );
      },
    );
  }
}

/// The sticky site header for tablets and desktops: the CrossBorder wordmark ([brand]), the
/// primary destinations, the search field and the header actions (bloom's `CbLanguageToggle`,
/// the call link).
///
/// From `breakpoint-expanded` it is one 72px row when everything fits with the search at least
/// 240px wide; otherwise, and below `breakpoint-expanded`, a 60px bar with the search and a 52px
/// nav row under it, its first label in line with the wordmark (it scrolls sideways only if even
/// that row is too narrow). The current destination is a SemiBold label with a brass dot under it,
/// no bar.
/// When the page scrolls under it, [lifted] adds `shadow-200` (faded over `duration-fast`).
/// [onDark] lays it over a hero photo: the dark palette for its contents over a
/// `background-overlay` scrim that fades out at its bottom edge. Phones use [CbPhoneTopBar] and
/// [CbBottomNav] instead.
class CbSiteHeader extends StatelessWidget {
  /// Creates the header.
  const CbSiteHeader({
    super.key,
    required this.brand,
    this.items = const [],
    this.currentIndex,
    this.onSelected,
    this.search,
    this.actions = const [],
    this.lifted = false,
    this.onDark = false,
  });

  /// The wordmark, usually a link to the home page.
  final Widget brand;

  /// Primary destinations, two to five.
  final List<CbNavItem> items;

  /// The current destination; null when the page is none of them (a home's page).
  final int? currentIndex;

  /// Called with the pressed destination.
  final ValueChanged<int>? onSelected;

  /// The search field (cedar's `CbSearchField`).
  final Widget? search;

  /// Trailing actions: language toggle, call link.
  final List<Widget> actions;

  /// Casts `shadow-200` once the page scrolls under the header.
  final bool lifted;

  /// Over a hero photo: a fading scrim instead of a ground, dark palette.
  final bool onDark;

  Widget _nav(BuildContext context) => Semantics(
        container: true,
        explicitChildNodes: true,
        label: _mainNavCopy.of(context),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < items.length; i++)
            _HeaderNavItem(item: items[i], current: i == currentIndex, onPressed: onSelected == null ? null : () => onSelected!(i)),
        ]),
      );

  Widget _actions() => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < actions.length; i++) ...[if (i > 0) const SizedBox(width: CbSpace.s200), actions[i]],
      ]);

  @override
  Widget build(BuildContext context) {
    final Widget content = MediaQuery.withClampedTextScaling(maxScaleFactor: _maxNavTextScale, child: Builder(builder: (context) {
      return AnimatedContainer(
        duration: context.cbDuration(CbDuration.fast),
        curve: CbEasing.standard,
        decoration: _barGround(context, onDark: onDark, lifted: lifted),
        child: _HeaderLayout(
          oneRow: context.cbWindow.index >= CbWindowClass.expanded.index,
          brand: brand,
          nav: items.isEmpty ? null : SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(_ringRoom), child: _nav(context)),
          search: search,
          actions: actions.isEmpty ? null : _actions(),
        ),
      );
    }));
    return onDark ? CbThemeIsland(child: content) : content;
  }
}

enum _HeaderSlot { brand, nav, search, actions }

/// Lays [CbSiteHeader] out in one row when [oneRow] allows it and everything fits, else in two:
/// wordmark, search and actions, then the destinations. Measuring the destinations first means
/// long (Spanish) labels near `breakpoint-expanded` move to their own row instead of clipping.
class _HeaderLayout extends SlottedMultiChildRenderObjectWidget<_HeaderSlot, RenderBox> {
  const _HeaderLayout({required this.oneRow, required this.brand, this.nav, this.search, this.actions});

  final bool oneRow;
  final Widget brand;
  final Widget? nav;
  final Widget? search;
  final Widget? actions;

  @override
  Iterable<_HeaderSlot> get slots => _HeaderSlot.values;

  @override
  Widget? childForSlot(_HeaderSlot slot) => switch (slot) {
        _HeaderSlot.brand => brand,
        _HeaderSlot.nav => nav,
        _HeaderSlot.search => search,
        _HeaderSlot.actions => actions,
      };

  @override
  _RenderHeaderLayout createRenderObject(BuildContext context) => _RenderHeaderLayout(oneRow: oneRow, textDirection: Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, _RenderHeaderLayout renderObject) {
    renderObject
      ..oneRow = oneRow
      ..textDirection = Directionality.of(context);
  }
}

class _RenderHeaderLayout extends RenderBox with SlottedContainerRenderObjectMixin<_HeaderSlot, RenderBox> {
  _RenderHeaderLayout({required bool oneRow, required TextDirection textDirection})
      : _oneRow = oneRow,
        _textDirection = textDirection;

  bool get oneRow => _oneRow;
  bool _oneRow;
  set oneRow(bool value) {
    if (value == _oneRow) return;
    _oneRow = value;
    markNeedsLayout();
  }

  TextDirection get textDirection => _textDirection;
  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  // Whether the last layout took two rows; paint, hit-test and semantics order follow the rows.
  bool _twoRows = false;

  static const _twoRowOrder = [_HeaderSlot.brand, _HeaderSlot.search, _HeaderSlot.actions, _HeaderSlot.nav];

  @override
  Iterable<RenderBox> get children => [
        for (final slot in _twoRows ? _twoRowOrder : _HeaderSlot.values) ?childForSlot(slot),
      ];

  static Size _dryLay(RenderBox? child, BoxConstraints constraints) => child?.getDryLayout(constraints) ?? Size.zero;

  Size _lay(RenderBox? child, BoxConstraints constraints) {
    if (child == null) return Size.zero;
    child.layout(constraints, parentUsesSize: true);
    return child.size;
  }

  // Puts [child] at the left-to-right [x] of a [width]-wide header (mirrored in right-to-left),
  // centered in the row that starts at [top] and is [height] tall.
  void _place(RenderBox? child, double width, double x, double top, double height) {
    if (child == null) return;
    final dx = textDirection == TextDirection.ltr ? x : width - x - child.size.width;
    (child.parentData! as BoxParentData).offset = Offset(dx, top + (height - child.size.height) / 2);
  }

  // Measures the children with [lay] (a real or a dry layout) and picks one row or two. With
  // [place] it also positions them (real layout only).
  ({Size size, bool twoRows}) _solve(BoxConstraints constraints, Size Function(RenderBox?, BoxConstraints) lay, {bool place = false}) {
    assert(constraints.hasBoundedWidth, 'CbSiteHeader needs a bounded width.');
    final width = constraints.maxWidth;
    final brand = childForSlot(_HeaderSlot.brand);
    final nav = childForSlot(_HeaderSlot.nav);
    final search = childForSlot(_HeaderSlot.search);
    final actions = childForSlot(_HeaderSlot.actions);
    const bar = BoxConstraints(maxHeight: _barHeightCompact);
    final brandWidth = lay(brand, bar.copyWith(maxWidth: math.max(0, width - 2 * _inset))).width;
    final actionsStart = width - _inset - lay(actions, bar).width;
    // The destinations at their natural width: the scroll view shrink-wraps them.
    var navSize = lay(nav, const BoxConstraints(maxHeight: _barHeight));

    if (oneRow) {
      final navX = _inset + brandWidth + _gap - _navInset;
      final searchStart = nav == null ? _inset + brandWidth + _gap : navX + navSize.width - _navInset + _gap;
      final searchEnd = actions == null ? width - _inset : actionsStart - CbSpace.s400;
      final room = searchEnd - searchStart;
      if (room >= (search == null ? 0 : _searchMinWidth)) {
        if (place) {
          final searchWidth = lay(search, bar.copyWith(maxWidth: math.min(room, _searchMaxWidth))).width;
          _place(brand, width, _inset, 0, _barHeight);
          _place(nav, width, navX, 0, _barHeight);
          _place(search, width, searchEnd - searchWidth, 0, _barHeight);
          _place(actions, width, actionsStart, 0, _barHeight);
        }
        return (size: constraints.constrain(Size(width, _barHeight)), twoRows: false);
      }
    }

    // Two rows. The nav row's first label lines up with the wordmark.
    const navX = _inset - _navInset;
    var navHeight = 0.0;
    if (nav != null) {
      final room = width - 2 * navX;
      if (navSize.width > room) navSize = lay(nav, BoxConstraints(maxWidth: room, maxHeight: _barHeight));
      navHeight = math.max(_navRowHeight, navSize.height);
    }
    if (place) {
      final searchStart = _inset + brandWidth + CbSpace.s400;
      final searchEnd = actions == null ? width - _inset : actionsStart - CbSpace.s300;
      final searchWidth = lay(search, bar.copyWith(maxWidth: math.max(0, math.min(searchEnd - searchStart, _searchMaxWidth)))).width;
      _place(brand, width, _inset, 0, _barHeightCompact);
      _place(search, width, searchEnd - searchWidth, 0, _barHeightCompact);
      _place(actions, width, actionsStart, 0, _barHeightCompact);
      _place(nav, width, navX, _barHeightCompact, navHeight);
    }
    return (size: constraints.constrain(Size(width, _barHeightCompact + navHeight)), twoRows: true);
  }

  @override
  void performLayout() {
    final result = _solve(constraints, _lay, place: true);
    size = result.size;
    if (result.twoRows != _twoRows) {
      _twoRows = result.twoRows;
      markNeedsSemanticsUpdate();
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => _solve(constraints, _dryLay).size;

  @override
  double computeMinIntrinsicHeight(double width) => width.isFinite ? _solve(BoxConstraints(maxWidth: width), _dryLay).size.height : _barHeight;

  @override
  double computeMaxIntrinsicHeight(double width) => computeMinIntrinsicHeight(width);

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in children) {
      context.paintChild(child, offset + (child.parentData! as BoxParentData).offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in children) {
      final hit = result.addWithPaintOffset(
        offset: (child.parentData! as BoxParentData).offset,
        position: position,
        hitTest: (result, transformed) => child.hitTest(result, position: transformed),
      );
      if (hit) return true;
    }
    return false;
  }
}

/// The compact top bar for phones (below `breakpoint-medium`): a leading control or the
/// wordmark, an optional [title], and up to three icon actions (search, EN/ES, call), 56px under
/// the status bar.
///
/// It slides away while the guest scrolls down ([hidden], over `duration-moderate` /
/// `easing-standard`) and returns on the way up; under reduced motion it steps aside at once, and
/// it never hides while keyboard focus is inside it. While hidden it leaves the focus order and the
/// semantics tree. [lifted] adds `shadow-200`; [onDark] puts it over a photo with the dark palette
/// over a fading `background-overlay` scrim.
class CbPhoneTopBar extends StatefulWidget {
  /// Creates the bar.
  const CbPhoneTopBar({super.key, this.leading, this.title, this.actions = const [], this.hidden = false, this.lifted = false, this.onDark = false});

  /// The wordmark or a back button.
  final Widget? leading;

  /// A short page title, centered between leading and actions.
  final Widget? title;

  /// Icon actions (bloom's `CbIconButton`).
  final List<Widget> actions;

  /// Slides the bar away (at once under reduced motion; never while focus is inside it).
  final bool hidden;

  /// Casts `shadow-200` once the page scrolls under it.
  final bool lifted;

  /// Over a photo: a fading scrim instead of a ground, dark palette.
  final bool onDark;

  @override
  State<CbPhoneTopBar> createState() => _CbPhoneTopBarState();
}

class _CbPhoneTopBarState extends State<CbPhoneTopBar> {
  // Focus inside the bar keeps it shown, so focus never sits in a bar that slid away.
  bool _focusInside = false;

  @override
  Widget build(BuildContext context) {
    final leading = widget.leading;
    final title = widget.title;
    final actions = widget.actions;
    final lifted = widget.lifted;
    final onDark = widget.onDark;
    // Under reduced motion the bar still steps aside, at once (the slide duration is zero).
    final gone = widget.hidden && !_focusInside;
    final top = MediaQuery.paddingOf(context).top;
    final Widget bar = Builder(builder: (context) {
      final c = context.cb;
      return AnimatedContainer(
        duration: context.cbDuration(CbDuration.fast),
        curve: CbEasing.standard,
        height: top + _phoneTopBarHeight,
        padding: EdgeInsets.only(top: top, left: CbSpace.s200, right: CbSpace.s200),
        decoration: _barGround(context, onDark: onDark, lifted: lifted),
        child: NavigationToolbar(
          // The toolbar stretches its slots to the bar height; center the wordmark in it.
          leading: leading == null
              ? null
              : Padding(
                  padding: const EdgeInsetsDirectional.only(start: CbSpace.s200),
                  child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, child: leading),
                ),
          middle: title == null
              ? null
              : Semantics(
                  header: true,
                  namesRoute: true,
                  child: DefaultTextStyle.merge(style: CbType.labelLarge.copyWith(color: c.contentPrimary), maxLines: 1, overflow: TextOverflow.ellipsis, child: title),
                ),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: actions),
          middleSpacing: CbSpace.s200,
        ),
      );
    });
    return AnimatedSlide(
      offset: gone ? const Offset(0, -1) : Offset.zero,
      duration: context.cbDuration(CbDuration.moderate),
      curve: CbEasing.standard,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (inside) => setState(() => _focusInside = inside),
        child: ExcludeFocus(
          excluding: gone,
          child: ExcludeSemantics(excluding: gone, child: IgnorePointer(ignoring: gone, child: onDark ? CbThemeIsland(child: bar) : bar)),
        ),
      ),
    );
  }
}

/// The phone tab bar (below `breakpoint-medium`): three to five destinations with glyph and
/// label, 64px above the home indicator, lifted off the page by an upward shadow.
///
/// The current tab has its [CbNavItem.selectedIcon] in brass, a SemiBold `content-primary` label
/// and a brass dot under it; the others are `content-secondary`. [currentIndex] may be null when
/// the page belongs to no tab, and a tab may run an action instead of navigating (Chat opens the
/// chat panel). Counts show as badges on the glyph. Each tab is a link announced as selected
/// when current.
class CbBottomNav extends StatelessWidget {
  /// Creates the tab bar.
  const CbBottomNav({super.key, required this.items, required this.currentIndex, required this.onSelected});

  /// The tabs, three to five.
  final List<CbNavItem> items;

  /// The current tab; null when none is.
  final int? currentIndex;

  /// Called with the pressed tab.
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    // The resting shadow, cast upward instead of down.
    final up = [for (final s in context.cbShadows.s200) s.copyWith(offset: Offset(s.offset.dx, -s.offset.dy))];
    return MediaQuery.withClampedTextScaling(maxScaleFactor: _maxNavTextScale, child: DecoratedBox(
      decoration: BoxDecoration(color: c.backgroundPrimary, boxShadow: up),
      child: Padding(
        padding: EdgeInsets.only(bottom: safeBottom),
        child: SizedBox(
          height: _bottomNavHeight,
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: _mainNavCopy.of(context),
            child: Row(children: [
              for (var i = 0; i < items.length; i++) Expanded(child: _BottomTab(item: items[i], current: i == currentIndex, onPressed: () => onSelected(i))),
            ]),
          ),
        ),
      ),
    ));
  }
}

class _BottomTab extends StatelessWidget {
  const _BottomTab({required this.item, required this.current, required this.onPressed});

  final CbNavItem item;
  final bool current;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final count = item.badgeCount ?? 0;
    return CbPressable(
      onPressed: onPressed,
      link: true,
      selected: current,
      semanticLabel: _spoken(item),
      excludeSemantics: true,
      centered: false,
      borderRadius: BorderRadius.circular(CbRadius.r200),
      builder: (context, s) {
        final color = current || s.active ? c.contentPrimary : c.contentSecondary;
        return SizedBox(
          height: _bottomNavHeight,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            CbBadgeAnchor(
              // Counts here are tallies (saved homes), not alerts: ink, like the header's.
              badge: count > 0 ? CbBadge.count(count, max: 9, tone: CbTone.accent) : null,
              child: Icon(current ? item.selectedIcon ?? item.icon : item.icon, size: CbSize.iconLarge, color: current ? c.brass : color),
            ),
            const SizedBox(height: CbSpace.s100),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: CbSpace.s0),
              // A long label ("Departamentos" in four tabs) shrinks a little rather than losing letters.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: CbType.labelSmall.copyWith(color: color, fontWeight: current ? FontWeight.w600 : FontWeight.w500),
                ),
              ),
            ),
            const SizedBox(height: CbSpace.s100),
            _CurrentDot(visible: current),
          ]),
        );
      },
    );
  }
}
