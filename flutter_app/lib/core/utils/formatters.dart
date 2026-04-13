import 'package:intl/intl.dart';

String formatMoney(num amount, {String symbol = '₱'}) {
  final f = NumberFormat.currency(symbol: symbol, decimalDigits: 2);
  return f.format(amount);
}
