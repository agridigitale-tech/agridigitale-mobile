/// Minuscules sans accents : « Maïs » et « mais » se valent. La longueur du texte est conservée.
String sansAccents(String s) {
  const avec = 'àâäáãéèêëíìîïóòôöõúùûüçñ';
  const sans = 'aaaaaeeeeiiiiooooouuuucn';
  return s.toLowerCase().split('').map((c) {
    final i = avec.indexOf(c);
    return i < 0 ? c : sans[i];
  }).join();
}

/// Complète la saisie avec les mots des titres trouvés, les plus fréquents d'abord.
List<String> completer(String saisie, Iterable<String> titres, {int max = 5}) {
  final q = sansAccents(saisie.trim());
  if (q.length < 2) return [];
  final nb = <String, int>{};
  for (final titre in titres) {
    final t = titre.replaceAll('’', "'").toLowerCase();
    final simple = sansAccents(t);
    for (var i = simple.indexOf(q); i >= 0; i = simple.indexOf(q, i + 1)) {
      if (i > 0 && RegExp(r'[a-z0-9]').hasMatch(simple[i - 1])) continue; // milieu de mot
      var fin = i + q.length;
      while (fin < simple.length && RegExp(r'[a-z0-9-]').hasMatch(simple[fin])) {
        fin++;
      }
      if (fin > i + q.length) {
        final mot = t.substring(i, fin);
        nb[mot] = (nb[mot] ?? 0) + 1;
      }
    }
  }
  final tri = nb.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  return tri.take(max).map((e) => e.key).toList();
}
