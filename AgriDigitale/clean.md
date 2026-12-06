Voici les commandes à faire toi-même pour nettoyer en toute sécurité, par priorité :
──────
🟢 SAFE — Nettoyage immédiat sans risque (libère ~12 Go)

# 1. Vider le cache Gradle (sera reconstruit au prochain build)
rm -rf ~/.gradle/caches/
echo "Gradle caches supprimées"

# 2. Supprimer les vieux wrappers Gradle (garde le dernier)
ls ~/.gradle/wrapper/dists/
# Supprime uniquement les versions que tu n'utilises plus, ex:
# rm -rf ~/.gradle/wrapper/dists/gradle-7.6.1-all  (si tu utilises gradle 8+)

# 3. Vider le cache système général
rm -rf ~/.cache/thumbnails ~/.cache/mozilla ~/.cache/google-chrome ~/.cache/pip 2>/dev/null
echo "Caches système nettoyés"

# 4. Nettoyer apt
sudo apt clean && sudo apt autoremove -y
──────
🟡 MODÉRÉ — À faire si toujours trop plein

# 5. Nettoyer les caches VS Code (extensions, logs)
rm -rf ~/.config/Code/logs/ ~/.config/Code/CachedData/ ~/.config/Code/Cache/
echo "Cache VS Code nettoyé"

# 6. Nettoyer JetBrains (logs et caches IDE)
find ~/.local/share/JetBrains -name "*.log" -delete
find ~/.local/share/JetBrains -name "caches" -type d -exec rm -rf {} + 2>/dev/null
echo "JetBrains nettoyé"

# 7. Nettoyer Flutter pub cache (packages inutilisés)
flutter pub cache clean
──────
🔵 COMMANDES DE SURVEILLANCE (à réutiliser quand c'est plein)

# Voir l'espace dispo
df -h /

# Trouver les 20 plus gros répertoires dans ton home
du -sh ~/* ~/.gradle ~/.cache ~/.config ~/.local 2>/dev/null | sort -rh | head -20

# Trouver les fichiers > 500 Mo
find ~ -size +500M -type f 2>/dev/null | sort -k5 -rh

# Nettoyage Gradle express (à faire après chaque release)
rm -rf ~/.gradle/caches/ && echo "Gradle propre"
──────
│ ⚠ Important : Ne touche pas ~/.pub-cache si tu veux éviter de retélécharger tous les packages Flutter. Il se reconstruit mais ça prend du temps. Et ne supprime pas
│ ~/.gradle/wrapper/dists/gradle-8.x — c'est la version utilisée par ton projet agridigitale.

Le nettoyage Gradle seul (rm -rf ~/.gradle/caches/) devrait libérer ~7,8 Go immédiatement. 🚀