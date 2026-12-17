import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agridigitale/core/app_localizations.dart';
import 'package:agridigitale/widgets/bandeau_mise_a_jour.dart';

const _canal = MethodChannel('agridigitale/mise_a_jour');

Future<void> _afficher(WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(
    key: UniqueKey(),
    localizationsDelegates: const [AppLocalizations.delegate],
    home: const Scaffold(bottomNavigationBar: BandeauMiseAJour()),
  ));
  await tester.pumpAndSettle();
}

Future<void> _evenement(WidgetTester tester, String etat, int recus) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    _canal.name,
    _canal.codec.encodeMethodCall(
        MethodCall('etat', {'etat': etat, 'recus': recus, 'total': 20000000})),
    (_) {},
  );
  await tester.pump();
}

void main() {
  late List<String> appels;
  Map<String, Object>? reponse;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appels = [];
    reponse = {'etat': 'disponible', 'recus': 0, 'total': 20000000};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_canal, (appel) async {
      appels.add(appel.method);
      return appel.method == 'verifier' ? reponse : true;
    });
  });

  testWidgets('caché quand l\'app est à jour', (tester) async {
    reponse = null;
    await _afficher(tester);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('télécharge, progresse, puis installe', (tester) async {
    await _afficher(tester);
    expect(find.text('20,0 Mo'), findsOneWidget);
    await tester.tap(find.text('Update'));
    await tester.pump();
    expect(appels.last, 'telecharger');

    await _evenement(tester, 'telechargement', 5000000);
    final barre = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(barre.value, 0.25);

    await _evenement(tester, 'telechargee', 20000000);
    await tester.tap(find.text('Restart'));
    await tester.pump();
    expect(appels.last, 'installer');
  });

  testWidgets('un échec repropose la mise à jour', (tester) async {
    await _afficher(tester);
    await _evenement(tester, 'echec', 0);
    await tester.pump();
    expect(find.text('Update'), findsOneWidget);
    expect(find.text('Update failed. Try again.'), findsOneWidget);
  });

  testWidgets('« plus tard » cache le bandeau 3 jours', (tester) async {
    await _afficher(tester);
    await tester.tap(find.text('Remind me later'));
    await tester.pumpAndSettle();
    expect(find.text('Update'), findsNothing);
    await _afficher(tester);
    expect(find.text('Update'), findsNothing);

    SharedPreferences.setMockInitialValues({
      'maj_rappel_apres': DateTime.now().millisecondsSinceEpoch - 1,
    });
    await _afficher(tester);
    expect(find.text('Update'), findsOneWidget);
  });
}
