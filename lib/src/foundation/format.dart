import 'package:flutter/foundation.dart';

import 'locale.dart';

/// A calendar date with no time and no time zone: the night of a stay, a check-in day, a day in
/// the availability calendar. Arithmetic runs in UTC, so daylight-saving changes never shift a
/// day (Tijuana and San Diego both change clocks).
@immutable
class CbDate implements Comparable<CbDate> {
  /// Creates a date. [month] is 1 to 12 and [day] 1 to the month's length; use [addDays] or
  /// [CbDate.fromDateTime] to normalize out-of-range values.
  const CbDate(this.year, this.month, this.day)
      : assert(month >= 1 && month <= 12),
        assert(day >= 1 && day <= 31);

  /// The local calendar date of [dateTime].
  factory CbDate.fromDateTime(DateTime dateTime) => CbDate(dateTime.year, dateTime.month, dateTime.day);

  /// Today on this device's clock, or on [now] when given (tests, server time).
  factory CbDate.today({DateTime? now}) => CbDate.fromDateTime(now ?? DateTime.now());

  /// Parses `YYYY-MM-DD`; anything after the date (a `T…` time part) is ignored.
  /// Throws [FormatException] when it is not a valid date.
  factory CbDate.parse(String value) {
    final date = tryParse(value);
    if (date == null) throw FormatException('Expected YYYY-MM-DD', value);
    return date;
  }

  /// Like [CbDate.parse] but returns null for invalid input.
  static CbDate? tryParse(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(value.trim());
    if (match == null) return null;
    final y = int.parse(match[1]!), m = int.parse(match[2]!), d = int.parse(match[3]!);
    if (m < 1 || m > 12 || d < 1 || d > DateTime.utc(y, m + 1, 0).day) return null;
    return CbDate(y, m, d);
  }

  static CbDate _fromUtc(DateTime utc) => CbDate(utc.year, utc.month, utc.day);

  /// The year, e.g. 2026.
  final int year;

  /// The month, 1 (January) to 12 (December).
  final int month;

  /// The day of the month, from 1.
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// `YYYY-MM-DD`, the format the app's API uses.
  String get iso =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  /// ISO weekday: 1 is Monday, 7 is Sunday.
  int get weekday => _utc.weekday;

  /// The number of days in this date's month.
  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  /// The first day of this date's month.
  CbDate get firstOfMonth => CbDate(year, month, 1);

  /// This date moved by [days] (negative moves back).
  CbDate addDays(int days) => _fromUtc(DateTime.utc(year, month, day + days));

  /// This date moved by [months], clamping the day to the target month's length
  /// (Jan 31 plus one month is Feb 28 or 29).
  CbDate addMonths(int months) {
    final first = DateTime.utc(year, month + months, 1);
    final length = DateTime.utc(first.year, first.month + 1, 0).day;
    return CbDate(first.year, first.month, day > length ? length : day);
  }

  /// Whole days from this date to [other]; positive when [other] is later. The nights of a stay
  /// are `checkIn.daysUntil(checkOut)`.
  int daysUntil(CbDate other) => other._utc.difference(_utc).inDays;

  /// Whether this date is earlier than [other].
  bool isBefore(CbDate other) => compareTo(other) < 0;

  /// Whether this date is later than [other].
  bool isAfter(CbDate other) => compareTo(other) > 0;

  /// Whether this date falls in the same month of the same year as [other].
  bool isSameMonth(CbDate other) => year == other.year && month == other.month;

  /// Midnight UTC of this date, for APIs that need a [DateTime].
  DateTime toUtc() => _utc;

  @override
  int compareTo(CbDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) => other is CbDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => iso;
}

/// The two currencies CrossBorder prices in.
enum CbCurrency {
  /// Mexican peso.
  mxn('MXN'),

  /// US dollar.
  usd('USD');

  const CbCurrency(this.code);

  /// The ISO 4217 code shown after the amount, which tells the two dollar signs apart.
  final String code;

  /// The other currency of the pair.
  CbCurrency get other => this == CbCurrency.mxn ? CbCurrency.usd : CbCurrency.mxn;
}

