import 'package:corrigeia/features/classes/roster.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the usual ways of writing a class list', () {
    expect(
      parseRoster('''
1. DIOP Awa
2) NDIAYE Mame Diarra
BA DIALLO Cheikh
Fall;Ousmane
Sow, Fatou

Gueye Ibrahima Khalil
seul
'''),
      [
        (lastName: 'DIOP', firstName: 'Awa'),
        (lastName: 'NDIAYE', firstName: 'Mame Diarra'),
        (lastName: 'BA DIALLO', firstName: 'Cheikh'),
        (lastName: 'Fall', firstName: 'Ousmane'),
        (lastName: 'Sow', firstName: 'Fatou'),
        (lastName: 'Gueye', firstName: 'Ibrahima Khalil'),
      ],
    );
  });

  test('a list all in capitals keeps a first name', () {
    expect(parseRoster('SARR AMINATA'), [
      (lastName: 'SARR', firstName: 'AMINATA'),
    ]);
  });
}
