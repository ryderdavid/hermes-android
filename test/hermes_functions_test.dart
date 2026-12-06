import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/surfaces/a2ui/hermes_functions.dart';

void main() {
  test('add', () {
    expect(hermesAdd(2, 3), 5);
    expect(hermesAdd(2.5, 0.25), 2.75);
    expect(hermesAdd(-2, 2), 0);
    expect(hermesAdd('2', '3.5'), 5.5);
  });

  test('subtract', () {
    expect(hermesSubtract(10, 4), 6);
    expect(hermesSubtract(1, 2.5), -1.5);
  });

  test('multiply', () {
    expect(hermesMultiply(6, 7), 42);
    expect(hermesMultiply(1.5, 2), 3);
    expect(hermesMultiply(3, 0), 0);
  });

  test('divide', () {
    expect(hermesDivide(9, 3), 3);
    expect(hermesDivide(1, 4), 0.25);
    expect(hermesDivide(-9, 2), -4.5);
  });

  test('divide by zero is 0, not a crash or infinity', () {
    expect(hermesDivide(5, 0), 0);
    expect(hermesDivide(0, 0), 0);
    expect(hermesDivide(5, 0.0), 0);
    expect(hermesDivide(5, null), 0);
    expect(hermesDivide(5, 'zero'), 0);
  });

  test('round, halves away from zero', () {
    expect(hermesRound(2.5), 3);
    expect(hermesRound(-2.5), -3);
    expect(hermesRound(2.4), 2);
    expect(hermesRound(3.14159, 2), 3.14);
    expect(hermesRound(2.675, 1), 2.7);
    expect(hermesRound(1234.5678, 0), 1235);
    expect(hermesRound(7), 7);
  });

  test('round clamps decimals to 0..10', () {
    expect(hermesRound(1.23456, -3), 1);
    expect(hermesRound(1.5, 99), 1.5);
    expect(hermesRound(1.25, 'x'), 1);
  });

  test('min and max', () {
    expect(hermesMin(2, 3), 2);
    expect(hermesMin(-1, -5.5), -5.5);
    expect(hermesMax(2, 3), 3);
    expect(hermesMax(2.5, 2), 2.5);
  });

  test('percent', () {
    expect(hermesPercent(25, 200), 12.5);
    expect(hermesPercent(1, 4), 25);
    expect(hermesPercent(3, 3), 100);
  });

  test('percent of a zero total is 0', () {
    expect(hermesPercent(5, 0), 0);
    expect(hermesPercent(0, 0), 0);
  });

  test('whole results are integers, so they print without ".0"', () {
    expect(hermesAdd(1.5, 1.5), isA<int>());
    expect(hermesDivide(10, 4), isA<double>());
  });

  test('a numeric string counts as its number; anything else as 0', () {
    expect(hermesNumber('12'), 12);
    expect(hermesNumber(' 1.5 '), 1.5);
    expect(hermesNumber('-3'), -3);
    expect(hermesNumber(''), 0);
    expect(hermesNumber('abc'), 0);
    expect(hermesNumber(null), 0);
    expect(hermesNumber(true), 0);
    expect(hermesNumber(const [1]), 0);
    expect(hermesNumber(double.nan), 0);
    expect(hermesNumber(double.infinity), 0);
    expect(hermesNumber('Infinity'), 0);
  });

  test('no function throws or returns a non-finite number', () {
    const inputs = <Object?>[
      null,
      '',
      'x',
      0,
      -0.0,
      1e308,
      -1e308,
      double.nan,
      double.infinity,
      double.negativeInfinity,
      true,
      <String, Object?>{},
    ];
    for (final entry in hermesArithmetic.entries) {
      for (final a in inputs) {
        for (final b in inputs) {
          final result = entry.value({
            'a': a,
            'b': b,
            'value': a,
            'total': b,
            'decimals': b,
          });
          expect(result.isFinite, isTrue, reason: '${entry.key}($a, $b)');
        }
      }
      // Missing arguments too.
      expect(entry.value(const {}).isFinite, isTrue, reason: entry.key);
    }
  });

  test('the function table has the eight catalog names', () {
    expect(hermesArithmetic.keys.toSet(), {
      'add',
      'subtract',
      'multiply',
      'divide',
      'round',
      'min',
      'max',
      'percent',
    });
  });
}
