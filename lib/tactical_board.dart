import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Un élément du terrain (joueur, ballon, plot). Sa position dépend de l'étape.
class BoardToken {
  BoardToken(this.id, this.kind, {this.team = 'red'});
  final String id;
  final String kind; // player, ball, cone
  String team;

  Map<String, dynamic> toJson() => {'id': id, 'kind': kind, 'team': team};
  factory BoardToken.fromJson(Map<String, dynamic> j) =>
      BoardToken(j['id'], j['kind'], team: j['team'] ?? 'red');
}

class _Drawn {
  _Drawn(this.token, this.pos);
  final BoardToken token;
  final Offset pos; // normalisé 0..1
}

class _Arrow {
  _Arrow(this.from, this.to, this.color, this.kind);
  final Offset from, to; // normalisé 0..1
  final Color color;
  final String kind;
}

class TacticalBoardPage extends StatefulWidget {
  const TacticalBoardPage({super.key});
  @override
  State<TacticalBoardPage> createState() => _TacticalBoardPageState();
}

class _TacticalBoardPageState extends State<TacticalBoardPage>
    with SingleTickerProviderStateMixin {
  static const _storageKeyV1 = 'foot_coach_tactical_board_v1';
  static const _storageKeyV2 = 'foot_coach_tactical_board_v2';

  final List<BoardToken> tokens = [];
  // Une étape = position normalisée de chaque élément (clé = id).
  List<Map<String, Offset>> frames = [{}];
  int cur = 0;

  String selectedTool = 'select';
  String? selectedId;
  String movementType = 'course';
  final Map<String, String> movementTypes = {};

  late final AnimationController controller;
  bool playing = false;
  bool loop = true;
  double stepSeconds = 1.5;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(vsync: this)
      ..addListener(() {
        if (playing && mounted) setState(() {});
      })
      ..addStatusListener((status) {
        if (status != AnimationStatus.completed || !playing) return;
        if (loop) {
          controller.forward(from: 0);
        } else if (mounted) {
          setState(() { playing = false; cur = frames.length - 1; });
        }
      });
    _load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  // ---------- Persistance ----------

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw2 = prefs.getString(_storageKeyV2);
      if (raw2 != null) {
        final m = Map<String, dynamic>.from(jsonDecode(raw2) as Map);
        final toks = (m['tokens'] as List)
            .map((e) => BoardToken.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        final frs = (m['frames'] as List).map((f) {
          final fm = Map<String, dynamic>.from(f as Map);
          return fm.map((id, v) {
            final l = v as List;
            return MapEntry(id, Offset((l[0] as num).toDouble(), (l[1] as num).toDouble()));
          });
        }).toList();
        if (frs.isEmpty) return;
        if (!mounted) return;
        setState(() {
          tokens..clear()..addAll(toks);
          frames = frs;
          movementTypes
            ..clear()
            ..addAll(Map<String, String>.from(m['movementTypes'] ?? {}));
          cur = 0;
        });
        return;
      }
      // Migration de l'ancienne version (liste de jetons avec x, y).
      final raw1 = prefs.getString(_storageKeyV1);
      if (raw1 != null) {
        final list = (jsonDecode(raw1) as List)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final toks = list.map(BoardToken.fromJson).toList();
        final frame = <String, Offset>{
          for (final j in list)
            j['id'] as String: Offset((j['x'] as num).toDouble(), (j['y'] as num).toDouble())
        };
        if (!mounted) return;
        setState(() {
          tokens..clear()..addAll(toks);
          frames = [frame];
          cur = 0;
        });
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKeyV2,
      jsonEncode({
        'tokens': tokens.map((e) => e.toJson()).toList(),
        'frames': frames
            .map((f) => f.map((id, o) => MapEntry(id, [o.dx, o.dy])))
            .toList(),
        'movementTypes': movementTypes,
      }),
    );
  }

  // ---------- Scénarios enregistrés ----------

  static const _scenarioKey = 'coach_gpt_tactical_scenarios_v1';

  Future<List<Map<String, dynamic>>> _readScenarios() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scenarioKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveScenario() async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enregistrer le scénario'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Nom de l’exercice',
            hintText: 'Ex. Sortie de balle',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(context, nameController.text.trim()),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    nameController.dispose();
    if (name == null || name.isEmpty) return;
    final scenarios = await _readScenarios();
    scenarios.insert(0, {
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'name': name,
      'tokens': tokens.map((e) => e.toJson()).toList(),
      'frames': frames.map((f) =>
          f.map((id, p) => MapEntry(id, [p.dx, p.dy]))).toList(),
      'movementTypes': movementTypes,
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_scenarioKey, jsonEncode(scenarios));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Scénario « $name » enregistré.')),
      );
    }
  }

  Future<void> _chooseScenario() async {
    final scenarios = await _readScenarios();
    if (!mounted) return;
    if (scenarios.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun scénario enregistré pour le moment.')),
      );
      return;
    }
    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Mes scénarios', style: TextStyle(fontWeight: FontWeight.bold))),
            for (final scenario in scenarios)
              ListTile(
                leading: const Icon(Icons.sports_soccer),
                title: Text(scenario['name'] as String? ?? 'Exercice sans nom'),
                subtitle: Text('${(scenario['frames'] as List?)?.length ?? 1} étapes'),
                onTap: () => Navigator.pop(context, scenario),
              ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    try {
      final loadedTokens = (selected['tokens'] as List)
          .map((e) => BoardToken.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final loadedFrames = (selected['frames'] as List).map((frame) {
        final map = Map<String, dynamic>.from(frame as Map);
        return map.map((id, value) {
          final p = value as List;
          return MapEntry(id, Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()));
        });
      }).toList();
      if (loadedFrames.isEmpty) loadedFrames.add({});
      _stop();
      setState(() {
        tokens..clear()..addAll(loadedTokens);
        frames = loadedFrames;
        movementTypes
          ..clear()
          ..addAll(Map<String, String>.from(selected['movementTypes'] ?? {}));
        cur = 0;
        selectedId = null;
        selectedTool = 'select';
      });
      await _save();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de charger ce scénario.')),
        );
      }
    }
  }

  // ---------- Édition ----------

  Offset _norm(Offset local, Size size) => Offset(
        (local.dx / size.width).clamp(0.03, 0.97),
        (local.dy / size.height).clamp(0.03, 0.97),
      );

  void _addAt(String kind, Offset pos, {String team = 'red'}) {
    final token = BoardToken(DateTime.now().microsecondsSinceEpoch.toString(), kind, team: team);
    setState(() {
      tokens.add(token);
      for (final f in frames) {
        f[token.id] = pos; // présent dès la première étape, à la même place
      }
      selectedId = token.id;
      selectedTool = 'select';
    });
    _save();
  }

  void _removeSelected() {
    final id = selectedId;
    if (id == null) return;
    setState(() {
      tokens.removeWhere((t) => t.id == id);
      for (final f in frames) {
        f.remove(id);
      }
      selectedId = null;
    });
    _save();
  }

  void _clearAll() {
    _stop();
    setState(() {
      tokens.clear();
      frames = [{}];
      movementTypes.clear();
      cur = 0;
      selectedId = null;
    });
    _save();
  }

  BoardToken? _hit(Offset local, Size size) {
    final f = frames[cur];
    for (final token in tokens.reversed) {
      final n = f[token.id];
      if (n == null) continue;
      final p = Offset(n.dx * size.width, n.dy * size.height);
      if ((p - local).distance < (token.kind == 'zone' || token.kind == 'finish' ? 42 : token.kind == 'goal' ? 34 : 24)) return token;
    }
    return null;
  }

  void _tap(Offset local, Size size) {
    if (playing) return;
    final pos = _norm(local, size);
    if (selectedTool == 'red' || selectedTool == 'blue') {
      _addAt('player', pos, team: selectedTool);
    } else if (['ball', 'cone', 'zone', 'finish', 'goal'].contains(selectedTool)) {
      _addAt(selectedTool, pos);
    } else {
      setState(() => selectedId = _hit(local, size)?.id);
    }
  }

  // ---------- Étapes ----------

  void _addStep() {
    if (playing) return;
    setState(() {
      frames.insert(cur + 1, Map<String, Offset>.of(frames[cur]));
      cur += 1;
      selectedId = null;
    });
    _save();
  }

  void _deleteStep() {
    if (playing || frames.length <= 1) return;
    setState(() {
      frames.removeAt(cur);
      if (cur >= frames.length) cur = frames.length - 1;
      selectedId = null;
    });
    _save();
  }

  void _selectStep(int i) {
    if (playing) return;
    setState(() { cur = i; selectedId = null; });
  }

  // ---------- Lecture ----------

  void _play() {
    if (frames.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Ajoute au moins 2 étapes pour lancer l’animation.'),
      ));
      return;
    }
    controller.duration =
        Duration(milliseconds: (stepSeconds * 1000 * (frames.length - 1)).round());
    setState(() { playing = true; selectedId = null; selectedTool = 'select'; });
    controller.forward(from: 0);
  }

  void _stop() {
    if (!playing) return;
    controller.stop();
    setState(() { playing = false; cur = _playIndex(); });
  }

  int _playIndex() {
    if (frames.length < 2) return 0;
    final pos = controller.value * (frames.length - 1);
    return pos.round().clamp(0, frames.length - 1);
  }

  Map<String, Offset> _displayPositions() {
    if (!playing || frames.length < 2) return frames[cur];
    return _positionsAt(controller.value * (frames.length - 1));
  }

  /// Positions interpolées à la progression [pos] (0 .. nombre d'étapes - 1).
  Map<String, Offset> _positionsAt(double pos) {
    final i = pos.floor().clamp(0, frames.length - 2);
    final f = Curves.easeInOut.transform((pos - i).clamp(0.0, 1.0));
    final a = frames[i], b = frames[i + 1];
    return {
      for (final t in tokens)
        t.id: Offset.lerp(a[t.id] ?? const Offset(.5, .5), b[t.id] ?? const Offset(.5, .5), f)!
    };
  }

  // ---------- Export GIF ----------

  bool exporting = false;

  Future<ui.Image> _renderFrame(Map<String, Offset> positions, Size size) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final items = [
      for (final t in tokens)
        if (positions[t.id] != null) _Drawn(t, positions[t.id]!)
    ];
    _PitchPainter(items: items, selectedId: null, arrows: const []).paint(canvas, size);
    return recorder.endRecording().toImage(size.width.round(), size.height.round());
  }

  Future<void> _exportGif() async {
    if (exporting) return;
    if (frames.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Ajoute au moins 2 étapes pour exporter un GIF.'),
      ));
      return;
    }
    if (playing) _stop();
    setState(() { exporting = true; selectedId = null; });
    final messenger = ScaffoldMessenger.of(context);
    try {
      const size = Size(640, 400);
      const fps = 12.5; // 8 centièmes de seconde par image
      final count = math.max(2, (stepSeconds * (frames.length - 1) * fps).round());
      final encoder = img.GifEncoder(delay: 8, repeat: 0, samplingFactor: 10);
      for (var i = 0; i <= count; i++) {
        final pos = (i / count) * (frames.length - 1);
        final uiImage = await _renderFrame(_positionsAt(pos), size);
        final data = await uiImage.toByteData(format: ui.ImageByteFormat.rawRgba);
        uiImage.dispose();
        if (data == null) continue;
        final frame = img.Image.fromBytes(
          width: size.width.round(),
          height: size.height.round(),
          bytes: data.buffer,
          numChannels: 4,
        );
        // Pause plus longue sur la première et la dernière image.
        final hold = (i == 0) ? 60 : (i == count ? 100 : 8);
        encoder.addFrame(frame, duration: hold);
        await Future<void>.delayed(Duration.zero); // laisse l'interface respirer
      }
      final bytes = encoder.finish();
      if (bytes == null) throw Exception('encodage vide');

      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}${Platform.pathSeparator}FootCoach');
      await folder.create(recursive: true);
      final path = '${folder.path}${Platform.pathSeparator}seance_${DateTime.now().millisecondsSinceEpoch}.gif';
      await File(path).writeAsBytes(bytes, flush: true);

      if (Platform.isAndroid || Platform.isIOS) {
        await Share.shareXFiles([XFile(path, mimeType: 'image/gif')], text: 'Animation de séance — FOOT COACH');
      } else {
        messenger.showSnackBar(SnackBar(content: Text('GIF enregistré : $path'), duration: const Duration(seconds: 8)));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Export impossible : $e')));
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  List<_Arrow> _arrows() {
    // En édition : flèches de l'étape courante vers la suivante.
    if (playing || cur >= frames.length - 1) return const [];
    final a = frames[cur], b = frames[cur + 1];
    final out = <_Arrow>[];
    for (final t in tokens) {
      final p = a[t.id], q = b[t.id];
      if (p == null || q == null || (p - q).distance < 0.015) continue;
      final kind = movementTypes['$cur:${t.id}'] ?? (t.kind == 'ball' ? 'passe' : 'course');
      final color = kind == 'tir'
          ? const Color(0xFFFFD54F)
          : kind == 'passe'
              ? const Color(0xFF80DEEA)
              : t.team == 'blue'
                  ? const Color(0xFF9CC8FF)
                  : const Color(0xFFFFB3B3);
      out.add(_Arrow(p, q, color, kind));
    }
    return out;
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final shownStep = playing ? _playIndex() : cur;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Tableau tactique', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const Text('Place, déplace, puis anime ta séance étape par étape.', style: TextStyle(color: Colors.black54)),
          ])),
          IconButton(tooltip: 'Charger un scénario', onPressed: _chooseScenario, icon: const Icon(Icons.folder_open)),
          IconButton(tooltip: 'Enregistrer ce scénario', onPressed: _saveScenario, icon: const Icon(Icons.save_outlined)),
          IconButton(tooltip: 'Effacer le terrain', onPressed: _clearAll, icon: const Icon(Icons.delete_sweep_outlined)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Wrap(spacing: 7, runSpacing: 7, alignment: WrapAlignment.center, children: [
          _tool('select', 'Déplacer', Icons.pan_tool_alt),
          _tool('red', 'Rouge', Icons.circle, color: const Color(0xFFD84343)),
          _tool('blue', 'Bleu', Icons.circle, color: const Color(0xFF2878D0)),
          _tool('ball', 'Ballon', Icons.sports_soccer),
          _tool('cone', 'Plot', Icons.change_history, color: Colors.orange),
          _tool('zone', 'Zone', Icons.circle_outlined, color: const Color(0xFFB2DFDB)),
          _tool('finish', 'Zone de finition', Icons.crop_square, color: const Color(0xFFFFD54F)),
          _tool('goal', 'But', Icons.sports_soccer, color: Colors.white),
        ]),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          child: LayoutBuilder(builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            final positions = _displayPositions();
            final drawn = [
              for (final t in tokens)
                if (positions[t.id] != null) _Drawn(t, positions[t.id]!)
            ];
            return GestureDetector(
              onTapDown: (d) => _tap(d.localPosition, size),
              onPanStart: (d) {
                if (playing || selectedTool != 'select') return;
                setState(() => selectedId = _hit(d.localPosition, size)?.id);
              },
              onPanUpdate: (d) {
                if (playing || selectedTool != 'select' || selectedId == null) return;
                setState(() => frames[cur][selectedId!] = _norm(d.localPosition, size));
              },
              onPanEnd: (_) {
                if (!playing && selectedId != null && cur < frames.length - 1) {
                  movementTypes['$cur:$selectedId'] = movementType;
                }
                if (!playing) _save();
              },
              child: CustomPaint(
                size: Size.infinite,
                painter: _PitchPainter(items: drawn, selectedId: selectedId, arrows: _arrows()),
              ),
            );
          }),
        ),
      ),
      _movementLegend(),
      _stepBar(shownStep),
      _playBar(),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Row(children: [
          Expanded(child: Text(
            playing
                ? 'Lecture en cours…'
                : selectedId == null
                    ? 'Astuce : déplace les éléments, puis « + Étape » pour la suite du mouvement.'
                    : 'Élément sélectionné • déplace-le dans cette étape.',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          )),
          OutlinedButton.icon(
            onPressed: (selectedId == null || playing) ? null : _removeSelected,
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Supprimer'),
          ),
        ]),
      ),
    ]);
  }

  Widget _stepBar(int shownStep) => SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (var i = 0; i < frames.length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text('Étape ${i + 1}'),
                  selected: i == shownStep,
                  onSelected: (_) => _selectStep(i),
                  selectedColor: const Color(0xFF146B45),
                  labelStyle: TextStyle(color: i == shownStep ? Colors.white : Colors.black87),
                ),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Étape'),
              onPressed: playing ? null : _addStep,
            ),
          ],
        ),
      );

  Widget _movementLegend() => Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Type de trajectoire :', style: TextStyle(fontSize: 12)),
            ChoiceChip(
              label: const Text('Course'),
              selected: movementType == 'course',
              onSelected: playing ? null : (_) => setState(() => movementType = 'course'),
            ),
            ChoiceChip(
              label: const Text('Passe'),
              selected: movementType == 'passe',
              onSelected: playing ? null : (_) => setState(() => movementType = 'passe'),
            ),
            ChoiceChip(
              label: const Text('Tir'),
              selected: movementType == 'tir',
              onSelected: playing ? null : (_) => setState(() => movementType = 'tir'),
            ),
          ],
        ),
      );

  Widget _playBar() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Row(children: [
          FilledButton.icon(
            onPressed: playing ? _stop : _play,
            icon: Icon(playing ? Icons.pause : Icons.play_arrow),
            label: Text(playing ? 'Pause' : 'Lecture'),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: loop ? 'Boucle activée' : 'Boucle désactivée',
            onPressed: () => setState(() => loop = !loop),
            icon: Icon(Icons.repeat, color: loop ? const Color(0xFF146B45) : Colors.black38),
          ),
          PopupMenuButton<double>(
            tooltip: 'Vitesse',
            initialValue: stepSeconds,
            onSelected: (v) {
              final wasPlaying = playing;
              if (wasPlaying) controller.stop();
              setState(() { stepSeconds = v; playing = false; });
              if (wasPlaying) _play();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 2.5, child: Text('Lent')),
              PopupMenuItem(value: 1.5, child: Text('Normal')),
              PopupMenuItem(value: 0.8, child: Text('Rapide')),
            ],
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                const Icon(Icons.speed, size: 20),
                const SizedBox(width: 4),
                Text(stepSeconds >= 2.5 ? 'Lent' : stepSeconds <= 0.8 ? 'Rapide' : 'Normal'),
              ]),
            ),
          ),
          const Spacer(),
          exporting
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              : IconButton(
                  tooltip: 'Exporter en GIF',
                  onPressed: _exportGif,
                  icon: const Icon(Icons.gif_box_outlined),
                ),
          IconButton(
            tooltip: 'Supprimer cette étape',
            onPressed: (playing || frames.length <= 1) ? null : _deleteStep,
            icon: const Icon(Icons.remove_circle_outline),
          ),
        ]),
      );

  Widget _tool(String id, String label, IconData icon, {Color? color}) {
    final active = selectedTool == id;
    return ChoiceChip(
      selected: active,
      onSelected: (_) => setState(() { selectedTool = id; selectedId = null; }),
      avatar: Icon(icon, size: 17, color: color ?? (active ? Colors.white : const Color(0xFF146B45))),
      label: Text(label),
      selectedColor: const Color(0xFF146B45),
      labelStyle: TextStyle(color: active ? Colors.white : Colors.black87),
    );
  }
}

