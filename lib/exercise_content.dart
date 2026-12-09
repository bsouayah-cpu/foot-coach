/// Contenu pédagogique d'une fiche, cohérent avec le scénario animé du thème.
class ExerciseContent {
  const ExerciseContent(this.objective, this.organization, this.rules, this.coaching, this.success, this.variants);
  final String objective, organization, rules, coaching, success, variants;
}

String _size(int players) {
  if (players <= 8) return '30 x 20 m';
  if (players <= 14) return '40 x 30 m';
  if (players <= 20) return '50 x 35 m';
  return '60 x 40 m';
}

ExerciseContent contentFor(String theme, int players, String category, int minutes) {
  final a = (players + 1) ~/ 2;
  final b = players - a;
  final space = _size(players);
  final series = minutes >= 20 ? '3 séries de ${(minutes / 3).floor() - 1} min' : '2 séries de ${(minutes / 2).floor() - 1} min';
  const easier = 'Faciliter : agrandir l’espace, ajouter un joueur joker ou réduire la pression défensive.';
  switch (theme) {
    case 'Sortie de balle sous pression':
      return ExerciseContent(
        'Relancer proprement depuis le gardien malgré le pressing adverse, en utilisant les passes courtes et les joueurs libres entre les lignes.',
        'Terrain de $space avec un but ou une zone de relance. $a joueurs construisent depuis le gardien, $b joueurs pressent. $series, récupération active entre les séries.',
        'L’équipe qui construit doit franchir la ligne médiane avec le ballon contrôlé (3 points s’il y a une passe entre les lignes). Si le pressing récupère, il tente de marquer en moins de 6 secondes. Rotation des rôles à chaque série.',
        'Gardien : prendre l’information avant de jouer. Défenseurs : se placer en angle. Milieu : se proposer entre les lignes, corps orienté. Presseurs : déclencher ensemble sur la première passe.',
        'La relance traverse le pressing dans au moins la moitié des tentatives, avec des passes courtes et un bon placement du corps.',
        '$easier\nComplexifier : limiter à 2 touches, réduire le temps de relance ou ajouter un presseur.',
      );
    case 'Pressing haut':
      return ExerciseContent(
        'Déclencher le pressing collectivement, fermer les lignes de passe, orienter l’adversaire vers un côté et récupérer le ballon haut.',
        'Terrain de $space. $a joueurs pressent, $b joueurs relancent depuis leur gardien. Une zone de but à attaquer après la récupération. $series.',
        'Le pressing se déclenche sur la première passe vers un défenseur. Récupération dans la moitié adverse : tir immédiat (2 points). Si la relance passe le pressing, l’équipe qui relance marque 1 point.',
        'Monter ensemble, bloc compact. Fermer la passe intérieure, presser le porteur dans l’angle. Couvrir les lignes de passe plutôt que courir derrière le ballon. Communiquer : « je presse », « je couvre ».',
        'Le bloc reste compact, la récupération a lieu haut et l’action de finition est rapide.',
        '$easier\nComplexifier : ajouter un gardien et un attaquant supplémentaire chez l’équipe qui relance.',
      );
    case 'Transitions offensives':
      return ExerciseContent(
        'Attaquer vite après la récupération du ballon, avant que l’adversaire ne se replace.',
        'Terrain de $space avec un but. $a attaquants contre $b défenseurs qui se replacent. L’éducateur remet un ballon pour démarrer. $series.',
        'À la récupération (ballon donné par l’éducateur), l’équipe a 8 secondes pour tirer. Maximum 4 passes. Les défenseurs partent d’une ligne derrière les attaquants et se replacent ensuite. Rotation toutes les 3 actions.',
        'Première passe vers l’avant. Les partenaires démarrent en profondeur. Jouer simple et vite, éviter de conduire trop longtemps. Occuper les couloirs et les espaces libres.',
        'Les actions aboutissent à un tir rapidement, avec une première passe vers l’avant et des appels coordonnés.',
        '$easier\nComplexifier : réduire le temps d’attaque à 6 secondes ou imposer un tir en 2 touches.',
      );
    case 'Finition':
      return ExerciseContent(
        'Améliorer la qualité de la dernière passe et de la frappe dans un contexte proche du match.',
        'Surface de réparation et couloirs. $a attaquants, $b défenseurs dont un gardien. Un joueur en position de passeur, un ailier côté, les autres frappeurs. $series.',
        'Séquence : passe vers le côté, centre, finition. But valable après 2 touches maximum. Doublé de points pour une frappe de volée ou en première intention. Rotation des postes après chaque tir.',
        'Attaquer le ballon, timing de la course. Choisir un coin avant de frapper. Se placer entre le gardien et le défenseur, regarder le ballon jusqu’à la frappe.',
        'Les frappes sont cadrées, les courses bien chronométrées et les décisions prises rapidement.',
        '$easier\nComplexifier : ajouter un défenseur actif ou limiter à une touche de balle.',
      );
    case 'Jeu entre les lignes':
      return ExerciseContent(
        'Utiliser l’espace entre les lignes adverses : se proposer, recevoir orienté, se retourner et faire progresser le jeu.',
        'Terrain de $space avec une zone centrale entre deux lignes. $a joueurs construisent, $b joueurs forment un bloc en deux lignes. $series.',
        'Le ballon doit entrer dans la zone entre les lignes pour marquer 1 point. Le joueur qui reçoit doit se retourner avant de jouer. L’équipe en bloc a le droit de coulisser. Rotation toutes les 3 minutes.',
        'Fixer l’adversaire avec une passe latérale avant la passe entre les lignes. Recevoir le corps orienté vers l’avant. Se placer dans l’espace libre, pas derrière un adversaire.',
        'Plusieurs passes entre les lignes avec un joueur qui reçoit orienté et enchaîne vers l’avant.',
        '$easier\nComplexifier : réduire la zone, limiter à 2 touches ou ajouter un défenseur dans la zone.',
      );
    case 'Défense en bloc':
      return ExerciseContent(
        'Défendre en bloc compact : coulisser ensemble, garder des distances courtes et protéger l’axe.',
        'Terrain de $space. $b défenseurs en deux lignes face à $a attaquants qui font circuler le ballon. $series.',
        'Les défenseurs gagnent un point quand ils récupèrent ou quand les attaquants ne peuvent pas progresser pendant 10 secondes. Les attaquants marquent en passant la ligne de but derrière le bloc. Rotation des rôles à chaque série.',
        'Rester compact et coulisser du côté du ballon. Fermer l’axe, accepter le jeu sur les côtés. Communiquer entre les lignes : « monte », « couvre », « change ».',
        'Le bloc reste compact, la distance entre les lignes est courte et l’adversaire est orienté vers l’extérieur.',
        '$easier\nComplexifier : plus d’attaquants, ballons rapides, terrain plus large.',
      );
    default: // Conservation du ballon
      return ExerciseContent(
        'Conserver le ballon en créant des angles de passe et en proposant des solutions autour du porteur.',
        'Terrain de $space. $a joueurs en possession à l’extérieur, $b défenseurs au centre. $series.',
        'Les joueurs extérieurs enchaînent 5 passes pour marquer 1 point. Les défenseurs récupèrent et changent de rôle avec le dernier perdant. Maximum 2 touches de balle.',
        'Se rendre disponible dans un angle de passe. Regarder avant de recevoir. Changer le point de passe pour fuir la pression. Communiquer et ajuster son placement.',
        'Les joueurs identifient les espaces libres, font circuler le ballon et perdent peu de ballons.',
        '$easier\nComplexifier : réduire l’espace, limiter les touches de balle ou ajouter un défenseur.',
      );
  }
}
