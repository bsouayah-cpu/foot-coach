import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tactical_board.dart';
import 'exercise_animation.dart';
import 'ai_coach.dart';
import 'ai_settings_dialog.dart';
import 'exercise_content.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FootCoachApp());
}

class Exercise {
  final String id, title, theme, category, objective, organization, rules, coaching, success, variants;
  final int players, minutes;

  Exercise({
    required this.id, required this.title, required this.theme, required this.category,
    required this.objective, required this.organization, required this.rules,
    required this.coaching, required this.success, required this.variants,
    required this.players, required this.minutes,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'theme': theme, 'category': category,
    'objective': objective, 'organization': organization, 'rules': rules,
    'coaching': coaching, 'success': success, 'variants': variants,
    'players': players, 'minutes': minutes,
  };

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
    id: j['id'], title: j['title'], theme: j['theme'], category: j['category'],
    objective: j['objective'], organization: j['organization'], rules: j['rules'],
    coaching: j['coaching'], success: j['success'], variants: j['variants'],
    players: j['players'], minutes: j['minutes'],
  );
}

class LocalStore {
  static const key = 'foot_coach_exercises_v1';

  static Future<List<Exercise>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Exercise.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<Exercise> exercises) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(exercises.map((e) => e.toJson()).toList()));
  }
}

class FootCoachApp extends StatelessWidget {
  const FootCoachApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF146B45);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'COACH GPT',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        scaffoldBackgroundColor: const Color(0xFFF5F7F5),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF5F7F5)),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  List<Exercise> exercises = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    final data = await LocalStore.load();
    if (mounted) setState(() { exercises = data; loading = false; });
  }

  Future<void> addExercise(Exercise exercise) async {
    final updated = [exercise, ...exercises];
    await LocalStore.save(updated);
    await refresh();
  }

  Future<void> deleteExercise(String id) async {
    final updated = exercises.where((e) => e.id != id).toList();
    await LocalStore.save(updated);
    await refresh();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(count: exercises.length, onCreate: () => setState(() => tab = 1)),
      GeneratorPage(onSave: addExercise),
      LibraryPage(exercises: exercises, onDelete: deleteExercise),
      const TacticalBoardPage(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('⚽ COACH GPT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
        actions: [
          IconButton(
            tooltip: 'Réglages de l’IA',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => showAiSettings(context),
          ),
        ],
      ),
      body: loading ? const Center(child: CircularProgressIndicator()) : pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Accueil'),
          NavigationDestination(icon: Icon(Icons.auto_awesome), label: 'Créer'),
          NavigationDestination(icon: Icon(Icons.folder_open), label: 'Bibliothèque'),
          NavigationDestination(icon: Icon(Icons.sports_soccer_outlined), label: 'Terrain'),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  final int count;
  final VoidCallback onCreate;
  const DashboardPage({super.key, required this.count, required this.onCreate});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF103D2B), Color(0xFF19734A)]),
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('L’ENTRAÎNEMENT\nCOMMENCE ICI.', style: TextStyle(color: Colors.white, fontSize: 27, height: 1.15, fontWeight: FontWeight.w900)),
          SizedBox(height: 10),
          Text('Prépare tes exercices. Construis tes séances. Fais progresser ton équipe.', style: TextStyle(color: Colors.white70)),
        ]),
      ),
      const SizedBox(height: 22),
      Text('Ton espace éducateur', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _StatCard(icon: Icons.sports_soccer, value: '$count', label: 'Exercices enregistrés')),
        const SizedBox(width: 12),
        const Expanded(child: _StatCard(icon: Icons.cloud_off, value: '100%', label: 'Données locales')),
      ]),
      const SizedBox(height: 20),
      FilledButton.icon(
        onPressed: onCreate,
        icon: const Icon(Icons.auto_awesome),
        label: const Padding(padding: EdgeInsets.all(14), child: Text('Créer un exercice')),
      ),
      const SizedBox(height: 12),
      const Card(child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(children: [
          Icon(Icons.lock_outline, color: Color(0xFF146B45)),
          SizedBox(width: 12),
          Expanded(child: Text('Sans compte. Tes exercices restent enregistrés sur cet appareil.')),
        ]),
      )),
    ],
  );
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value, label;
  const _StatCard({required this.icon, required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Card(child: Padding(
    padding: const EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: const Color(0xFF146B45)),
      const SizedBox(height: 8),
      Text(value, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
      Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
    ]),
  ));
}