/// An amount of money in integer minor units (centavos or cents), so sums never drift.
@immutable
class CbMoney implements Comparable<CbMoney> {
  /// Creates an amount of [minor] units of [currency]: `CbMoney(245000, CbCurrency.mxn)` is
  /// $2,450 MXN.
  const CbMoney(this.minor, this.currency);

  /// An amount in whole or fractional pesos: `CbMoney.mxn(2450)`.
  factory CbMoney.mxn(num pesos) => CbMoney((pesos * 100).round(), CbCurrency.mxn);

  /// An amount in whole or fractional dollars: `CbMoney.usd(136.5)`.
  factory CbMoney.usd(num dollars) => CbMoney((dollars * 100).round(), CbCurrency.usd);

  /// Zero in [currency].
  const CbMoney.zero(this.currency) : minor = 0;

  /// The amount in minor units (1/100 of the major unit).
  final int minor;

  /// The currency.
  final CbCurrency currency;

  /// The amount in major units, for display math only; keep sums in [minor].
  double get major => minor / 100;

  /// Whether the amount is zero.
  bool get isZero => minor == 0;

  /// Whether the amount is below zero (a discount or refund).
  bool get isNegative => minor < 0;

  /// The sum; both amounts must share a currency.
  CbMoney operator +(CbMoney other) {
    assert(other.currency == currency, 'Cannot add ${other.currency.code} to ${currency.code}');
    return CbMoney(minor + other.minor, currency);
  }

  /// The difference; both amounts must share a currency.
  CbMoney operator -(CbMoney other) {
    assert(other.currency == currency, 'Cannot subtract ${other.currency.code} from ${currency.code}');
    return CbMoney(minor - other.minor, currency);
  }

  /// The amount times [factor] (nights, a percentage), rounded to the nearest minor unit.
  CbMoney operator *(num factor) => CbMoney((minor * factor).round(), currency);

  /// The amount with its sign flipped.
  CbMoney operator -() => CbMoney(-minor, currency);

  @override
  int compareTo(CbMoney other) {
    assert(other.currency == currency, 'Cannot compare ${other.currency.code} with ${currency.code}');
    return minor.compareTo(other.minor);
  }

  @override
  bool operator ==(Object other) => other is CbMoney && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => '${(minor / 100).toStringAsFixed(2)} ${currency.code}';
}

/// An exchange rate between pesos and dollars, quoted as pesos per dollar (e.g. 18.05).
@immutable
class CbFxRate {
  /// Creates a rate; [mxnPerUsd] must be positive.
  const CbFxRate(this.mxnPerUsd) : assert(mxnPerUsd > 0);

  /// How many pesos one dollar buys.
  final double mxnPerUsd;

  /// [money] in [to], rounded to the nearest minor unit. Same currency returns [money].
  CbMoney convert(CbMoney money, CbCurrency to) {
    if (money.currency == to) return money;
    final minor = to == CbCurrency.usd ? money.minor / mxnPerUsd : money.minor * mxnPerUsd;
    return CbMoney(minor.round(), to);
  }

  /// [money] in the other currency of the pair, for the "≈ $136 USD" line under a peso price.
  CbMoney other(CbMoney money) => convert(money, money.currency.other);

  @override
  bool operator ==(Object other) => other is CbFxRate && other.mxnPerUsd == mxnPerUsd;

  @override
  int get hashCode => mxnPerUsd.hashCode;
}

/// How a weekday name is written. See [CbFormat.weekdayName].
enum CbWeekdayStyle {
  /// One letter: S M T W T F S / D L M X J V S. Calendar headers only where space is tight;
  /// ambiguous on its own, so always pair with [long] in semantics.
  narrow,

  /// Two letters: Su Mo Tu / do lu ma. The calendar grid header.
  short,

  /// Three letters: Sun Mon / dom lun.
  abbreviated,

  /// The full name: Sunday / domingo. Semantics and long dates.
  long,
}

/// How a date is written. None of them is numeric: 11/12 means November 12 in the US and
/// December 11 in Mexico, so CrossBorder always spells the month.
enum CbDateStyle {
  /// "Nov 19" / "19 nov": inside a known year (stay summaries, chat days).
  short,

  /// "Nov 19, 2026" / "19 nov 2026": the default.
  medium,

  /// "November 19, 2026" / "19 de noviembre de 2026": confirmations, legal pages.
  long,

