import 'package:flutter/widgets.dart';

/// The two languages CrossBorder speaks. Spanish is Mexican Spanish (es-MX).
enum CbLang {
  /// English (United States).
  en('en-US'),

  /// Spanish (Mexico).
  es('es-MX');

  const CbLang(this.tag);

  /// The BCP 47 tag, for platform text services and `Locale`.
  final String tag;

  /// The matching Flutter [Locale].
  Locale get locale => this == CbLang.en ? const Locale('en', 'US') : const Locale('es', 'MX');

  /// The language for [locale]: any Spanish locale maps to [es], everything else to [en].
  static CbLang fromLocale(Locale? locale) => locale?.languageCode == 'es' ? CbLang.es : CbLang.en;
}

/// Sets the language for everything below it. Components read it with `context.cbLang` to pick
/// their built-in strings and formats; the app sets it once near the root (and again when the
/// guest flips the EN | ES toggle).
class CbLangScope extends InheritedWidget {
  /// Provides [lang] to [child].
  const CbLangScope({super.key, required this.lang, required super.child});

  /// The active language.
  final CbLang lang;

  /// The nearest scope's language, or null when there is none.
  static CbLang? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CbLangScope>()?.lang;

  @override
  bool updateShouldNotify(CbLangScope oldWidget) => lang != oldWidget.lang;
}

/// Language accessor on [BuildContext].
extension CbLangContext on BuildContext {
  /// The active language: the nearest [CbLangScope], else the app [Locale] (Spanish for any
  /// `es` locale), else English.
  CbLang get cbLang => CbLangScope.maybeOf(this) ?? CbLang.fromLocale(Localizations.maybeLocaleOf(this));
}

/// A string in both languages, for the text a component writes itself ("Close" / "Cerrar").
/// App content is passed in already translated; this is only for built-in copy.
@immutable
class CbCopy {
  /// Creates a bilingual string.
  const CbCopy(this.en, this.es);

  /// The English text.
  final String en;

  /// The Spanish (Mexico) text.
  final String es;

  /// The text for [lang].
  String resolve(CbLang lang) => lang == CbLang.es ? es : en;

  /// The text for the language active at [context].
  String of(BuildContext context) => resolve(context.cbLang);

  @override
  bool operator ==(Object other) => other is CbCopy && other.en == en && other.es == es;

  @override
  int get hashCode => Object.hash(en, es);

  @override
  String toString() => 'CbCopy($en | $es)';
}
