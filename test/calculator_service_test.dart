import 'package:flutter_test/flutter_test.dart';
import 'package:phasecalc/models/calculation.dart';
import 'package:phasecalc/services/calculator_service.dart';

void main() {
  group('CalculatorService', () {
    test('custom formula matches (max-min)/total', () {
      final result = CalculatorService.calculate(
        arusA: 288,
        arusB: 285,
        arusC: 278,
        formulaType: FormulaType.custom,
      );
      expect(result, isNotNull);
      expect(result!.hasil, closeTo(10 / 851, 1e-12));
    });

    test('NEMA formula uses max deviation / average', () {
      final result = CalculatorService.calculate(
        arusA: 120,
        arusB: 70,
        arusC: 155,
        formulaType: FormulaType.nema,
      );
      expect(result, isNotNull);
      final avg = 345 / 3;
      final maxDev = 45.0;
      expect(result!.average, avg);
      expect(result.maxDev, maxDev);
      expect(result.hasil, closeTo(maxDev / avg, 1e-12));
    });

    test('balanced phases have zero neutral current', () {
      expect(CalculatorService.neutralCurrent(100, 100, 100), closeTo(0, 1e-12));
    });

    test('non-positive phase returns null', () {
      expect(
        CalculatorService.calculate(
          arusA: 0,
          arusB: 100,
          arusC: 100,
          formulaType: FormulaType.custom,
        ),
        isNull,
      );
    });
  });
}
