import 'package:crossborder_design/crossborder_design.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const en = CbLang.en;
const es = CbLang.es;
const nbsp = ' ';

void main() {
  group('CbDate', () {
    test('parses, prints and rejects', () {
      expect(CbDate.parse('2026-11-19'), const CbDate(2026, 11, 19));
      expect(CbDate.parse('2026-11-19T22:30:00Z').iso, '2026-11-19');
      expect(CbDate.tryParse('2026-02-30'), isNull);
      expect(CbDate.tryParse('19/11/2026'), isNull);
      expect(() => CbDate.parse('nope'), throwsFormatException);
    });

    test('arithmetic crosses months, years and daylight-saving changes', () {
      expect(const CbDate(2026, 12, 30).addDays(3), const CbDate(2027, 1, 2));
      expect(const CbDate(2026, 3, 7).addDays(1), const CbDate(2026, 3, 8));
      expect(const CbDate(2026, 3, 1).daysUntil(const CbDate(2026, 3, 15)), 14);
      expect(const CbDate(2026, 11, 1).daysUntil(const CbDate(2026, 11, 2)), 1);
      expect(const CbDate(2026, 1, 31).addMonths(1), const CbDate(2026, 2, 28));
      expect(const CbDate(2028, 1, 31).addMonths(1), const CbDate(2028, 2, 29));
      expect(const CbDate(2026, 11, 19).addMonths(-11), const CbDate(2025, 12, 19));
      expect(const CbDate(2026, 2, 10).daysInMonth, 28);
      expect(const CbDate(2026, 11, 19).weekday, DateTime.thursday);
      expect(const CbDate(2026, 11, 19).isBefore(const CbDate(2026, 11, 20)), isTrue);
      expect(const CbDate(2026, 11, 19).firstOfMonth, const CbDate(2026, 11, 1));
    });
  });

  group('money', () {
    test('formats both currencies with codes', () {
      expect(CbFormat.money(en, CbMoney.mxn(2450)), '\$2,450${nbsp}MXN');
      expect(CbFormat.money(es, CbMoney.mxn(2450)), '\$2,450${nbsp}MXN');
      expect(CbFormat.money(en, CbMoney.usd(136.5)), '\$136.50${nbsp}USD');
      expect(CbFormat.money(en, CbMoney.mxn(1234567.89)), '\$1,234,567.89${nbsp}MXN');
      expect(CbFormat.money(en, -CbMoney.mxn(300)), '−\$300${nbsp}MXN');
      expect(CbFormat.money(en, CbMoney.usd(136), code: false), '\$136');
      expect(CbFormat.money(en, CbMoney.usd(136), decimals: 2), '\$136.00${nbsp}USD');
    });

    test('compact forms for pins', () {
      expect(CbFormat.moneyCompact(en, CbMoney.mxn(950)), '\$950');
      expect(CbFormat.moneyCompact(en, CbMoney.mxn(2450)), '\$2.5k');
      expect(CbFormat.moneyCompact(es, CbMoney.mxn(2400)), '\$2.4${nbsp}mil');
      expect(CbFormat.moneyCompact(en, CbMoney.mxn(12000)), '\$12k');
      expect(CbFormat.moneyCompact(en, CbMoney.mxn(1200000)), '\$1.2M');
      expect(CbFormat.moneyCompact(en, CbMoney.usd(136), code: true), '\$136${nbsp}USD');
      // Rounded before the band is picked.
      expect(CbFormat.moneyCompact(en, CbMoney.mxn(999.6)), '\$1k');
      expect(CbFormat.moneyCompact(en, CbMoney.mxn(999950)), '\$1M');
      expect(CbFormat.moneyCompact(en, CbMoney.mxn(9960)), '\$10k');
    });

    test('spoken forms name the currency', () {
      expect(CbFormat.moneySpoken(en, CbMoney.mxn(2450)), '2,450 Mexican pesos');
      expect(CbFormat.moneySpoken(es, CbMoney.usd(136.5)), '136.50 dólares estadounidenses');
      expect(CbFormat.moneySpoken(en, -CbMoney.mxn(300)), 'minus 300 Mexican pesos');
      expect(CbFormat.moneySpoken(es, -CbMoney.mxn(300)), 'menos 300 pesos mexicanos');
    });

    test('arithmetic and conversion stay in minor units', () {
      final night = CbMoney.mxn(2450);
      expect(night * 3 + CbMoney.mxn(600), CbMoney.mxn(7950));
      expect(night - CbMoney.mxn(450), CbMoney.mxn(2000));
      const rate = CbFxRate(18);
      expect(rate.convert(CbMoney.mxn(1800), CbCurrency.usd), CbMoney.usd(100));
      expect(rate.other(CbMoney.usd(10)), CbMoney.mxn(180));
      expect(rate.convert(night, CbCurrency.mxn), night);
      expect(CbCurrency.mxn.other, CbCurrency.usd);
    });
  });

  group('dates', () {
    const d = CbDate(2026, 11, 19);
    test('styles in both languages, never numeric', () {
      expect(CbFormat.date(en, d, style: CbDateStyle.short), 'Nov 19');
      expect(CbFormat.date(es, d, style: CbDateStyle.short), '19 nov');
      expect(CbFormat.date(en, d), 'Nov 19, 2026');
      expect(CbFormat.date(es, d), '19 nov 2026');
      expect(CbFormat.date(en, d, style: CbDateStyle.long), 'November 19, 2026');
      expect(CbFormat.date(es, d, style: CbDateStyle.long), '19 de noviembre de 2026');
      expect(CbFormat.date(en, d, style: CbDateStyle.weekday), 'Thu, Nov 19');
      expect(CbFormat.date(es, d, style: CbDateStyle.weekday), 'jue 19 nov');
      expect(CbFormat.date(en, d, style: CbDateStyle.full), 'Thursday, November 19, 2026');
      expect(CbFormat.date(es, d, style: CbDateStyle.full), 'jueves, 19 de noviembre de 2026');
    });

    test('ranges pick the shortest unambiguous form', () {
      expect(CbFormat.dateRange(en, d, const CbDate(2026, 11, 22)), 'Nov 19 – 22');
      expect(CbFormat.dateRange(es, d, const CbDate(2026, 11, 22)), '19–22 nov');
      expect(CbFormat.dateRange(en, const CbDate(2026, 11, 29), const CbDate(2026, 12, 2)), 'Nov 29 – Dec 2');
      expect(CbFormat.dateRange(es, const CbDate(2026, 11, 29), const CbDate(2026, 12, 2)), '29 nov – 2 dic');
      expect(CbFormat.dateRange(en, const CbDate(2026, 12, 30), const CbDate(2027, 1, 2)), 'Dec 30, 2026 – Jan 2, 2027');
      expect(CbFormat.dateRange(es, const CbDate(2026, 12, 30), const CbDate(2027, 1, 2)), '30 dic 2026 – 2 ene 2027');
    });

    test('names, week start and day labels', () {
      expect(CbFormat.monthName(es, 11), 'noviembre');
      expect(CbFormat.capitalize(CbFormat.monthName(es, 11)), 'Noviembre');
      expect(CbFormat.weekdayName(es, DateTime.wednesday, style: CbWeekdayStyle.narrow), 'X');
      expect(CbFormat.weekdayName(es, DateTime.sunday, style: CbWeekdayStyle.short), 'do');
      expect(CbFormat.weekdayName(en, DateTime.sunday, style: CbWeekdayStyle.short), 'Su');
      expect(CbFormat.firstDayOfWeek(en), DateTime.sunday);
      expect(CbFormat.firstDayOfWeek(es), DateTime.sunday);
      expect(CbFormat.dayLabel(en, d, today: d), 'Today');
      expect(CbFormat.dayLabel(es, const CbDate(2026, 11, 18), today: d), 'Ayer');
      expect(CbFormat.dayLabel(es, const CbDate(2026, 11, 20), today: d), 'Mañana');
      expect(CbFormat.dayLabel(en, const CbDate(2026, 11, 12), today: d), 'Thu, Nov 12');
      expect(CbFormat.dayLabel(es, const CbDate(2025, 11, 12), today: d), 'mié 12 nov 2025');
    });
  });

  group('counts and times', () {
    test('plurals', () {
      expect(CbFormat.nights(en, 1), '1 night');
      expect(CbFormat.nights(es, 3), '3 noches');
      expect(CbFormat.guests(es, 1), '1 huésped');
      expect(CbFormat.guests(es, 4), '4 huéspedes');
      expect(CbFormat.number(en, 12480), '12,480');
      expect(CbFormat.number(en, 18.05, decimals: 2), '18.05');
    });

    test('clock and relative times', () {
      final t = DateTime(2026, 11, 19, 13, 5);
      expect(CbFormat.time(en, t), '1:05${nbsp}PM');
      expect(CbFormat.time(es, t), '13:05');
      expect(CbFormat.time(en, DateTime(2026, 11, 19, 0, 30)), '12:30${nbsp}AM');
      expect(CbFormat.relative(en, t, now: t.add(const Duration(seconds: 20))), 'just now');
      expect(CbFormat.relative(es, t, now: t.add(const Duration(minutes: 5))), 'hace 5 min');
      expect(CbFormat.relative(en, t, now: t.add(const Duration(hours: 3))), '3 h ago');
      expect(CbFormat.relative(es, t, now: t.add(const Duration(days: 1))), 'ayer');
      expect(CbFormat.relative(en, t, now: t.add(const Duration(days: 4))), '4 days ago');
      expect(CbFormat.relative(en, t, now: t.subtract(const Duration(minutes: 10))), 'in 10 min');
      expect(CbFormat.relative(en, t, now: t.add(const Duration(days: 30))), 'Nov 19');
    });

    test('wait and drive times', () {
      expect(CbFormat.minutes(en, const Duration(minutes: 45)), '45 min');
      expect(CbFormat.minutes(es, const Duration(minutes: 80)), '1 h 20 min');
      expect(CbFormat.minutes(en, const Duration(minutes: 60)), '1 h');
      expect(CbFormat.minutes(en, const Duration(minutes: 80), long: true), '1 hour 20 minutes');
      expect(CbFormat.minutes(es, const Duration(minutes: 1), long: true), '1 minuto');
    });
  });

  group('language', () {
    test('copy resolves per language', () {
      const close = CbCopy('Close', 'Cerrar');
      expect(close.resolve(en), 'Close');
      expect(close.resolve(es), 'Cerrar');
      expect(CbLang.fromLocale(const Locale('es', 'ES')), es);
      expect(CbLang.fromLocale(const Locale('fr')), en);
      expect(es.tag, 'es-MX');
    });

    testWidgets('context.cbLang reads the scope, then the locale', (tester) async {
      late CbLang scoped, fromLocale;
      await tester.pumpWidget(Localizations(
        locale: const Locale('es', 'MX'),
        delegates: const [DefaultWidgetsLocalizations.delegate],
        child: Builder(builder: (context) {
          fromLocale = context.cbLang;
          return CbLangScope(
            lang: en,
            child: Builder(builder: (context) {
              scoped = context.cbLang;
              return const SizedBox();
            }),
          );
        }),
      ));
      expect(fromLocale, es);
      expect(scoped, en);
    });
  });
}
