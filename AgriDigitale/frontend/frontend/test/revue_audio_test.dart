import 'package:flutter_test/flutter_test.dart';
import 'package:agridigitale/screens/revues/revue_lecteur_screen.dart';

void main() {
  test('decouperPourAudio garde les phrases entières et respecte la limite', () {
    final texte = List.generate(200, (i) => 'Phrase numéro $i du magazine.').join(' ');
    final morceaux = decouperPourAudio(texte, taille: 300);
    expect(morceaux.every((m) => m.length <= 300), isTrue);
    expect(morceaux.join(' '), texte);
  });

  test('decouperPourAudio coupe une phrase trop longue', () {
    final morceaux = decouperPourAudio('a' * 650, taille: 300);
    expect(morceaux.map((m) => m.length), [300, 300, 50]);
  });

  test('decouperPourAudio ignore le vide', () {
    expect(decouperPourAudio('  \n\n '), isEmpty);
  });
}