class GeneratorPage extends StatefulWidget {
  final Future<void> Function(Exercise) onSave;
  const GeneratorPage({super.key, required this.onSave});
  @override
  State<GeneratorPage> createState() => _GeneratorPageState();
}

class _GeneratorPageState extends State<GeneratorPage> {
  final themes = ['Conservation du ballon', 'Sortie de balle sous pression', 'Pressing haut', 'Transitions offensives', 'Finition', 'Jeu entre les lignes', 'Défense en bloc'];
  final categories = ['U7', 'U9', 'U11', 'U13', 'U15', 'U17', 'U19', 'Seniors'];
  String theme = 'Conservation du ballon';
  String category = 'U15';
  int players = 12, minutes = 20;
  Exercise? result;
  bool useAi = false, hasKey = false, loadingAi = false;
  final notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAi();
    AiSettings.changes.addListener(_loadAi);
  }

  @override
  void dispose() {
    AiSettings.changes.removeListener(_loadAi);
    notes.dispose();
    super.dispose();
  }

  Future<void> _loadAi() async {
    final k = await AiSettings.apiKey();
    final on = await AiSettings.enabled();
    if (mounted) setState(() { hasKey = k != null && k.isNotEmpty; useAi = hasKey && on; });
  }

  Future<void> _generate() async {
    if (!useAi) {
      setState(() => result = generate());
      return;
    }
    setState(() { loadingAi = true; result = null; });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final key = await AiSettings.apiKey();
      final r = await AiCoach.generate(
        apiKey: key ?? '',
        model: await AiSettings.model(),
        theme: theme,
        category: category,
        players: players,
        minutes: minutes,
        notes: notes.text,
      );
      if (!mounted) return;
      setState(() => result = Exercise(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: r.title,
            theme: theme,
            category: category,
            players: players,
            minutes: minutes,
            objective: r.objective,
            organization: r.organization,
            rules: r.rules,
            coaching: r.coaching,
            success: r.success,
            variants: r.variants,
          ));
    } on AiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message), duration: const Duration(seconds: 6)));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Erreur inattendue. Réessaie ou utilise le générateur local.')));
    } finally {
      if (mounted) setState(() => loadingAi = false);
    }
  }

  Exercise generate() {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final c = contentFor(theme, players, category, minutes);
    return Exercise(
      id: id,
      title: '$theme — jeu dirigé',
      theme: theme,
      category: category,
      players: players,
      minutes: minutes,
      objective: c.objective,
      organization: c.organization,
      rules: c.rules,
      coaching: c.coaching,
      success: c.success,
      variants: c.variants,
    );
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    Text('Générateur d’exercices', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
    const SizedBox(height: 6),
    const Text('Configure ton exercice. Le moteur local crée une première proposition modifiable.'),
    const SizedBox(height: 18),
    DropdownButtonFormField<String>(
      value: theme, decoration: const InputDecoration(labelText: 'Thème', border: OutlineInputBorder()),
      items: themes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
      onChanged: (v) => setState(() { theme = v!; result = null; }),
    ),
    const SizedBox(height: 12),
    DropdownButtonFormField<String>(
      value: category, decoration: const InputDecoration(labelText: 'Catégorie', border: OutlineInputBorder()),
      items: categories.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
      onChanged: (v) => setState(() { category = v!; result = null; }),
    ),
    const SizedBox(height: 12),
    _NumberPicker(label: 'Nombre de joueurs', value: players, min: 4, max: 30, onChanged: (v) => setState(() { players = v; result = null; })),
    _NumberPicker(label: 'Durée (minutes)', value: minutes, min: 5, max: 45, onChanged: (v) => setState(() { minutes = v; result = null; })),
    const SizedBox(height: 14),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Générer avec l’IA'),
      subtitle: Text(hasKey ? 'Exercice sur mesure (internet requis). Désactivé : moteur local.' : 'Ajoute ta clé API dans ⚙ pour activer.'),
      value: useAi,
      onChanged: (v) async {
        if (!hasKey) { showAiSettings(context); return; }
        await AiSettings.setEnabled(v);
        setState(() => useAi = v);
      },
    ),
    if (useAi) ...[
      const SizedBox(height: 6),
      TextField(
        controller: notes,
        maxLines: 2,
        maxLength: 400,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Précisions (optionnel)',
          hintText: 'Ex : peu de ballons, terrain synthétique, joueurs débutants…',
          border: OutlineInputBorder(),
        ),
      ),
    ],
    const SizedBox(height: 8),
    FilledButton.icon(
      onPressed: loadingAi ? null : _generate,
      icon: loadingAi
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.auto_awesome),
      label: Padding(
        padding: const EdgeInsets.all(13),
        child: Text(loadingAi ? 'L’IA prépare ton exercice…' : useAi ? 'Générer avec l’IA' : 'Générer mon exercice'),
      ),
    ),
    if (result != null) ...[
      const SizedBox(height: 20),
      ExerciseCard(exercise: result!),
      const SizedBox(height: 12),
      FilledButton.tonalIcon(
        onPressed: () async { await widget.onSave(result!); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Exercice enregistré sur cet appareil.'))); },
        icon: const Icon(Icons.bookmark_add_outlined), label: const Text('Enregistrer dans ma bibliothèque'),
      ),
    ],
  ]);
}

