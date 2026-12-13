import 'package:flutter/material.dart';

import 'theme.dart';
import 'tokens.dart';

/// Side of the check and radio marks (layout constant; the hit area comes from the row).
const double _markSize = 20;

/// The 20px square check mark shared by checkboxes, selectable rows and filter lists, so every
/// checkbox in the system looks and animates the same.
///
/// Checked and indeterminate marks are a solid `content-primary` fill with a
/// `background-primary` glyph; unchecked is a 2px `border-input` outline (3:1 on its ground).
class CbCheckGlyph extends StatelessWidget {
  /// Creates a check mark for [value]: true checked, false unchecked, null indeterminate.
  const CbCheckGlyph({super.key, required this.value, this.error = false, this.hovered = false, this.enabled = true});

  /// Checked, unchecked, or null for the indeterminate dash.
  final bool? value;

  /// Draws the mark in `negative`, e.g. an unaccepted required agreement.
  final bool error;

  /// Tints the empty box while the pointer is over its control.
  final bool hovered;

  /// Disabled marks use `border-subtle`, `field-fill-disabled` and `content-disabled`.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final on = value != false;
    final tone = !enabled ? c.contentDisabled : (error ? c.negative : c.contentPrimary);
    final Color fill;
    if (on) {
      fill = tone;
    } else if (!enabled) {
      fill = c.fieldFillDisabled;
    } else {
      fill = hovered ? c.fieldFillHover : c.fieldFill;
    }
    final edge = !enabled ? c.borderSubtle : (error ? c.negative : (hovered ? c.borderInputHover : c.borderInput));
    return AnimatedContainer(
      duration: context.cbDuration(CbDuration.instant),
      curve: CbEasing.standard,
      width: _markSize,
      height: _markSize,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(CbRadius.r100),
        border: on ? null : Border.all(color: edge, width: CbStroke.thick),
      ),
      child: on
          ? Icon(
              value == null ? Icons.remove_rounded : Icons.check_rounded,
              size: CbSize.iconSmall,
              color: enabled ? c.backgroundPrimary : c.fieldFillDisabled,
            )
          : null,
    );
  }
}

/// The 20px radio dot shared by radio groups, payment method cards and selectable rows.
///
/// Selected is a 6px `content-primary` ring around the ground; unselected is a 2px
/// `border-input` ring.
class CbRadioGlyph extends StatelessWidget {
  /// Creates a radio dot.
  const CbRadioGlyph({super.key, required this.selected, this.error = false, this.hovered = false, this.enabled = true});

  /// Whether this option is the chosen one.
  final bool selected;

  /// Draws the ring in `negative`, e.g. a required choice left empty.
  final bool error;

  /// Tints the empty dot while the pointer is over its control.
  final bool hovered;

  /// Disabled dots use `border-subtle`, `field-fill-disabled` and `content-disabled`.
  final bool enabled;

  /// Width of the selected ring (layout constant: leaves an 8px dot of ground in the middle).
  static const double _selectedRing = 6;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final Color edge;
    if (!enabled) {
      edge = selected ? c.contentDisabled : c.borderSubtle;
    } else if (error) {
      edge = c.negative;
    } else if (selected) {
      edge = c.contentPrimary;
    } else {
      edge = hovered ? c.borderInputHover : c.borderInput;
    }
    final Color fill;
    if (!enabled) {
      fill = c.fieldFillDisabled;
    } else {
      fill = hovered && !selected ? c.fieldFillHover : c.fieldFill;
    }
    return AnimatedContainer(
      duration: context.cbDuration(CbDuration.instant),
      curve: CbEasing.standard,
      width: _markSize,
      height: _markSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(color: edge, width: selected ? _selectedRing : CbStroke.thick),
      ),
    );
  }
}
