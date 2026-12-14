// Carte d'accueil « Nouvelle revue » : visible seulement tant qu'une revue
// publiée n'a pas encore été vue (même détection que la pastille de l'onglet).
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/app_localizations.dart';
import '../core/design/app_colors.dart';
import '../services/revue_service.dart';

class RevueNouvelleCard extends StatelessWidget {
  final VoidCallback onOuvrir;
  const RevueNouvelleCard({super.key, required this.onOuvrir});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ValueListenableBuilder<Revue?>(
      valueListenable: RevueService.nouveaute,
      builder: (context, revue, _) {
        if (revue == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Material(
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onOuvrir,
              child: Ink(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.vertFonce, AppColors.vertPrimaire]),
                ),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        width: 58,
                        height: 80,
                        child: revue.couverture == null
                            ? const ColoredBox(
                                color: Colors.white24,
                                child: Icon(Icons.menu_book_rounded, color: Colors.white),
                              )
                            : CachedNetworkImage(imageUrl: revue.couverture!, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              l.t('revue_nouvelle'),
                              style: const TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.texteFort),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            revue.titre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 6),
                          Row(children: [
                            Text(l.t('revue_lire'),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                          ]),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
