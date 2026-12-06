import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agridigitale/screens/home/article_detail_screen.dart';

void main() {
  testWidgets('TexteRicheAvecLiens affiche le lien cliquable et le bouton YouTube', (tester) async {
    String? urlOuverte;
    const lien = LienArticle(
      texte: "L'intégralité de la session1 dans cette vidéo",
      url: 'https://www.youtube.com/watch?v=a1wbxP45m28',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TexteRicheAvecLiens(
            texte: "L'enjeu est désormais de préserver les sols. L'intégralité de la session1 dans cette vidéo",
            liens: const [lien],
            styleBase: const TextStyle(fontSize: 16),
            isDark: false,
            onTapLien: (url) => urlOuverte = url,
          ),
        ),
      ),
    );

    // Vérifier que le bouton YouTube dédié est bien affiché
    expect(find.text('REGARDER SUR YOUTUBE'), findsOneWidget);
    expect(find.text("L'intégralité de la session1 dans cette vidéo"), findsOneWidget);

    // Taper sur le bouton YouTube
    await tester.tap(find.text('REGARDER SUR YOUTUBE'));
    await tester.pump();

    expect(urlOuverte, 'https://www.youtube.com/watch?v=a1wbxP45m28');
  });

  testWidgets('TexteRicheAvecLiens pour un lien web non-YouTube', (tester) async {
    String? urlOuverte;
    const lien = LienArticle(
      texte: 'Agrictoday',
      url: 'https://agrictoday.com.gh/four-rice-hubs',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TexteRicheAvecLiens(
            texte: 'Lire le rapport complet sur Agrictoday pour plus de détails.',
            liens: const [lien],
            styleBase: const TextStyle(fontSize: 16),
            isDark: false,
            onTapLien: (url) => urlOuverte = url,
          ),
        ),
      ),
    );

    // Pas de bouton YouTube pour un lien standard
    expect(find.text('REGARDER SUR YOUTUBE'), findsNothing);
    expect(lien.estYoutube, false);

    // Vérifier l'icône de lien externe
    expect(find.byIcon(Icons.open_in_new_rounded), findsOneWidget);

    // Taper sur l'icône de lien externe
    await tester.tap(find.byIcon(Icons.open_in_new_rounded));
    await tester.pump();
    expect(urlOuverte, 'https://agrictoday.com.gh/four-rice-hubs');

    // Vérifier également que le recognizer du TextSpan est bien configuré
    final textWidget = tester.widget<Text>(find.byType(Text));
    final span = textWidget.textSpan as TextSpan;
    final spansEnfants = span.children!;
    final spanLien = spansEnfants.firstWhere(
      (s) => s is TextSpan && s.text == 'Agrictoday',
    ) as TextSpan;
    expect(spanLien.recognizer, isA<TapGestureRecognizer>());
    urlOuverte = null;
    (spanLien.recognizer as TapGestureRecognizer).onTap!();
    expect(urlOuverte, 'https://agrictoday.com.gh/four-rice-hubs');
  });
}
