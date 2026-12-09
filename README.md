# COACH GPT ⚽

Coach GPT est une application Flutter gratuite destinée aux éducateurs et entraîneurs de football, toutes catégories.

## Fonctionnalités
- Générateur de fiches : thème, catégorie, effectif et durée.
- Fiches pédagogiques : objectif, organisation, règles, coaching, critères de réussite et variantes.
- Visualisation animée locale intégrée aux fiches d'exercices.
- Bibliothèque d'exercices sauvegardée sur l'appareil.
- Tableau tactique : joueurs, ballon, plots, étapes, déplacements, lecture et export GIF.
- Scénarios tactiques personnalisés : enregistrer chaque exercice sous un nom, puis le recharger depuis la liste locale.
- Trajectoires typées : courses, passes et tirs, avec styles visuels, couleurs et libellés distincts.
- Repères tactiques déplaçables : zones de jeu, zones de finition et buts, conservés dans les scénarios et les animations.
- Fonctionnement sans compte et sans connexion réseau pour les fonctions locales.

## Démarrer
1. Installer le SDK Flutter stable.
2. À la racine du dépôt, exécuter `flutter pub get`.
3. Lancer l'application avec `flutter run`.

## Dépendances
Les dépendances Flutter sont déclarées dans `pubspec.yaml`. Les exercices et les schémas tactiques sont conservés localement.

> Le dépôt contient le code source. La compilation, les tests sur appareils et la validation de l'export GIF restent à effectuer avant une diffusion publique.

## IA de génération d'exercices
- Bouton ⚙ (en haut) : l'éducateur colle **sa propre clé API Claude** (console.anthropic.com). Aucune clé n'est incluse dans l'application ni dans le dépôt.
- Dans « Créer », l'option **Générer avec l'IA** produit une fiche sur mesure (thème, catégorie, effectif, durée, précisions libres) en s'appuyant sur des consignes de formateur de football : adaptation à l'âge, dimensions, règles et points, questions pédagogiques, critères observables, variantes.
- Sans clé ou sans internet, le moteur local reste disponible.
- Confidentialité : seuls les paramètres de l'exercice et les précisions saisies sont envoyés à Anthropic. La clé est stockée sur l'appareil via SharedPreferences (non chiffrée) ; à remplacer par un stockage sécurisé avant diffusion publique.
- Ce n'est pas un modèle « entraîné » sur mesure : c'est un modèle généraliste guidé par des consignes. Les fiches sont des propositions à relire et adapter.