class _NumberPicker extends StatelessWidget {
  final String label;
  final int value, min, max;
  final ValueChanged<int> onChanged;
  const _NumberPicker({required this.label, required this.value, required this.min, required this.max, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(children: [
      Expanded(child: Text(label)),
      IconButton(onPressed: value > min ? () => onChanged(value - 1) : null, icon: const Icon(Icons.remove_circle_outline)),
      Text('$value', style: const TextStyle(fontWeight: FontWeight.bold)),
      IconButton(onPressed: value < max ? () => onChanged(value + 1) : null, icon: const Icon(Icons.add_circle_outline)),
    ]),
  );
}

class ExerciseCard extends StatelessWidget {
  final Exercise exercise;
  const ExerciseCard({super.key, required this.exercise});

  Widget section(String title, String body) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF146B45))),
      const SizedBox(height: 4), Text(body),
    ]),
  );

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(exercise.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      ExerciseAnimation(theme: exercise.theme, players: exercise.players),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: [
        Chip(label: Text(exercise.category)),
        Chip(label: Text('${exercise.players} joueurs')),
        Chip(label: Text('${exercise.minutes} min')),
      ]),
      section('Objectif', exercise.objective),
      section('Organisation', exercise.organization),
      section('Consignes et règles', exercise.rules),
      section('Interventions pédagogiques', exercise.coaching),
      section('Critères de réussite', exercise.success),
      section('Variantes', exercise.variants),
      const SizedBox(height: 12),
      const Text('À adapter à l’âge, au niveau, à l’effectif et à la sécurité du groupe.', style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.black54)),
    ])),
  );
}

class LibraryPage extends StatelessWidget {
  final List<Exercise> exercises;
  final Future<void> Function(String) onDelete;
  const LibraryPage({super.key, required this.exercises, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    if (exercises.isEmpty) return const Center(child: Padding(
      padding: EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.folder_open, size: 54, color: Colors.black38),
        SizedBox(height: 12),
        Text('Ta bibliothèque est vide', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text('Les exercices que tu enregistres apparaîtront ici.', textAlign: TextAlign.center),
      ]),
    ));
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: exercises.length,
      itemBuilder: (context, index) {
        final e = exercises[index];
        return Card(child: ExpansionTile(
          title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('${e.category} • ${e.players} joueurs • ${e.minutes} min'),
          children: [
            Padding(padding: const EdgeInsets.all(12), child: ExerciseCard(exercise: e)),
            TextButton.icon(
              onPressed: () => onDelete(e.id),
              icon: const Icon(Icons.delete_outline), label: const Text('Supprimer'),
            ),
          ],
        ));
      },
    );
  }
}
