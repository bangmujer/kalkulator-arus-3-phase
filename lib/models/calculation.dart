enum FormulaType { custom, nema }

extension FormulaTypeJson on FormulaType {
  String get value => this == FormulaType.custom ? 'CUSTOM' : 'NEMA';

  static FormulaType fromValue(String? value) {
    return value == 'NEMA' ? FormulaType.nema : FormulaType.custom;
  }
}

class CalculationResult {
  const CalculationResult({
    required this.arusA,
    required this.arusB,
    required this.arusC,
    required this.max,
    required this.min,
    required this.total,
    required this.average,
    required this.selisih,
    required this.hasil,
    required this.maxDev,
    required this.formulaType,
    required this.timestamp,
  });

  final double arusA;
  final double arusB;
  final double arusC;
  final double max;
  final double min;
  final double total;
  final double average;
  final double selisih;
  final double hasil;
  final double maxDev;
  final FormulaType formulaType;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'arusA': arusA,
        'arusB': arusB,
        'arusC': arusC,
        'max': max,
        'min': min,
        'total': total,
        'average': average,
        'selisih': selisih,
        'hasil': hasil,
        'maxDev': maxDev,
        'formulaType': formulaType.value,
        'timestamp': timestamp.toIso8601String(),
      };

  factory CalculationResult.fromJson(Map<String, dynamic> json) {
    double n(String key) => (json[key] as num?)?.toDouble() ?? 0;
    return CalculationResult(
      arusA: n('arusA'),
      arusB: n('arusB'),
      arusC: n('arusC'),
      max: n('max'),
      min: n('min'),
      total: n('total'),
      average: n('average'),
      selisih: n('selisih'),
      hasil: n('hasil'),
      maxDev: n('maxDev'),
      formulaType: FormulaTypeJson.fromValue(json['formulaType'] as String?),
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.label,
    required this.result,
    required this.timestamp,
  });

  final String id;
  final String label;
  final CalculationResult result;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'result': result.toJson(),
        'timestamp': timestamp.millisecondsSinceEpoch,
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      id: json['id'] as String? ?? '',
      label: json['label'] as String? ?? 'Tanpa Label',
      result: CalculationResult.fromJson(
        Map<String, dynamic>.from(json['result'] as Map? ?? const {}),
      ),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (json['timestamp'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }
}

class Preset {
  const Preset({
    required this.name,
    required this.arusA,
    required this.arusB,
    required this.arusC,
    required this.description,
  });

  final String name;
  final double arusA;
  final double arusB;
  final double arusC;
  final String description;
}
