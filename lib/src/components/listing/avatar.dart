import 'package:flutter/material.dart';

import '../../foundation/locale.dart';
import '../../foundation/theme.dart';
import '../../foundation/tokens.dart';

/// Diameters of [CbAvatar].
enum CbAvatarSize {
  /// 24px: dense rows and stacked reviewer faces. Initials shrink to one letter.
  xsmall(24),

  /// 32px: review rows, compact chat bubbles.
  small(32),

  /// 40px: list rows, the admin inbox, chat headers. The default.
  medium(40),

  /// 56px: the host card.
  large(56),

  /// 80px: the host profile header.
  xlarge(80);

  const CbAvatarSize(this.diameter);

  /// The diameter in logical pixels.
  final double diameter;
}

/// Whether a person (host, team member, guest in the inbox) can answer right now.
enum CbPresence {
  /// Reachable now: a solid `positive` dot.
  online,

  /// Signed in but idle: a `warning` ring with a dot inside.
  away,

  /// Not reachable: a hollow `content-tertiary` ring.
  offline,

  /// The live connection is being set up: a hollow `info` ring.
  connecting;

  /// The spoken and visible name of this presence, e.g. "online" / "en línea".
  String label(CbLang lang) => switch (this) {
        online => const CbCopy('online', 'en línea').resolve(lang),
        away => const CbCopy('away', 'ausente').resolve(lang),
        offline => const CbCopy('offline', 'desconectado').resolve(lang),
        connecting => const CbCopy('connecting', 'conectando').resolve(lang),
      };
}

/// A person's photo, initials or glyph in a circle, with an optional presence dot and verified
/// seal: the host on a listing, a reviewer, a team member in chat.
///
/// Content falls back in order: [image] (initials show while it loads and if it fails), the
/// initials of [name], then [icon], then a person glyph. The initials sit on a fill picked from
/// the name, so the same person keeps the same color across the app and neighbors differ.
///
/// The avatar is not interactive. Put it inside a pressable row or button when it should open a
/// profile; the parent owns the 44px target.
class CbAvatar extends StatelessWidget {
  /// Creates an avatar.
  const CbAvatar({
    super.key,
    this.name,
    this.image,
    this.icon,
    this.size = CbAvatarSize.medium,
    this.presence,
    this.verified = false,
    this.ringColor,
    this.semanticLabel,
  });

  /// The person's display name. Gives the initials and the spoken label.
  final String? name;

  /// The person's photo.
  final ImageProvider? image;

  /// A glyph used when there is no photo and no name, e.g. `Icons.support_agent_rounded` for the
  /// team or `Icons.auto_awesome_rounded` for the assistant.
  final IconData? icon;

  /// The diameter.
  final CbAvatarSize size;

  /// Shows a presence dot at the bottom end and speaks it.
  final CbPresence? presence;

  /// Shows the brass verified seal (bottom end, or top end when [presence] is set) and speaks it.
  final bool verified;

  /// The surface the avatar sits on, drawn as a ring around the dot and the seal so they read
  /// as cut out. Defaults to `background-primary`; pass `context.cb.backgroundSecondary` on cards.
  final Color? ringColor;

  /// Replaces the spoken label built from [name], [verified] and [presence]. With neither a
  /// label nor a name the avatar is decorative and hidden from screen readers.
  final String? semanticLabel;

  // The presence dot is this share of the diameter, kept between the two bounds below.
  static const double _dotShare = 0.28;
  static const double _dotMin = 8;
  static const double _dotMax = 16;

  // The verified seal is this much larger than the dot so its check stays legible.
  static const double _sealScale = 1.35;

