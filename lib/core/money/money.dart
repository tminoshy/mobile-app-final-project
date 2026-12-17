class Currency {
  final String code, name;
  final int decimals;
  const Currency(this.code, this.name, {this.decimals = 2});
  static const supported = [
    Currency('VND', 'Việt Nam đồng', decimals: 0),
    Currency('USD', 'US Dollar'),
    Currency('EUR', 'Euro'),
    Currency('GBP', 'British Pound'),
    Currency('JPY', 'Japanese Yen', decimals: 0),
    Currency('KRW', 'South Korean Won', decimals: 0),
    Currency('SGD', 'Singapore Dollar'),
    Currency('AUD', 'Australian Dollar'),
    Currency('CAD', 'Canadian Dollar'),
    Currency('THB', 'Thai Baht'),
  ];
  static Currency of(String code) => supported.firstWhere(
    (c) => c.code == code,
    orElse: () => throw FormatException('Unsupported currency: $code'),
  );
}

// All stored amounts use hundredths of their currency, including VND.
// Keeping this scale preserves existing records and API decimal amounts.
final class Money {
  static int parse(
    String input, {
    bool allowZero = false,
    String currency = 'USD',
  }) {
    var text = input.trim().replaceAll(r'$', '');
    if (Currency.of(currency).decimals == 0 &&
        RegExp(r'^\d{1,3}([.,]\d{3})+$').hasMatch(text)) {
      text = text.replaceAll(RegExp(r'[.,]'), '');
    } else {
      text = text.replaceAll(',', '');
    }
    if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(text)) {
      throw const FormatException(
        'Enter an amount with at most two decimal places.',
      );
    }
    if (Currency.of(currency).decimals == 0 &&
        text.contains('.') &&
        int.parse(text.split('.').last) != 0) {
      throw FormatException('$currency amounts must be whole numbers.');
    }
    final parts = text.split('.');
    final cents =
        int.parse(parts[0]) * 100 +
        (parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0')));
    if (cents == 0 && !allowZero) {
      throw const FormatException('Amount must be greater than zero.');
    }
    return cents;
  }

  static int fromJson(Object? amount) =>
      amount == null ? 0 : (num.parse(amount.toString()) * 100).round();
  static String toJson(int cents) => input(cents);
  static String input(int cents, {String currency = 'USD'}) =>
      Currency.of(currency).decimals == 0
      ? '${cents ~/ 100}'
      : '${cents ~/ 100}.${(cents.abs() % 100).toString().padLeft(2, '0')}';
  static String format(
    int cents, {
    bool signed = false,
    String currency = 'USD',
  }) {
    final parts = input(cents.abs()).split('.');
    final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]},',
    );
    return '${cents < 0
        ? '−'
        : signed && cents > 0
        ? '+'
        : ''}${currency == 'USD' ? r'$' : ''}$whole${Currency.of(currency).decimals == 0 ? '' : '.${parts[1]}'}${currency == 'USD' ? '' : ' $currency'}';
  }
}

DateTime parseUtc(String value) => DateTime.parse(
  RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(value) ? value : '${value}Z',
).toUtc();
bool sameMonth(DateTime value, DateTime month) {
  final local = value.toLocal();
  return local.year == month.year && local.month == month.month;
}

String monthKey(DateTime month) =>
    '${month.year}-${month.month.toString().padLeft(2, '0')}';
