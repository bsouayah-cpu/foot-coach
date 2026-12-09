import 'package:flutter/material.dart';
import 'ai_coach.dart';

/// Fenêtre de réglage de l'IA : l'éducateur colle sa propre clé API.
Future<void> showAiSettings(BuildContext context) async {
  final existing = await AiSettings.apiKey();
  final model = await AiSettings.model();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (_) => _AiSettingsDialog(hasKey: existing != null && existing.isNotEmpty, model: model),
  );
}

class _AiSettingsDialog extends StatefulWidget {
  const _AiSettingsDialog({required this.hasKey, required this.model});
  final bool hasKey;
  final String model;
  @override
  State<_AiSettingsDialog> createState() => _AiSettingsDialogState();
}

class _AiSettingsDialogState extends State<_AiSettingsDialog> {
  final keyCtrl = TextEditingController();
  bool hidden = true;

  @override
  void dispose() {
    keyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Réglages de l’IA'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.hasKey
                ? 'Une clé API est enregistrée sur cet appareil. Colle-en une nouvelle pour la remplacer.'
                : 'Pour générer des exercices avec l’IA, colle ta clé API Claude (créée sur console.anthropic.com).'),
            const SizedBox(height: 12),
            TextField(
              controller: keyCtrl,
              obscureText: hidden,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Clé API',
                hintText: 'sk-ant-…',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => hidden = !hidden),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Modèle : ${widget.model}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 10),
            const Text(
              'Confidentialité : la clé reste sur cet appareil, non chiffrée dans le stockage de l’application. '
              'Seuls le thème, la catégorie, le nombre de joueurs, la durée et tes précisions sont envoyés à Anthropic pour créer la fiche. '
              'L’usage de l’API est facturé sur ton compte. N’utilise pas une clé partagée.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ]),
        ),
        actions: [
          if (widget.hasKey)
            TextButton(
              onPressed: () async {
                await AiSettings.clearKey();
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Supprimer la clé'),
            ),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
          FilledButton(
            onPressed: () async {
              final k = keyCtrl.text.trim();
              if (k.isEmpty) return;
              await AiSettings.saveKey(k);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      );
}