  /// The one or two letters shown for [name]: first and last word, upper-cased. One letter for
  /// [CbAvatarSize.xsmall]. Empty when [name] has no letters.
  static String initialsOf(String? name, {CbAvatarSize size = CbAvatarSize.medium}) {
    if (name == null) return '';
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty && RegExp(r'\p{L}', unicode: true).hasMatch(w.characters.first)).toList();
    if (words.isEmpty) return '';
    final first = words.first.characters.first;
    if (size == CbAvatarSize.xsmall || words.length == 1) return first.toUpperCase();
    return (first + words.last.characters.first).toUpperCase();
  }

  // A stable index from the name's code units (String.hashCode is not stable across platforms).
  static int _hue(String seed, int count) {
    var h = 0;
    for (final unit in seed.codeUnits) {
      h = (h * 31 + unit) & 0x7fffffff;
    }
    return h % count;
  }

  TextStyle get _initialsStyle => switch (size) {
        CbAvatarSize.xsmall || CbAvatarSize.small => CbType.labelSmall,
        CbAvatarSize.medium => CbType.labelMedium,
        CbAvatarSize.large => CbType.headingSmall,
        CbAvatarSize.xlarge => CbType.headingMedium,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final lang = context.cbLang;
    final d = size.diameter;
    final ring = ringColor ?? c.backgroundPrimary;
    final initials = initialsOf(name, size: size);

    // Fills for initials: soft role fills with their text-safe foregrounds.
    final fills = <(Color, Color)>[
      (c.brandSubtle, c.contentBrand),
      (c.signatureSubtle, c.contentPrimary),
      (c.positiveSubtle, c.positive),
      (c.warningSubtle, c.warning),
      (c.backgroundTertiary, c.contentPrimary),
    ];
    final (fill, ink) = initials.isEmpty ? (c.backgroundTertiary, c.contentSecondary) : fills[_hue(name!.trim().toLowerCase(), fills.length)];

    final Widget fallback = Center(
      child: initials.isNotEmpty
          ? Text(initials, maxLines: 1, overflow: TextOverflow.clip, style: _initialsStyle.copyWith(color: ink, height: 1))
          : Icon(icon ?? Icons.person_rounded, size: d * 0.55, color: ink),
    );

    final image = this.image;
    Widget face = DecoratedBox(
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      child: image == null
          ? fallback
          : Stack(fit: StackFit.expand, children: [
              fallback,
              Image(
                image: image,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                frameBuilder: (context, child, frame, sync) => AnimatedOpacity(
                  opacity: sync || frame != null ? 1 : 0,
                  duration: context.cbDuration(CbDuration.fast),
                  curve: CbEasing.enter,
                  child: child,
                ),
                errorBuilder: (context, error, stack) => const SizedBox.shrink(),
              ),
            ]),
    );
    face = ClipOval(child: SizedBox.square(dimension: d, child: face));

    final dot = (d * _dotShare).clamp(_dotMin, _dotMax);
    final presence = this.presence;
    final children = <Widget>[face];
    if (presence != null) {
      children.add(PositionedDirectional(end: 0, bottom: 0, child: CbPresenceDot(presence, size: dot, ringColor: ring)));
    }
    if (verified) {
      final seal = dot * _sealScale;
      final glyph = _Seal(diameter: seal, ring: ring);
      children.add(presence == null ? PositionedDirectional(end: -seal * 0.1, bottom: -seal * 0.1, child: glyph) : PositionedDirectional(end: -seal * 0.1, top: -seal * 0.1, child: glyph));
    }

    final avatar = SizedBox.square(dimension: d, child: Stack(clipBehavior: Clip.none, children: children));

    final label = semanticLabel ??
        (name == null || name!.trim().isEmpty
            ? null
            : [
                name!.trim(),
                if (verified) const CbCopy('verified', 'verificado').resolve(lang),
                if (presence != null) presence.label(lang),
              ].join(', '));
    if (label == null) return ExcludeSemantics(child: avatar);
    return Semantics(image: true, label: label, excludeSemantics: true, child: avatar);
  }
}

/// The presence mark on its own: a solid `positive` dot (online), a `warning` ring with a dot
/// (away), a hollow `content-tertiary` ring (offline) or a hollow `info` ring (connecting).
/// Shape carries the state as well as color. Decorative: speak the state in a nearby label.
///
/// [CbAvatar] places it at its bottom end; presence lines ("Team online") put it before text.
class CbPresenceDot extends StatelessWidget {
  /// Creates a dot for [presence].
  const CbPresenceDot(this.presence, {super.key, this.size = 8, this.ringColor});

  /// The state shown.
  final CbPresence presence;

  /// Outer diameter, ring included.
  final double size;

  /// The surface behind the dot, drawn as a 2px cut-out ring. Defaults to `background-primary`.
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final c = context.cb;
    final diameter = size;
    final ring = ringColor ?? c.backgroundPrimary;
    final color = switch (presence) {
      CbPresence.online => c.positive,
      CbPresence.away => c.warning,
      CbPresence.offline => c.contentTertiary,
      CbPresence.connecting => c.info,
    };
    // Shape carries the state as well as color: solid, ring with a dot, hollow ring.
    final solid = presence == CbPresence.online || presence == CbPresence.away;
    final inner = diameter - CbStroke.thick * 2;
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(shape: BoxShape.circle, color: ring),
      alignment: Alignment.center,
      child: Container(
        width: inner,
        height: inner,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: solid ? color : ring,
          border: solid ? null : Border.all(color: color, width: CbStroke.thick),
        ),
        alignment: Alignment.center,
        child: presence == CbPresence.away ? Container(width: inner / 3, height: inner / 3, decoration: BoxDecoration(shape: BoxShape.circle, color: ring)) : null,
      ),
    );
  }
}

class _Seal extends StatelessWidget {
  const _Seal({required this.diameter, required this.ring});

  final double diameter;
  final Color ring;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(shape: BoxShape.circle, color: ring),
      alignment: Alignment.center,
      child: Icon(Icons.verified_rounded, size: diameter - CbStroke.thick, color: context.cb.brass),
    );
  }
}
