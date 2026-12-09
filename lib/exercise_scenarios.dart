import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Scénario animé d'un exercice : une suite d'étapes (positions de chaque
/// joueur) et le porteur du ballon à chaque étape.
class ExerciseScenario {
  ExerciseScenario({
    required this.frames,
    required this.holders,
    required this.captions,
    required this.blue,
    required this.red,
  });
  final List<Map<String, Offset>> frames;
  final List<String> holders; // 'b0', 'r1' ou 'goal'
  final List<String> captions;
  final int blue, red;
}

const goalPoint = Offset(.985, .5);
const maxPerTeam = 8;

List<Offset> _line(int n, double x, double y0, double y1) {
  if (n <= 0) return [];
  if (n == 1) return [Offset(x, (y0 + y1) / 2)];
  return [for (var i = 0; i < n; i++) Offset(x, y0 + (y1 - y0) * i / (n - 1))];
}

Offset _c(Offset o) => Offset(o.dx.clamp(.04, .96), o.dy.clamp(.08, .92));

Map<String, Offset> _frame(List<Offset> b, List<Offset> r) => {
      for (var i = 0; i < b.length; i++) 'b$i': _c(b[i]),
      for (var i = 0; i < r.length; i++) 'r$i': _c(r[i]),
    };

/// Construit le scénario correspondant au thème et au nombre de joueurs.
ExerciseScenario buildScenario(String theme, int players) {
  final b = math.min(maxPerTeam, (players + 1) ~/ 2);
  final r = math.min(maxPerTeam, math.max(1, players - (players + 1) ~/ 2));
  switch (theme) {
    case 'Sortie de balle sous pression':
      return _sortie(b, r);
    case 'Pressing haut':
      return _pressing(b, r);
    case 'Transitions offensives':
      return _transition(b, r);
    case 'Finition':
      return _finition(b, r);
    case 'Jeu entre les lignes':
      return _entreLesLignes(b, r);
    case 'Défense en bloc':
      return _bloc(b, r);
    default:
      return _conservation(b, r);
  }
}

// ---------------------------------------------------------------------------

ExerciseScenario _conservation(int b, int r) {
  const c = Offset(.5, .5);
  final order = [for (var i = 0; i < b; i++) i.isEven ? i ~/ 2 : b - 1 - i ~/ 2];
  final base = [
    for (var i = 0; i < b; i++)
      Offset(.5 + .3 * math.cos(2 * math.pi * i / b - math.pi / 2),
          .5 + .33 * math.sin(2 * math.pi * i / b - math.pi / 2))
  ];
  final ring = [
    for (var j = 0; j < r; j++)
      Offset(.08 * math.cos(2 * math.pi * j / r), .1 * math.sin(2 * math.pi * j / r))
  ];
  final frames = <Map<String, Offset>>[];
  final holders = <String>[];
  for (var s = 0; s < 5; s++) {
    final h = order[s % b];
    final blue = [
      for (var i = 0; i < b; i++)
        base[i] + Offset(.03 * math.cos(i + s * 1.4), .04 * math.sin(i * 1.7 + s * 1.4))
    ];
    final hp = blue[h];
    final red = [for (var j = 0; j < r; j++) c + ring[j] + (hp - c) * .35];
    frames.add(_frame(blue, red));
    holders.add('b$h');
  }
  return ExerciseScenario(
    frames: frames,
    holders: holders,
    blue: b,
    red: r,
    captions: const [
      'Les joueurs extérieurs s’écartent pour créer des angles de passe.',
      'Passe au joueur démarqué, les défenseurs se déplacent vers le ballon.',
      'Le porteur est suivi : un partenaire se propose de l’autre côté.',
      'Changement de côté pour fuir la pression.',
      'Le ballon circule sans être perdu : on enchaîne les passes.',
    ],
  );
}

ExerciseScenario _sortie(int b, int r) {
  final rest = b - 1;
  final f = rest >= 3 ? 1 : 0;
  final d = math.max(1, ((rest - f) / 2).ceil());
  final m = math.max(0, rest - f - d);
  final midId = m > 0 ? d + 1 : b - 1;
  const pressX = [.30, .35, .40, .44, .48];
  const backX = [.48, .50, .52, .54, .58];
  const midX = [.42, .42, .36, .38, .50];
  const fwdX = [.60, .60, .62, .66, .74];
  final holders = ['b0', 'b1', 'b1', 'b$midId', 'b${b - 1}'];
  final frames = <Map<String, Offset>>[];
  for (var s = 0; s < 5; s++) {
    final blue = <Offset>[
      const Offset(.07, .5),
      ..._line(d, .2, .2, .8),
      ..._line(m, midX[s], .2, .8),
      if (f == 1) Offset(fwdX[s], .5),
    ];
    final hp = blue[int.parse(holders[s].substring(1))];
    final rf = (r + 1) ~/ 2;
    final red = <Offset>[
      for (final o in _line(rf, pressX[s], .25, .75)) Offset.lerp(o, Offset(o.dx, hp.dy), .35)!,
      ..._line(r - rf, backX[s], .2, .8),
    ];
    frames.add(_frame(blue, red));
  }
  return ExerciseScenario(
    frames: frames,
    holders: holders,
    blue: b,
    red: r,
    captions: const [
      'Le gardien relance : les adversaires se placent pour presser.',
      'Passe au défenseur, le pressing se déclenche vers le porteur.',
      'Sous pression, le porteur cherche une solution courte.',
      'Un milieu vient chercher le ballon entre les lignes adverses.',
      'Le pressing est éliminé : passe vers l’avant.',
    ],
  );
}

ExerciseScenario _pressing(int b, int r) {
  final bf = (b + 1) ~/ 2;
  const fx = [.52, .62, .72, .80, .84];
  const k = [0.0, .3, .5, .5, .2];
  final rIdx = math.min(1, r - 1);
  final holders = ['r0', 'r$rIdx', 'r$rIdx', 'b0', 'goal'];
  final frames = <Map<String, Offset>>[];
  for (var s = 0; s < 5; s++) {
    final red = <Offset>[
      const Offset(.93, .5),
      ..._line(r - 1, .82, .15, .85),
    ];
    final ballY = s < 3 ? red[int.parse(holders[s].substring(1))].dy : .5;
    List<Offset> squeeze(List<Offset> l) =>
        [for (final o in l) Offset(o.dx, o.dy + (ballY - o.dy) * k[s])];
    final blue = <Offset>[
      ...squeeze(_line(bf, fx[s], .2, .8)),
      ...squeeze(_line(b - bf, fx[s] - .14, .2, .8)),
    ];
    if (s >= 3) {
      blue[0] = red[rIdx] + Offset(-.04 + (s == 4 ? .06 : 0), 0);
    }
    frames.add(_frame(blue, red));
  }
  return ExerciseScenario(
    frames: frames,
    holders: holders,
    blue: b,
    red: r,
    captions: const [
      'L’équipe en pressing se place compacte, en bloc haut.',
      'Déclencheur : passe au défenseur, tout le bloc monte ensemble.',
      'On ferme les lignes de passe et on oriente vers un côté.',
      'Ballon récupéré dans le camp adverse.',
      'Finition rapide vers le but.',
    ],
  );
}

ExerciseScenario _transition(int b, int r) {
  final holders = [
    'b0',
    'b${math.min(1, b - 1)}',
    'b${math.min(2, b - 1)}',
    'b${math.min(3, b - 1)}',
    'goal'
  ];
  const redX = [.55, .62, .70, .78, .84];
  final frames = <Map<String, Offset>>[];
  for (var s = 0; s < 5; s++) {
    final lanes = _line(b, 0, .15, .85);
    final blue = [
      for (var i = 0; i < b; i++)
        Offset(.28 + (s / 4) * (.52 + .02 * i) + (i % 3) * .02, lanes[i].dy)
    ];
    final red = _line(r, redX[s], .15, .85);
    frames.add(_frame(blue, red));
  }
  return ExerciseScenario(
    frames: frames,
    holders: holders,
    blue: b,
    red: r,
    captions: const [
      'Récupération du ballon : transition immédiate vers l’avant.',
      'Première passe vers l’avant, les partenaires démarrent.',
      'Jeu en profondeur : on attaque avant le retour adverse.',
      'Supériorité numérique : dernier appel dans la surface.',
      'Frappe rapide : finir l’action en quelques secondes.',
    ],
  );
}

ExerciseScenario _finition(int b, int r) {
  const pool = [
    Offset(.52, .5), Offset(.66, .12), Offset(.72, .88), Offset(.78, .5),
    Offset(.70, .30), Offset(.70, .70), Offset(.60, .5), Offset(.55, .25),
  ];
  final shooter = math.min(3, b - 1);
  final holders = ['b0', 'b1', 'b$shooter', 'b$shooter', 'goal'];
  const side = [0.0, -.07, -.03, 0.0, 0.0]; // déplacement du bloc vers le ballon
  final frames = <Map<String, Offset>>[];
  for (var s = 0; s < 5; s++) {
    final blue = [for (var i = 0; i < b; i++) pool[i]];
    if (s == 1) blue[1] = const Offset(.82, .10);
    if (s >= 2) blue[1] = const Offset(.84, .12);
    if (s == 0) blue[0] = const Offset(.50, .50);
    if (s >= 1) blue[0] = const Offset(.60, .45);
    if (s >= 2) blue[shooter] = const Offset(.88, .46);
    if (s == 4) blue[shooter] = const Offset(.90, .50);
    final goalie = Offset(.96, s == 3 ? .40 : .5 + side[s] * .5);
    final red = <Offset>[
      goalie,
      for (final o in _line(r - 1, .84, .25, .75)) Offset(o.dx, o.dy + side[s]),
    ];
    frames.add(_frame(blue, red));
  }
  return ExerciseScenario(
    frames: frames,
    holders: holders,
    blue: b,
    red: r,
    captions: const [
      'Départ de l’action au centre, les attaquants se placent.',
      'Passe dans l’espace côté : écarter la défense.',
      'Centre en retrait ou à ras de terre.',
      'L’attaquant arrive lancé et frappe.',
      'But ! Chacun récupère un ballon et on recommence.',
    ],
  );
}

ExerciseScenario _entreLesLignes(int b, int r) {
  final rf = (r + 1) ~/ 2;
  final between = b - 1;
  final second = math.min(2, b - 1);
  final holders = ['b0', 'b1', 'b$second', 'b$between', 'b$between'];
  const bx = [.38, .38, .44, .535, .56]; // joueur entre les lignes
  const k = [0.0, .3, .4, .3, .3];
  final frames = <Map<String, Offset>>[];
  for (var s = 0; s < 5; s++) {
    final blue = <Offset>[
      const Offset(.10, .5),
      ..._line(b - 2, .24, .25, .75),
    ];
    blue.add(Offset(bx[s], s < 3 ? .5 : .46));
    final hp = blue[int.parse(holders[s].substring(1))];
    final shrink = s >= 3 ? .8 : 1.0;
    final red = <Offset>[
      for (final o in _line(rf, .45, .22, .78))
        Offset(o.dx, (o.dy - .5) * shrink + .5 + (hp.dy - .5) * k[s]),
      for (final o in _line(r - rf, .62, .18, .82))
        Offset(o.dx, (o.dy - .5) * shrink + .5 + (hp.dy - .5) * k[s]),
    ];
    frames.add(_frame(blue, red));
  }
  return ExerciseScenario(
    frames: frames,
    holders: holders,
    blue: b,
    red: r,
    captions: const [
      'Construction : l’adversaire est organisé en deux lignes.',
      'On attire l’adversaire d’un côté avec une passe latérale.',
      'Le bloc glisse : l’espace entre les lignes s’ouvre.',
      'Un joueur s’offre entre les lignes et reçoit orienté.',
      'Il se retourne : la défense est déséquilibrée.',
    ],
  );
}

ExerciseScenario _bloc(int b, int r) {
  final order = [for (var i = 0; i < 5; i++) i % r];
  final holders = [for (final i in order) 'r$i'];
  final bf = (b + 1) ~/ 2;
  final frames = <Map<String, Offset>>[];
  final redBase = _line(r, .62, .12, .88);
  for (var s = 0; s < 5; s++) {
    final red = [for (final o in redBase) Offset(o.dx + .015 * s, o.dy)];
    final by = red[order[s]].dy;
    final shift = (by - .5) * .6;
    List<Offset> blockLine(int n, double x) => [
          for (final o in _line(n, x, .3, .7)) Offset(o.dx, o.dy + shift)
        ];
    final blue = <Offset>[...blockLine(bf, .38), ...blockLine(b - bf, .26)];
    frames.add(_frame(blue, red));
  }
  return ExerciseScenario(
    frames: frames,
    holders: holders,
    blue: b,
    red: r,
    captions: const [
      'Bloc compact en deux lignes : on protège l’axe.',
      'Le ballon circule : tout le bloc coulisse du même côté.',
      'On reste proches les uns des autres, distances courtes.',
      'Changement de côté : le bloc se replace ensemble.',
      'L’adversaire ne trouve pas de passe vers l’avant.',
    ],
  );
}
