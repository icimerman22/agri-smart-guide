/// 15.0 -> "15", 5.80 -> "5,8"; s minFractionDigits: 1, 6.0 -> "6,0".
String formatDecimal(double value, {int minFractionDigits = 0}) {
  var text = value.toStringAsFixed(2);
  final dot = text.indexOf('.');
  final minLength = minFractionDigits == 0 ? dot : dot + 1 + minFractionDigits;
  while (text.length > minLength && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) {
    text = text.substring(0, text.length - 1);
  }
  return text.replaceAll('.', ',');
}
