import 'package:flutter/material.dart';
import 'exercise_scenarios.dart';

/// Visualisation animée de l'exercice : le scénario dépend du thème et du
/// nombre de joueurs de la fiche. Entièrement locale.
class ExerciseAnimation extends StatefulWidget {
  const ExerciseAnimation({super.key, required this.theme, required this.players});
  final String theme;
  final int players;
  @override
  State<ExerciseAnimation> createState() => _ExerciseAnimationState();
}

class _ExerciseAnimationState extends State<ExerciseAnimation> with SingleTickerProviderStateMixin {
  static const _stepMs = 1900;
  static const _holdSteps = .7; // pause en fin de boucle, en nombre d'étapes
  late final AnimationController controller;
  late ExerciseScenario scenario;
  bool playing = true;

  @override
  void initState() {
    super.initState();
    scenario = buildScenario(widget.theme, widget.players);
    controller = AnimationController(vsync: this, duration: _duration())..repeat();
  }

  Duration _duration() => Duration(
      milliseconds: ((scenario.frames.length - 1 + _holdSteps) * _stepMs).round());

  @override
  void didUpdateWidget(covariant ExerciseAnimation old) {
    super.didUpdateWidget(old);
    if (old.theme != widget.theme || old.players != widget.players) {
      scenario = buildScenario(widget.theme, widget.players);
      controller.duration = _duration();
      if (playing) controller.repeat();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      playing = !playing;
      if (playing) {
        controller.repeat();
      } else {
        controller.stop();
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: Text('Visualisation de la situation',
                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF146B45))),
          ),
          IconButton(
            tooltip: playing ? 'Pause' : 'Lecture',
            visualDensity: VisualDensity.compact,
            onPressed: _toggle,
            icon: Icon(playing ? Icons.pause_circle_outline : Icons.play_circle_outline),
          ),
        ]),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 1.65,
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) => CustomPaint(painter: _ScenePainter(scenario, controller.value)),
            ),
          ),
        ),
        const SizedBox(height: 6),
        AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final i = _stateAt(scenario, controller.value).frame;
            return Text(
              'Étape ${i + 1}/${scenario.frames.length} — ${scenario.captions[i]}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            );
          },
        ),
        const SizedBox(height: 3),
        Text(
          '${scenario.blue} bleus contre ${scenario.red} rouges (schéma limité à $maxPerTeam par équipe). '
          'Adaptez les distances et les déplacements à votre groupe.',
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
      ]);
}

class _SceneState {
  _SceneState(this.frame, this.pos, this.ball, this.from, this.to);
  final int frame;
  final Map<String, Offset> pos;
  final Offset ball;
  final Offset from, to; // trajectoire de la passe en cours
}

Offset _holderPos(Map<String, Offset> pos, String id) => id == 'goal' ? goalPoint : (pos[id] ?? const Offset(.5, .5));

_SceneState _stateAt(ExerciseScenario sc, double value) {
  final n = sc.frames.length;
  final total = n - 1 + _ExerciseAnimationState._holdSteps;
  final t = (value * total).clamp(0.0, (n - 1).toDouble());
  final i = t.floor().clamp(0, n - 2);
  final f = Curves.easeInOut.transform((t - i).clamp(0.0, 1.0));
  final a = sc.frames[i], b = sc.frames[i + 1];
  final pos = {for (final k in a.keys) k: Offset.lerp(a[k], b[k] ?? a[k], f)!};
  final from = _holderPos(pos, sc.holders[i]);
  final to = _holderPos(pos, sc.holders[i + 1]);
  final ball = Offset.lerp(from, to, f)!;
  final frame = (t - i) >= 1 ? i + 1 : i;
  return _SceneState(frame, pos, ball, from, to);
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.sc, this.value);
  final ExerciseScenario sc;
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..color = const Color(0xFF287A4C));
    final line = Paint()
      ..color = Colors.white.withOpacity(.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(bounds.deflate(9), line);
    canvas.drawLine(Offset(size.width / 2, 9), Offset(size.width / 2, size.height - 9), line);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.height * .16, line);
    // surfaces et buts
    for (final left in [true, false]) {
      final x = left ? 9.0 : size.width - 9;
      final w = size.width * .15 * (left ? 1 : -1);
      canvas.drawRect(Rect.fromPoints(Offset(x, size.height * .25), Offset(x + w, size.height * .75)), line);
      final gw = 7.0 * (left ? -1 : 1);
      canvas.drawRect(Rect.fromPoints(Offset(x, size.height * .43), Offset(x + gw, size.height * .57)),
          Paint()..color = Colors.white.withOpacity(.55));
    }

    final st = _stateAt(sc, value);

    // trajectoire de la passe en cours (pointillés)
    final p0 = Offset(st.from.dx * size.width, st.from.dy * size.height);
    final p1 = Offset(st.to.dx * size.width, st.to.dy * size.height);
    final d = p1 - p0;
    if (d.distance > 12) {
      final dir = d / d.distance;
      final dash = Paint()
        ..color = Colors.white.withOpacity(.65)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      var s = 8.0;
      while (s < d.distance - 8) {
        final e = s + 6 > d.distance - 8 ? d.distance - 8 : s + 6;
        canvas.drawLine(p0 + dir * s, p0 + dir * e, dash);
        s += 12;
      }
    }

    for (final en in st.pos.entries) {
      final isBlue = en.key.startsWith('b');
      final number = (int.parse(en.key.substring(1)) + 1).toString();
      final p = Offset(en.value.dx * size.width, en.value.dy * size.height);
      canvas.drawCircle(p, 10, Paint()..color = isBlue ? const Color(0xFF2479D2) : const Color(0xFFD83E43));
      canvas.drawCircle(p, 10, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1);
      final tp = TextPainter(
        text: TextSpan(text: number, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }

    final bp = Offset(st.ball.dx * size.width, st.ball.dy * size.height);
    canvas.drawCircle(bp, 6, Paint()..color = Colors.white);
    canvas.drawCircle(bp, 6, Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) => old.value != value || old.sc != sc;
}
