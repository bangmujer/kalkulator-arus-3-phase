import 'dart:math' as math;

import '../models/calculation.dart';

class CalculatorService {
  const CalculatorService._();

  static CalculationResult? calculate({
    required double arusA,
    required double arusB,
    required double arusC,
    required FormulaType formulaType,
    DateTime? timestamp,
  }) {
    if (arusA <= 0 || arusB <= 0 || arusC <= 0) return null;

    final maxValue = math.max(arusA, math.max(arusB, arusC)).toDouble();
    final minValue = math.min(arusA, math.min(arusB, arusC)).toDouble();
    final total = arusA + arusB + arusC;
    final average = total / 3;
    final selisih = maxValue - minValue;
    final devA = (arusA - average).abs();
    final devB = (arusB - average).abs();
    final devC = (arusC - average).abs();
    final maxDev = math.max(devA, math.max(devB, devC)).toDouble();
    final hasil = formulaType == FormulaType.custom
        ? selisih / total
        : maxDev / average;

    return CalculationResult(
      arusA: arusA,
      arusB: arusB,
      arusC: arusC,
      max: maxValue,
      min: minValue,
      total: total,
      average: average,
      selisih: selisih,
      hasil: hasil,
      maxDev: maxDev,
      formulaType: formulaType,
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  static double neutralCurrent(double arusA, double arusB, double arusC) {
    final squared = arusA * arusA +
        arusB * arusB +
        arusC * arusC -
        arusA * arusB -
        arusB * arusC -
        arusC * arusA;
    return math.sqrt(math.max(0, squared));
  }
}