class _PitchPainter extends CustomPainter {
  _PitchPainter({required this.items, required this.selectedId, required this.arrows});
  final List<_Drawn> items;
  final String? selectedId;
  final List<_Arrow> arrows;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bg = Paint()..color = const Color(0xFF287A4C);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(14)), bg);

    final line = Paint()
      ..color = Colors.white.withOpacity(0.88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const inset = 12.0;
    final field = Rect.fromLTWH(inset, inset, size.width - 2 * inset, size.height - 2 * inset);
    canvas.drawRect(field, line);
    canvas.drawLine(Offset(size.width / 2, field.top), Offset(size.width / 2, field.bottom), line);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.shortestSide * 0.105, line);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 3, Paint()..color = Colors.white);
    final boxW = size.width * 0.17, boxH = size.height * 0.17;
    canvas.drawRect(Rect.fromCenter(center: Offset(size.width / 2, field.top), width: boxW, height: boxH), line);
    canvas.drawRect(Rect.fromCenter(center: Offset(size.width / 2, field.bottom), width: boxW, height: boxH), line);
    canvas.drawRect(Rect.fromCenter(center: Offset(size.width / 2, field.top), width: boxW * .52, height: boxH * .48), line);
    canvas.drawRect(Rect.fromCenter(center: Offset(size.width / 2, field.bottom), width: boxW * .52, height: boxH * .48), line);

    // Flèches de l'étape courante vers la suivante.
    for (final a in arrows) {
      _arrow(canvas, Offset(a.from.dx * size.width, a.from.dy * size.height),
          Offset(a.to.dx * size.width, a.to.dy * size.height), a.color, a.kind);
    }

    for (final it in items) {
      final t = it.token;
      final p = Offset(it.pos.dx * size.width, it.pos.dy * size.height);
      if (t.kind == 'zone') {
        final zone = Rect.fromCenter(center: p, width: size.width * .19, height: size.height * .22);
        canvas.drawOval(zone, Paint()..color = const Color(0xFF80CBC4).withOpacity(.22));
        canvas.drawOval(zone, Paint()..color = const Color(0xFFB2DFDB)..style = PaintingStyle.stroke..strokeWidth = 2);
        _text(canvas, 'ZONE', Offset(zone.left + 5, zone.top + 5), 10, Colors.white);
      } else if (t.kind == 'finish') {
        final area = Rect.fromCenter(center: p, width: size.width * .24, height: size.height * .20);
        canvas.drawRect(area, Paint()..color = const Color(0xFFFFD54F).withOpacity(.22));
        canvas.drawRect(area, Paint()..color = const Color(0xFFFFD54F)..style = PaintingStyle.stroke..strokeWidth = 2);
        _text(canvas, 'FINITION', Offset(area.left + 5, area.top + 5), 10, Colors.white);
      } else if (t.kind == 'goal') {
        final goal = Rect.fromCenter(center: p, width: size.width * .14, height: 22);
        canvas.drawRect(goal, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 4);
        canvas.drawLine(goal.topLeft, goal.bottomRight, Paint()..color = Colors.white.withOpacity(.45)..strokeWidth = 1);
        canvas.drawLine(goal.topRight, goal.bottomLeft, Paint()..color = Colors.white.withOpacity(.45)..strokeWidth = 1);
      }
      if (t.id == selectedId) {
        canvas.drawCircle(p, 18, Paint()..color = Colors.white.withOpacity(.35));
      }
      if (t.kind == 'player') {
        final color = t.team == 'blue' ? const Color(0xFF2479D2) : const Color(0xFFD83E43);
        canvas.drawCircle(p, 13, Paint()..color = color);
        canvas.drawCircle(p, 13, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.5);
      } else if (t.kind == 'ball') {
        canvas.drawCircle(p, 9, Paint()..color = Colors.white);
        canvas.drawCircle(p, 9, Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 1);
        _text(canvas, '⚽', p - const Offset(8, 8), 15, Colors.black);
      } else {
        final path = Path()..moveTo(p.dx, p.dy - 13)..lineTo(p.dx - 11, p.dy + 10)..lineTo(p.dx + 11, p.dy + 10)..close();
        canvas.drawPath(path, Paint()..color = Colors.orange);
        canvas.drawPath(path, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1);
      }
    }
  }

  void _arrow(Canvas canvas, Offset from, Offset to, Color color, String kind) {
    final d = to - from;
    final len = d.distance;
    if (len < 1) return;
    final dir = d / len;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    // Course : pointillés ; passe : tirets longs ; tir : trait continu.
    var s = 14.0;
    final end = math.max(s, len - 14);
    if (kind == 'tir') {
      canvas.drawLine(from + dir * s, from + dir * end, paint..strokeWidth = 3.5);
    } else {
      final dash = kind == 'passe' ? 16.0 : 5.0;
      final gap = kind == 'passe' ? 5.0 : 6.0;
      while (s < end) {
        final e = math.min(s + dash, end);
        canvas.drawLine(from + dir * s, from + dir * e, paint);
        s += dash + gap;
      }
    }
    // Pointe de flèche.
    final tip = to - dir * 14;
    final n = Offset(-dir.dy, dir.dx);
    final head = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((tip - dir * 10 + n * 6).dx, (tip - dir * 10 + n * 6).dy)
      ..lineTo((tip - dir * 10 - n * 6).dx, (tip - dir * 10 - n * 6).dy)
      ..close();
    canvas.drawPath(head, Paint()..color = color);
    final tag = kind == 'tir' ? 'TIR' : kind == 'passe' ? 'PASSE' : 'COURSE';
    final mid = Offset((from.dx + to.dx) / 2, (from.dy + to.dy) / 2);
    final tp = TextPainter(
      text: TextSpan(text: tag, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, mid + const Offset(4, -14));
  }

  void _text(Canvas canvas, String text, Offset offset, double size, Color color) {
    final tp = TextPainter(text: TextSpan(text: text, style: TextStyle(fontSize: size, color: color)), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _PitchPainter oldDelegate) => true;
}
