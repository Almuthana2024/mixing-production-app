import 'package:flutter_test/flutter_test.dart';
import 'package:mixing_production_app/core/utils.dart';
import 'package:mixing_production_app/data/model/mixing.dart';

void main() {
  group('MixingRecord preserves original 24 columns', () {
    test('column count and duplicate color columns', () {
      expect(MixingRecord.columnLabels.length, 24);
      expect(MixingRecord.columnLabels[22], 'اللون');
      expect(MixingRecord.columnLabels[23], 'اللون');
      final m = MixingRecord(id: 'x', color: 'أحمر', color2: 'ذهبي');
      final row = m.toRow();
      expect(row.length, 24);
      expect(row[22], 'أحمر');
      expect(row[23], 'ذهبي');
    });

    test('json round trip keeps both color fields', () {
      final m = MixingRecord(id: 'x', rnf: 'R1', color: 'أحمر', color2: 'أزرق');
      final restored = MixingRecord.fromJson(m.toJson());
      expect(restored.rnf, 'R1');
      expect(restored.color, 'أحمر');
      expect(restored.color2, 'أزرق');
    });
  });

  group('CSV export', () {
    test('escapes commas and quotes, keeps BOM', () {
      final csv = toCsv([
        ['a,b', 'x"y']
      ]);
      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv, contains('"a,b"'));
      expect(csv, contains('"x""y"'));
    });
  });
}
