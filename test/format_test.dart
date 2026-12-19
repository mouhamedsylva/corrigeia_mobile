import 'package:corrigeia/core/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('points are written the French way', () {
    expect(formatPoints(16.5), '16,5');
    expect(formatPoints(20), '20');
    expect(formatPoints(0), '0');
    expect(formatPoints(0.25), '0,25');
    expect(formatPoints(null), '–');
  });

  test('points are read with a comma or a dot', () {
    expect(parsePoints(' 2,5 '), 2.5);
    expect(parsePoints('2.5'), 2.5);
    expect(parsePoints('deux'), isNull);
  });

  test('zero is singular in French', () {
    expect(plural(0, 'copie'), '0 copie');
    expect(plural(1, 'copie'), '1 copie');
    expect(plural(2, 'copie reçue', 'copies reçues'), '2 copies reçues');
  });
}
