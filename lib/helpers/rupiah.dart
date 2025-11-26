import 'package:intl/intl.dart';

class Rupiah {
  static final _formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String format(num number) {
    return _formatter.format(number);
  }

  static String withoutSymbol(num number) {
    return NumberFormat.decimalPattern('id_ID').format(number);
  }
}
