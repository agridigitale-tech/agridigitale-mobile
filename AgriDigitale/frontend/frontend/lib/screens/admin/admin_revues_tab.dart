// Admin : gérer les revues de l'onglet Revues (lien FlipHTML5 ou PDF).
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/design/app_colors.dart';
import '../../services/revue_service.dart';
import 'admin_widgets.dart';

const _messageErreur = messageErreurRevue;

class AdminRevuesTab extends StatefulWidget {
  const AdminRevuesTab({super.key});
  @override
  State<AdminRevuesTab> createState() => _AdminRevuesTabState();
}

class _AdminRevuesTabState extends State<AdminRevuesTab> {
  final _service = RevueService();
  List<Revue> _revues = [];
  bool _chargement = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final liste = await _service.listerAdmin();
      if (mounted) setState(() => _revues = liste);
    } catch (e) {
      if (mounted) setState(() => _erreur = _messageErreur(e));
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _ouvrirFormulaire([Revue? revue]) async {
    final modifie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _FormulaireRevue(revue: revue)),
    );
    if (modifie == true) _charger();
  }

  Future<void> _basculerActif(Revue r, bool actif) async {
    try {
      await _service.modifier(r.id, {'actif': actif});
      _charger();
    } catch (e) {
      _snack(_messageErreur(e));
    }
  }

  Future<void> _supprimer(Revue r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la revue ?'),
        content: Text('« ${r.titre} » ne sera plus visible dans l\'app.'
            '${r.estPdf ? ' Le PDF sera supprimé du serveur.' : ''}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer', style: TextStyle(color: AppColors.erreur)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.supprimer(r.id);
      _charger();
    } catch (e) {
      _snack(_messageErreur(e));
    }
  }

  void _snack(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.vertPrimaire,
        foregroundColor: Colors.white,
        onPressed: () => _ouvrirFormulaire(),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter une revue'),
      ),
      body: _chargement && _revues.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _erreur != null && _revues.isEmpty
              ? ListView(children: [
                  const SizedBox(height: 120),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(_erreur!, textAlign: TextAlign.center),
                  ),
                  Center(child: TextButton(onPressed: _charger, child: const Text('Réessayer'))),
                ])
              : RefreshIndicator(
                  onRefresh: _charger,
                  child: _revues.isEmpty
                      ? ListView(children: const [
                          SizedBox(height: 120),
                          Center(child: Text('Aucune revue. Ajoutez-en une avec le bouton +.')),
                        ])
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                          itemCount: _revues.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) => _ligne(_revues[i]),
                        ),
                ),
    );
  }

  Widget _ligne(Revue r) {
    return Card(
      child: ListTile(
        onTap: () => _ouvrirFormulaire(r),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: 44,
            height: 60,
            child: r.couverture == null
                ? Icon(r.estPdf ? Icons.picture_as_pdf_outlined : Icons.menu_book_outlined,
                    color: AppColors.vertPrimaire)
                : CachedNetworkImage(imageUrl: r.couverture!, fit: BoxFit.cover),
          ),
        ),
        title: Text(r.titre, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Row(children: [
          adminBadgeStatut(r.actif),
          const SizedBox(width: 8),
          Text(r.estPdf ? 'PDF' : 'Lien', style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 8),
          Text('Ordre ${r.ordre}', style: const TextStyle(fontSize: 12)),
        ]),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Switch(
            value: r.actif,
            activeThumbColor: AppColors.vertPrimaire,
            onChanged: (v) => _basculerActif(r, v),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.erreur),
            onPressed: () => _supprimer(r),
          ),
        ]),
      ),
    );
  }
}

// ── Formulaire création / modification ──
class _FormulaireRevue extends StatefulWidget {
  final Revue? revue;
  const _FormulaireRevue({this.revue});
  @override
  State<_FormulaireRevue> createState() => _FormulaireRevueState();
}

class _FormulaireRevueState extends State<_FormulaireRevue> {
  final _service = RevueService();
  final _cle = GlobalKey<FormState>();
  late final _titre = TextEditingController(text: widget.revue?.titre);
  late final _description = TextEditingController(text: widget.revue?.description);
  late final _lien = TextEditingController(text: widget.revue?.lien);
  late final _couverture = TextEditingController(text: widget.revue?.couverture);
  late final _ordre = TextEditingController(text: '${widget.revue?.ordre ?? 0}');
  late final _texteAudio = TextEditingController(text: widget.revue?.texteAudio);
  bool _notifier = true;
  late bool _estPdf = widget.revue?.estPdf ?? false;
  PlatformFile? _pdf;
  bool _envoi = false;
  double? _progression;

  bool get _modification => widget.revue != null;

