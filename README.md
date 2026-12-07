# FOOT COACH — version 0.1

Prototype Flutter local-first pour éducateurs de football.

## Fonctionnalités présentes
- Accueil et navigation.
- Générateur local de premières fiches d'exercices.
- Paramètres : thème, catégorie, nombre de joueurs, durée.
- Fiches avec objectif, organisation, règles, interventions, critères de réussite et variantes.
- Bibliothèque locale : enregistrer, consulter et supprimer.
- Aucun compte utilisateur et aucune connexion requise pour ces fonctions.

## Lancer le projet
1. Installer Flutter (https://docs.flutter.dev/get-started/install).
2. Dans ce dossier : `flutter pub get`
3. Pour Android : `flutter run`
4. Pour Windows : activer le support Windows avec `flutter config --enable-windows-desktop`, puis `flutter create .` si les dossiers de plateforme ne sont pas présents, puis `flutter run -d windows`.

## Générer une version Android
`flutter build apk --release`

## Générer une version Windows
`flutter build windows --release`

## Limites de ce prototype
- Le générateur utilise des modèles et règles locales : ce n'est pas encore une IA générative.
- Les schémas tactiques visuels, export PDF, édition avancée, séances complètes et tests sur appareils réels restent à développer.
- La persistance utilise SharedPreferences pour accélérer le prototype. Une base SQLite structurée sera préférable avant une diffusion publique.
- Les données sont stockées localement dans l'espace privé de l'application. Désinstaller l'application ou effacer ses données peut les supprimer.


## Tableau tactique — ajout V1
- Terrain dessiné avec lignes, rond central et surfaces.
- Ajout de joueurs rouges et bleus, ballons et plots.
- Déplacement des éléments au doigt ou à la souris.
- Sélection et suppression d'un élément.
- Sauvegarde locale automatique de la disposition du terrain.

## Animation 2D des séances — ajout V1.1
- Le tableau fonctionne par **étapes** : place les éléments, appuie sur « + Étape » (copie l'étape courante), déplace les éléments pour la suite du mouvement.
- Bouton **Lecture** : les joueurs, ballons et plots glissent de façon fluide d'une étape à l'autre.
- Boucle, vitesse (lent / normal / rapide), sélection et suppression d'étape.
- En édition, des flèches pointillées montrent les déplacements prévus vers l'étape suivante.
- Sauvegarde locale automatique (migration depuis l'ancien format du tableau).
- **Export GIF** : bouton GIF dans la barre de lecture (640x400, boucle infinie, pause sur la première et la dernière image). Sur Android/iOS, la feuille de partage s'ouvre ; sur Windows, le fichier est enregistré dans Documents/FootCoach.
- À faire : lier une animation à un exercice de la bibliothèque, export vidéo, trajectoires courbes.


## GitHub et compilation automatique
1. Crée un dépôt sur github.com (bouton « New repository »), puis envoie-y le contenu de ce dossier (« uploading an existing file » ou `git push`).
2. À chaque envoi, GitHub Actions analyse le code puis compile l'**APK Android** et la version **Windows**.
3. Récupère les fichiers dans l'onglet **Actions** → dernier run → section **Artifacts** (`foot-coach-android-apk`, `foot-coach-windows`).
4. Lancement manuel possible : Actions → « Build FOOT COACH » → Run workflow.