  /// "Thu, Nov 19" / "jue 19 nov": calendars, booking summaries.
  weekday,

  /// "Thursday, November 19, 2026" / "jueves, 19 de noviembre de 2026": semantics labels.
  full,
}

/// EN/ES formatting for dates, times, money and counts. Every function takes the language first
/// so it can be called with `context.cbLang`. Grouping is the same in en-US and es-MX
/// (1,234.56). Amount and code are joined by a no-break space so they never wrap apart.
abstract final class CbFormat {
  static const String _nbsp = ' ';

  // U+2212, the typographic minus: as wide as a digit, so negative amounts align in columns.
  static const String _minus = '−';

  static const List<String> _monthsEn = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const List<String> _monthsEnShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
  ];
  static const List<String> _monthsEs = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', //
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];
  static const List<String> _monthsEsShort = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic', //
  ];

  // Index 0 is Monday, matching ISO weekday - 1.
  static const Map<CbWeekdayStyle, List<String>> _weekdaysEn = {
    CbWeekdayStyle.narrow: ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    CbWeekdayStyle.short: ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'],
    CbWeekdayStyle.abbreviated: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    CbWeekdayStyle.long: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
  };
  static const Map<CbWeekdayStyle, List<String>> _weekdaysEs = {
    CbWeekdayStyle.narrow: ['L', 'M', 'X', 'J', 'V', 'S', 'D'],
    CbWeekdayStyle.short: ['lu', 'ma', 'mi', 'ju', 'vi', 'sá', 'do'],
    CbWeekdayStyle.abbreviated: ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'],
    CbWeekdayStyle.long: ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
  };

  /// [text] with its first letter upper-cased, for Spanish month and day names that start a
  /// line ("noviembre 2026" as a calendar title becomes "Noviembre 2026").
  static String capitalize(String text) => text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  /// The name of [month] (1 to 12): "November" / "noviembre", or "Nov" / "nov" when [short].
  static String monthName(CbLang lang, int month, {bool short = false}) {
    final names = lang == CbLang.es ? (short ? _monthsEsShort : _monthsEs) : (short ? _monthsEnShort : _monthsEn);
    return names[month - 1];
  }

  /// The name of ISO [weekday] (1 Monday to 7 Sunday) in [style].
  static String weekdayName(CbLang lang, int weekday, {CbWeekdayStyle style = CbWeekdayStyle.long}) =>
      (lang == CbLang.es ? _weekdaysEs : _weekdaysEn)[style]![weekday - 1];

  /// The ISO weekday a calendar week starts on. Both en-US and es-MX start on Sunday (7);
  /// read it rather than hard-coding so a Monday-first locale can be added later.
  static int firstDayOfWeek(CbLang lang) => DateTime.sunday;

  /// [date] written in [style]. See [CbDateStyle].
  static String date(CbLang lang, CbDate date, {CbDateStyle style = CbDateStyle.medium}) {
    final es = lang == CbLang.es;
    final mShort = monthName(lang, date.month, short: true);
    final mLong = monthName(lang, date.month);
    switch (style) {
      case CbDateStyle.short:
        return es ? '${date.day} $mShort' : '$mShort ${date.day}';
      case CbDateStyle.medium:
        return es ? '${date.day} $mShort ${date.year}' : '$mShort ${date.day}, ${date.year}';
      case CbDateStyle.long:
        return es ? '${date.day} de $mLong de ${date.year}' : '$mLong ${date.day}, ${date.year}';
      case CbDateStyle.weekday:
        final wd = weekdayName(lang, date.weekday, style: CbWeekdayStyle.abbreviated);
        return es ? '$wd ${date.day} $mShort' : '$wd, $mShort ${date.day}';
      case CbDateStyle.full:
        final wd = weekdayName(lang, date.weekday);
        return es ? '$wd, ${date.day} de $mLong de ${date.year}' : '$wd, $mLong ${date.day}, ${date.year}';
    }
  }

  /// A stay or date span, shortest unambiguous form. Same month: "Nov 19 – 22" / "19–22 nov";
  /// across months: "Nov 29 – Dec 2" / "29 nov – 2 dic"; across years (or with [withYear]):
  /// "Dec 30, 2026 – Jan 2, 2027" / "30 dic 2026 – 2 ene 2027".
  static String dateRange(CbLang lang, CbDate start, CbDate end, {bool withYear = false}) {
    final es = lang == CbLang.es;
    if (withYear || start.year != end.year) {
      return '${date(lang, start)} – ${date(lang, end)}';
    }
    if (start.month == end.month) {
      final m = monthName(lang, start.month, short: true);
      return es ? '${start.day}–${end.day} $m' : '$m ${start.day} – ${end.day}';
    }
    return '${date(lang, start, style: CbDateStyle.short)} – ${date(lang, end, style: CbDateStyle.short)}';
  }

  /// "[n] [one]" or "[n] [other]" in [lang]: `count(lang, 3, CbCopy('bed', 'cama'), CbCopy('beds', 'camas'))`.
  static String count(CbLang lang, int n, CbCopy one, CbCopy other) =>
      '${number(lang, n)} ${(n == 1 ? one : other).resolve(lang)}';

  /// "1 night" / "3 nights", "1 noche" / "3 noches".
  static String nights(CbLang lang, int n) => count(lang, n, const CbCopy('night', 'noche'), const CbCopy('nights', 'noches'));

  /// "1 guest" / "2 guests", "1 huésped" / "2 huéspedes".
  static String guests(CbLang lang, int n) =>
      count(lang, n, const CbCopy('guest', 'huésped'), const CbCopy('guests', 'huéspedes'));

  /// [value] with thousands grouping and [decimals] fixed decimals: "12,480", "18.05".
  static String number(CbLang lang, num value, {int decimals = 0}) {
    final negative = value < 0;
    final fixed = value.abs().toStringAsFixed(decimals);
    final dot = fixed.indexOf('.');
    final whole = dot < 0 ? fixed : fixed.substring(0, dot);
    final buffer = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
      buffer.write(whole[i]);
    }
    final text = dot < 0 ? buffer.toString() : '$buffer${fixed.substring(dot)}';
    return negative ? '-$text' : text;
  }

  /// [money] for display: "$2,450 MXN", "$136.50 USD", "−$300 MXN" (a true minus sign, U+2212). [decimals] defaults to 0
  /// for whole amounts and 2 otherwise; [code] false drops the ISO code where the currency is
  /// already clear from context (a column header, the second line of a dual price).
  static String money(CbLang lang, CbMoney money, {int? decimals, bool code = true}) {
    final places = decimals ?? (money.minor % 100 == 0 ? 0 : 2);
    final amount = number(lang, money.minor.abs() / 100, decimals: places);
    final sign = money.isNegative ? _minus : '';
    return code ? '$sign\$$amount$_nbsp${money.currency.code}' : '$sign\$$amount';
  }

  /// A short form for map pins and tight cards: "$950", "$2.4k" / "$2.4 mil", "$12k" /
  /// "$12 mil", "$1.2M" / "$1.2 M". [code] appends the ISO code.
  static String moneyCompact(CbLang lang, CbMoney money, {bool code = false}) {
    final major = money.minor.abs() / 100;
    final sign = money.isNegative ? _minus : '';
    final es = lang == CbLang.es;
    // The value as it will be shown in a band: one decimal under 10, whole above.
    String digitsOf(double v) {
      var text = v.toStringAsFixed(v < 10 ? 1 : 0);
      if (text.endsWith('.0')) text = text.substring(0, text.length - 2);
      return text;
    }

    String scaled(String digits, String enSuffix, String esSuffix) => es ? '$digits$_nbsp$esSuffix' : '$digits$enSuffix';

    // Round first, then pick the band, so 999.6 reads "$1k" and 999,950 reads "$1M".
    final String amount;
    final thousands = digitsOf(major / 1000);
    if (major.round() < 1000) {
      amount = number(lang, major.round());
    } else if (double.parse(thousands) < 1000) {
      amount = scaled(thousands, 'k', 'mil');
    } else {
      amount = scaled(digitsOf(major / 1000000), 'M', 'M');
    }
    final text = '$sign\$$amount';
    return code ? '$text$_nbsp${money.currency.code}' : text;
  }

  /// [money] as a screen reader should say it: "2,450 Mexican pesos" / "2,450 pesos
  /// mexicanos", "136.50 US dollars" / "136.50 dólares estadounidenses".
  static String moneySpoken(CbLang lang, CbMoney money) {
    final places = money.minor % 100 == 0 ? 0 : 2;
    final amount = number(lang, money.minor.abs() / 100, decimals: places);
    final es = lang == CbLang.es;
    final name = switch (money.currency) {
      CbCurrency.mxn => es ? 'pesos mexicanos' : 'Mexican pesos',
      CbCurrency.usd => es ? 'dólares estadounidenses' : 'US dollars',
    };
    final sign = money.isNegative ? (es ? 'menos ' : 'minus ') : '';
    return '$sign$amount $name';
  }

  /// The clock time of [time]: "1:05 PM" in English, "13:05" in Spanish (Mexico).
  static String time(CbLang lang, DateTime time) {
    final minutes = time.minute.toString().padLeft(2, '0');
    if (lang == CbLang.es) return '${time.hour}:$minutes';
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '$hour:$minutes$_nbsp${time.hour < 12 ? 'AM' : 'PM'}';
  }

  /// How long ago (or until) [then], from [now]: "just now" / "ahora", "5 min ago" /
  /// "hace 5 min", "3 h ago" / "hace 3 h", "yesterday" / "ayer", "4 days ago" / "hace 4 días",
  /// then a short date. Future times read "in 5 min" / "en 5 min".
  static String relative(CbLang lang, DateTime then, {DateTime? now}) {
    final es = lang == CbLang.es;
    final reference = now ?? DateTime.now();
    final diff = reference.difference(then);
    final future = diff.isNegative;
    final span = diff.abs();
    String wrap(String amount) => future ? (es ? 'en $amount' : 'in $amount') : (es ? 'hace $amount' : '$amount ago');
    if (span.inMinutes < 1) return es ? 'ahora' : 'just now';
    if (span.inHours < 1) return wrap('${span.inMinutes} min');
    if (span.inDays < 1) return wrap('${span.inHours} h');
    final days = CbDate.fromDateTime(then).daysUntil(CbDate.fromDateTime(reference)).abs();
    if (days == 1) return future ? (es ? 'mañana' : 'tomorrow') : (es ? 'ayer' : 'yesterday');
    if (days < 7) return wrap(count(lang, days, const CbCopy('day', 'día'), const CbCopy('days', 'días')));
    final date = CbDate.fromDateTime(then);
    return CbFormat.date(lang, date, style: date.year == reference.year ? CbDateStyle.short : CbDateStyle.medium);
  }

  /// A day heading for chat threads and schedules: "Today" / "Hoy", "Yesterday" / "Ayer",
  /// "Tomorrow" / "Mañana", else "Thu, Nov 19" / "jue 19 nov" (with the year when it differs).
  /// Spanish weekday names stay lower-case; [capitalize] them at the start of a line.
  static String dayLabel(CbLang lang, CbDate day, {CbDate? today}) {
    final es = lang == CbLang.es;
    final reference = today ?? CbDate.today();
    switch (reference.daysUntil(day)) {
      case 0:
        return es ? 'Hoy' : 'Today';
      case -1:
        return es ? 'Ayer' : 'Yesterday';
      case 1:
        return es ? 'Mañana' : 'Tomorrow';
    }
    final label = date(lang, day, style: CbDateStyle.weekday);
    if (day.year == reference.year) return label;
    return es ? '$label ${day.year}' : '$label, ${day.year}';
  }

  /// A wait or drive time: "45 min", "1 h", "1 h 20 min". [long] spells it for screen readers:
  /// "1 hour 20 minutes" / "1 hora 20 minutos".
  static String minutes(CbLang lang, Duration duration, {bool long = false}) {
    final total = duration.inMinutes;
    final h = total ~/ 60, m = total % 60;
    if (!long) {
      if (h == 0) return '$m min';
      return m == 0 ? '$h h' : '$h h $m min';
    }
    final hours = count(lang, h, const CbCopy('hour', 'hora'), const CbCopy('hours', 'horas'));
    final mins = count(lang, m, const CbCopy('minute', 'minuto'), const CbCopy('minutes', 'minutos'));
    if (h == 0) return mins;
    return m == 0 ? hours : '$hours $mins';
  }
}
