import 'package:intl/intl.dart';

class RupiahFormatter {
  static String format(int number) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp',
      decimalDigits: 0,
    ).format(number);
  }
}