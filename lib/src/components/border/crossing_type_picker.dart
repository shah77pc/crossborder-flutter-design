import 'package:flutter/material.dart';

import '../../foundation/locale.dart';
import '../../foundation/tokens.dart';
import '../action/chip.dart';

/// How a guest crosses the border.
enum CbCrossingMode {
  /// By car, in the passenger vehicle lanes.
  vehicle(CbCopy('By car', 'En auto'), Icons.directions_car_rounded),

  /// On foot, in the pedestrian lanes.
  pedestrian(CbCopy('On foot', 'A pie'), Icons.directions_walk_rounded);

  const CbCrossingMode(this._label, this.icon);

  final CbCopy _label;

  /// The mode's glyph.
  final IconData icon;

  /// "By car" / "En auto".
  String label(CbLang lang) => _label.resolve(lang);
}

/// Which lane a guest uses. SENTRI and Ready Lane are program names and stay in English.
enum CbCrossingLane {
  /// General lanes.
  standard(CbCopy('General', 'General')),

  /// SENTRI, trusted travelers; vehicles only at these crossings.
  sentri(CbCopy('SENTRI', 'SENTRI')),

  /// Ready Lane, for RFID-enabled documents.
  ready(CbCopy('Ready Lane', 'Ready Lane'));

  const CbCrossingLane(this._label);

  final CbCopy _label;

  /// "General", "SENTRI", "Ready Lane".
  String label(CbLang lang) => _label.resolve(lang);

  /// The lanes offered for [mode]: SENTRI only by car.
  static List<CbCrossingLane> forMode(CbCrossingMode mode) =>
      mode == CbCrossingMode.vehicle ? values : const [standard, ready];
}

const _copyMode = CbCopy('How you cross', 'Cómo cruzas');
const _copyLane = CbCopy('Lane', 'Carril');

/// Chooses how the guest crosses (by car or on foot) and the lane (General, SENTRI, Ready Lane),
/// as two single-choice chip groups. SENTRI is offered by car only; switching to on foot with
/// SENTRI chosen falls back to General. Each group is one tab stop with arrow keys inside.
class CbCrossingTypePicker extends StatelessWidget {
  /// Creates the picker; [onChanged] null shows it disabled.
  const CbCrossingTypePicker({super.key, required this.mode, required this.lane, required this.onChanged});

  /// The chosen mode.
  final CbCrossingMode mode;

  /// The chosen lane.
  final CbCrossingLane lane;

  /// Called with the new mode and lane.
  final void Function(CbCrossingMode mode, CbCrossingLane lane)? onChanged;

  @override
  Widget build(BuildContext context) {
    final lang = context.cbLang;
    final onChanged = this.onChanged;
    final lanes = CbCrossingLane.forMode(mode);
    final shownLane = lanes.contains(lane) ? lane : CbCrossingLane.standard;
    return Wrap(spacing: CbSpace.s300, runSpacing: CbSpace.s200, children: [
      CbChipGroup<CbCrossingMode>(
        semanticLabel: _copyMode.resolve(lang),
        options: [
          for (final m in CbCrossingMode.values) CbChipOption(value: m, label: m.label(lang), icon: m.icon),
        ],
        selected: {mode},
        onChanged: onChanged == null
            ? null
            : (set) {
                if (set.isEmpty || set.first == mode) return;
                final next = set.first;
                onChanged(next, CbCrossingLane.forMode(next).contains(lane) ? lane : CbCrossingLane.standard);
              },
      ),
      CbChipGroup<CbCrossingLane>(
        semanticLabel: _copyLane.resolve(lang),
        options: [for (final l in lanes) CbChipOption(value: l, label: l.label(lang))],
        selected: {shownLane},
        onChanged: onChanged == null
            ? null
            : (set) {
                if (set.isEmpty || set.first == shownLane) return;
                onChanged(mode, set.first);
              },
      ),
    ]);
  }
}
