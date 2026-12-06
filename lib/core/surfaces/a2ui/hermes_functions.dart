/// The Hermes catalog's arithmetic: pure functions over two numbers, so a
/// surface can calculate from its own inputs with no request to the gateway
/// or the model.
///
/// Arguments follow the catalog document: a number is itself, a string that
/// reads as a number counts as that number, and anything else (missing, null,
/// text, a list) counts as 0. No call throws, and no result is NaN or
/// infinite: such a result is 0.
library;

import 'dart:math' as math;

/// The number [value] stands for, per the catalog's rule.
num hermesNumber(Object? value) {
  if (value is num) return value.isFinite ? value : 0;
  if (value is String) {
    final parsed = num.tryParse(value.trim());
    if (parsed != null && parsed.isFinite) return parsed;
  }
  return 0;
}

/// A finite result as it is, whole doubles as integers; anything else as 0.
num _result(num value) {
  if (!value.isFinite) return 0;
  if (value is double &&
      value == value.truncateToDouble() &&
      value.abs() < 9007199254740992) {
    return value.toInt();
  }
  return value;
}

num hermesAdd(Object? a, Object? b) =>
    _result(hermesNumber(a) + hermesNumber(b));

num hermesSubtract(Object? a, Object? b) =>
    _result(hermesNumber(a) - hermesNumber(b));

num hermesMultiply(Object? a, Object? b) =>
    _result(hermesNumber(a) * hermesNumber(b));

/// `a / b`, and 0 when `b` is 0.
num hermesDivide(Object? a, Object? b) {
  final divisor = hermesNumber(b);
  if (divisor == 0) return 0;
  return _result(hermesNumber(a) / divisor);
}

/// [value] rounded to [decimals] places (0 to 10, default 0), halves away
/// from zero: `(value * 10^decimals).round() / 10^decimals` on the double,
/// so 1.005 at two places is 1.0.
num hermesRound(Object? value, [Object? decimals]) {
  final places = hermesNumber(decimals).round().clamp(0, 10);
  final number = hermesNumber(value);
  final scale = math.pow(10, places);
  final scaled = number * scale;
  // Too large to scale: it has no fractional part to round anyway.
  if (!scaled.isFinite) return _result(number);
  return _result(scaled.roundToDouble() / scale);
}

num hermesMin(Object? a, Object? b) {
  final x = hermesNumber(a);
  final y = hermesNumber(b);
  return _result(x <= y ? x : y);
}

num hermesMax(Object? a, Object? b) {
  final x = hermesNumber(a);
  final y = hermesNumber(b);
  return _result(x >= y ? x : y);
}

/// [value] as a percentage of [total]: `value / total * 100`, and 0 when
/// [total] is 0.
num hermesPercent(Object? value, Object? total) {
  final whole = hermesNumber(total);
  if (whole == 0) return 0;
  return _result(hermesNumber(value) / whole * 100);
}

/// Each arithmetic function by its catalog name, taking the call's `args`.
final Map<String, num Function(Map<String, dynamic> args)> hermesArithmetic =
    Map.unmodifiable({
      'add': (args) => hermesAdd(args['a'], args['b']),
      'subtract': (args) => hermesSubtract(args['a'], args['b']),
      'multiply': (args) => hermesMultiply(args['a'], args['b']),
      'divide': (args) => hermesDivide(args['a'], args['b']),
      'round': (args) => hermesRound(args['value'], args['decimals']),
      'min': (args) => hermesMin(args['a'], args['b']),
      'max': (args) => hermesMax(args['a'], args['b']),
      'percent': (args) => hermesPercent(args['value'], args['total']),
    });