  @override
  void dispose() {
    for (final c in [_titre, _description, _lien, _couverture, _ordre, _texteAudio]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validerUrl(String? v, {bool obligatoire = false}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return obligatoire ? 'Lien requis' : null;
    final u = Uri.tryParse(t);
    if (u == null || u.scheme != 'https' || u.host.isEmpty) return 'Lien https:// valide requis';
    return null;
  }

  Future<void> _choisirPdf() async {
    final res = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (res == null || res.files.single.path == null) return;
    final f = res.files.single;
    if (f.size > 50 * 1024 * 1024) {
      _snack('PDF trop lourd (50 Mo maximum)');
      return;
    }
    setState(() => _pdf = f);
  }

  Future<void> _enregistrer() async {
    if (!_cle.currentState!.validate()) return;
    if (!_modification && _estPdf && _pdf == null) {
      _snack('Choisissez un fichier PDF');
      return;
    }
    setState(() => _envoi = true);
    try {
      final ordre = int.tryParse(_ordre.text.trim()) ?? 0;
      if (_modification) {
        await _service.modifier(widget.revue!.id, {
          'titre': _titre.text.trim(),
          'description': _description.text.trim(),
          'ordre': ordre,
          'couverture': _couverture.text.trim(),
          'texteAudio': _texteAudio.text.trim(),
          if (!_estPdf) 'lien': _lien.text.trim(),
        });
      } else {
        await _service.creer(
          titre: _titre.text.trim(),
          description: _description.text.trim(),
          ordre: ordre,
          lien: _estPdf ? null : _lien.text.trim(),
          cheminPdf: _estPdf ? _pdf!.path : null,
          couverture: _couverture.text.trim(),
          texteAudio: _texteAudio.text.trim(),
          notifier: _notifier,
          progression: (p) {
            if (mounted) setState(() => _progression = p);
          },
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      _snack(_messageErreur(e));
    } finally {
      if (mounted) {
        setState(() {
          _envoi = false;
          _progression = null;
        });
      }
    }
  }

  void _snack(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_modification ? 'Modifier la revue' : 'Nouvelle revue'),
        backgroundColor: AppColors.vertPrimaire,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _cle,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titre,
              decoration: const InputDecoration(labelText: 'Titre *'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Titre requis' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Description (facultatif)'),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, icon: Icon(Icons.link), label: Text('Lien (FlipHTML5)')),
                ButtonSegment(value: true, icon: Icon(Icons.picture_as_pdf_outlined), label: Text('Fichier PDF')),
              ],
              selected: {_estPdf},
              // Le type ne change pas après création
              onSelectionChanged: _modification ? null : (s) => setState(() => _estPdf = s.first),
            ),
            const SizedBox(height: 12),
            if (!_estPdf)
              TextFormField(
                controller: _lien,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Lien de la revue *',
                  hintText: 'https://online.fliphtml5.com/…',
                ),
                validator: (v) => _validerUrl(v, obligatoire: true),
              )
            else if (_modification)
              const Text('Le PDF ne peut pas être remplacé : supprimez la revue et recréez-la.')
            else
              OutlinedButton.icon(
                onPressed: _envoi ? null : _choisirPdf,
                icon: const Icon(Icons.upload_file),
                label: Text(_pdf == null
                    ? 'Choisir un PDF (50 Mo max)'
                    : '${_pdf!.name} (${(_pdf!.size / 1024 / 1024).toStringAsFixed(1)} Mo)'),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _couverture,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Image de couverture (lien, facultatif)',
                helperText: _estPdf ? null : 'Vide : couverture FlipHTML5 récupérée automatiquement',
              ),
              validator: _validerUrl,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ordre,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Ordre d\'affichage',
                helperText: 'Plus petit = affiché en premier',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _texteAudio,
              minLines: 3,
              maxLines: 8,
              decoration: InputDecoration(
                labelText: 'Texte pour l\'écoute audio (facultatif)',
                helperText: _estPdf && !_modification
                    ? 'Vide : le texte du PDF est extrait automatiquement'
                    : 'Collez ici le texte de la revue pour activer le bouton 🎧',
                helperMaxLines: 2,
                alignLabelWithHint: true,
              ),
            ),
            if (!_modification)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _notifier,
                activeThumbColor: AppColors.vertPrimaire,
                onChanged: (v) => setState(() => _notifier = v),
                title: const Text('Notifier tous les utilisateurs'),
                subtitle: const Text('Envoie « 📖 Nouvelle revue disponible »'),
              ),
            const SizedBox(height: 24),
            if (_progression != null) ...[
              LinearProgressIndicator(value: _progression, color: AppColors.vertPrimaire),
              const SizedBox(height: 8),
              Text('Envoi du PDF : ${(_progression! * 100).round()} %'),
              const SizedBox(height: 12),
            ],
            ElevatedButton(
              onPressed: _envoi ? null : _enregistrer,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.vertPrimaire,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _envoi
                  ? const SizedBox(
                      height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(_modification ? 'Enregistrer' : 'Publier'),
            ),
          ],
        ),
      ),
    );
  }
}
