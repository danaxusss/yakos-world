// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Le monde de Yako';

  @override
  String get homeGreeting => 'Bonjour ! Je suis Yako. On joue ?';

  @override
  String get letterSoundsTitle => 'Les sons des lettres';

  @override
  String letterSoundsInstruction(String sound) {
    return 'Trouve la lettre qui fait $sound.';
  }

  @override
  String tryAgainHint(String sound) {
    return 'Écoute encore : $sound.';
  }

  @override
  String get praiseGreat => 'Bravo !';

  @override
  String get praiseWellDone => 'Super !';

  @override
  String get praiseYouFoundIt => 'Tu l\'as trouvée !';

  @override
  String letterSaysWord(String letter, String word) {
    return '$letter comme dans $word';
  }

  @override
  String get trafficJamTitle => 'Embouteillage';

  @override
  String get trafficJamInstruction =>
      'Fais glisser les voitures et les camions pour faire sortir la voiture rouge !';

  @override
  String get trafficJamPickLevel => 'Choisis un casse-tête !';

  @override
  String get trafficJamLocked => 'Résous d\'abord le casse-tête d\'avant.';

  @override
  String get trafficJamSolved => 'La voiture rouge est sortie ! Bravo !';

  @override
  String trafficJamLevel(int number) {
    return 'Casse-tête $number';
  }

  @override
  String get trafficJamUndo => 'Annuler';

  @override
  String get trafficJamRestart => 'Recommencer';

  @override
  String get trafficJamHint => 'Montre-moi un coup';

  @override
  String get trafficJamLevels => 'Tous les casse-têtes';

  @override
  String get trafficJamNext => 'Casse-tête suivant';

  @override
  String get fourInARowTitle => 'Quatre à la suite';

  @override
  String get fourInARowInstruction =>
      'Tu es l\'étoile, Yako est la lune. Touche une colonne pour lâcher un jeton. Aligne-en quatre !';

  @override
  String get fourInARowYouWin => 'Quatre étoiles alignées ! Tu as gagné !';

  @override
  String get fourInARowGoodGame => 'Belle partie ! On rejoue !';

  @override
  String fourInARowColumn(int number) {
    return 'Colonne $number';
  }

  @override
  String get spotDiffTitle => 'Jeu des différences';

  @override
  String get spotDiffInstruction =>
      'Les deux images se ressemblent presque. Touche ce qui est différent !';

  @override
  String get spotDiffFound => 'Bien vu !';

  @override
  String get spotDiffAllFound => 'Tu as trouvé toutes les différences !';

  @override
  String get spotDiffFirstGrid => 'Première image';

  @override
  String get spotDiffSecondGrid => 'Deuxième image';

  @override
  String get spotDiffCell => 'Regarde ici';

  @override
  String get codeTitle => 'Code couleur';

  @override
  String get codeInstruction =>
      'Yako a caché un code secret de couleurs. Choisis une couleur pour chaque place, puis touche la coche. Une étoile : bonne couleur, bonne place. Un rond : bonne couleur, mauvaise place.';

  @override
  String get codeKeepGoing =>
      'Regarde les étoiles et les ronds, et essaie encore !';

  @override
  String get codeHint => 'Voici un indice ! Une couleur est déjà à sa place.';

  @override
  String get codeSolved => 'Tu as trouvé le code !';

  @override
  String get codeCheck => 'Vérifier mon code';

  @override
  String get codeEmptySlot => 'Place vide';

  @override
  String get codeStar => 'Bonne couleur, bonne place';

  @override
  String get codeCircle => 'Bonne couleur, mauvaise place';

  @override
  String get connectDotsTitle => 'Relie les points';

  @override
  String get connectDotsInstruction =>
      'Touche les points dans l\'ordre : un, deux, trois… Que vas-tu dessiner ?';

  @override
  String connectDotsDot(String number) {
    return 'Point $number';
  }

  @override
  String get towerTitle => 'Empile la tour';

  @override
  String get towerCopyInstruction =>
      'Déplace les disques pour que les bâtons ressemblent à la petite image.';

  @override
  String get towerMoveInstruction =>
      'Déplace toute la tour sur le bâton à l\'étoile. Un disque à la fois, et jamais un grand disque sur un petit.';

  @override
  String get towerTooBig => 'Oups ! Un grand disque ne va pas sur un petit.';

  @override
  String get towerBuilt => 'Bravo ! Exactement comme l\'image !';

  @override
  String towerPeg(String number) {
    return 'Bâton $number';
  }

  @override
  String get towerGoal => 'La tour à construire';

  @override
  String get noorNamesTitle => 'Les beaux noms d\'Allah';

  @override
  String get noorNamesInstruction =>
      'Touche chaque cadeau pour découvrir un beau nom d\'Allah !';

  @override
  String get noorNamesDone => 'Bravo ! Tu as découvert tous les noms.';

  @override
  String get buildWordTitle => 'Construis le mot';

  @override
  String get buildWordInstruction => 'Assemble les lettres pour former le mot.';

  @override
  String get buildWordDrop => 'Pose la lettre ici';

  @override
  String get tifinaghTitle => 'Les lettres tifinagh';

  @override
  String get tifinaghInstruction =>
      'Glisse chaque lettre tifinagh sur la lettre qui se dit pareil.';

  @override
  String get rhymesTitle => 'Comptines';

  @override
  String get rhymesPick => 'Choisis une comptine, on la lit ensemble !';

  @override
  String get rhymesTapLine =>
      'Bravo ! Touche une ligne pour l\'entendre encore.';

  @override
  String get booksTitle => 'Livres d\'images';

  @override
  String get booksPick => 'Choisis un livre !';

  @override
  String bookWrittenBy(String names) {
    return 'Texte : $names';
  }

  @override
  String bookIllustratedBy(String names) {
    return 'Illustrations : $names';
  }

  @override
  String bookTranslatedBy(String names) {
    return 'Traduction : $names';
  }

  @override
  String bookLicence(String publisher, String licence) {
    return '$publisher. Licence : $licence';
  }

  @override
  String get letterMatchMedialInstruction =>
      'Glisse chaque lettre sur sa forme au milieu du mot.';

  @override
  String get letterMatchFinalInstruction =>
      'Glisse chaque lettre sur sa forme à la fin du mot.';

  @override
  String get noorPillarsTitle => 'Les cinq piliers';

  @override
  String get noorPillarsInstruction =>
      'Écoute Yako et touche le bon pilier de l\'islam.';

  @override
  String get noorRamadanTitle => 'Ramadan et l\'Aïd';

  @override
  String get noorRamadanInstruction =>
      'C\'est le Ramadan ! Écoute Yako et touche la bonne image.';

  @override
  String get noorCreationTitle => 'La création d\'Allah';

  @override
  String get noorCreationInstruction =>
      'Touche chaque cadeau pour découvrir ce qu\'Allah a créé !';

  @override
  String get noorCreationDone =>
      'Tu les as tous trouvés ! Alhamdoulillah pour tous ces bienfaits !';

  @override
  String noorFoundCount(int found, int total) {
    return '$found sur $total trouvés';
  }

  @override
  String get valuesFeelingsTitle => 'Comment se sent Yako ?';

  @override
  String get valuesFeelingsQuestion => 'Regarde Yako. Comment se sent-il ?';

  @override
  String get valuesFeelingsPraise => 'Oui ! Tu as compris ce que ressent Yako.';

  @override
  String get valuesMannersTitle => 'Les mots magiques';

  @override
  String get valuesMannersQuestion => 'Que dis-tu ?';

  @override
  String get valuesMannersPraise => 'Bravo ! Quelle belle politesse !';

  @override
  String get valuesLookAgain => 'Hmm, regardons encore.';

  @override
  String get valuesHelpingTitle => 'Petites mains serviables';

  @override
  String get valuesHelpingToysInstruction =>
      'Rangeons les jouets ! Qu\'est-ce qu\'on fait d\'abord ?';

  @override
  String get valuesHelpingTableInstruction =>
      'Mettons la table pour la famille ! Qu\'est-ce qu\'on fait d\'abord ?';

  @override
  String get valuesHelpingPlantInstruction =>
      'Arrosons la plante ! Qu\'est-ce qu\'on fait d\'abord ?';

  @override
  String get valuesHelpingShareInstruction =>
      'Partageons le goûter avec un ami ! Qu\'est-ce qu\'on fait d\'abord ?';

  @override
  String get babyAnimalsTitle => 'Les bébés animaux';

  @override
  String babyAnimalsMother(String baby) {
    return '$baby cherche sa maman. Où est-elle ?';
  }

  @override
  String babyAnimalsHome(String animal) {
    return 'Où habite $animal ?';
  }

  @override
  String get sortItTitle => 'On range !';

  @override
  String get sortItByColor =>
      'Mets chaque objet dans le panier de la même couleur !';

  @override
  String get sortItByShape =>
      'Mets chaque objet dans le panier de la même forme !';

  @override
  String sortItBasket(String name) {
    return 'Panier : $name';
  }

  @override
  String get colouringTitle => 'Coloriage';

  @override
  String get colouringInstruction =>
      'Choisis une couleur, puis touche le dessin pour le colorier !';

  @override
  String get colouringPick => 'Choisis un dessin !';

  @override
  String get colouringNext => 'Dessin suivant';

  @override
  String colouringPictureNumber(int number) {
    return 'Dessin $number';
  }

  @override
  String get colouringPicture => 'Dessin à colorier';

  @override
  String get subtractTitle => 'Enlève les coquillages';

  @override
  String get subtractInstruction =>
      'Des coquillages ont roulé plus loin. Combien en reste-t-il ?';

  @override
  String differenceAnswer(int total, int taken, int left) {
    return '$total moins $taken, il en reste $left !';
  }

  @override
  String get clockTitle => 'Quelle heure est-il ?';

  @override
  String get clockInstruction => 'Regarde l\'horloge. Quelle heure est-il ?';

  @override
  String clockOClock(String hour) {
    String _temp0 = intl.Intl.selectLogic(hour, {
      '1': 'Il est une heure !',
      'other': 'Il est $hour heures !',
    });
    return '$_temp0';
  }

  @override
  String clockHalfPast(String hour) {
    String _temp0 = intl.Intl.selectLogic(hour, {
      '1': 'Il est une heure et demie !',
      'other': 'Il est $hour heures et demie !',
    });
    return '$_temp0';
  }

  @override
  String get dirhamTitle => 'La boutique des dirhams';

  @override
  String get dirhamInstruction => 'Combien de dirhams y a-t-il ?';

  @override
  String dirhamCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dirhams !',
      one: 'Un dirham !',
    );
    return '$_temp0';
  }

  @override
  String get dirhamSymbol => 'DH';

  @override
  String get stickerBookTitle => 'Mes autocollants';

  @override
  String get stickerBookIntro =>
      'Voici tes autocollants ! Termine un jeu pour en gagner un nouveau.';

  @override
  String get friendKiki => 'Kiki';

  @override
  String get friendKikiHello =>
      'Bonjour ! Je suis Kiki le perroquet. Je répète tous les sons. Jouons avec les lettres !';

  @override
  String get friendJamal => 'Jamal';

  @override
  String get friendJamalHello =>
      'Salam ! Je suis Jamal le chameau. Comptons ensemble !';

  @override
  String get friendQonfod => 'Qonfod';

  @override
  String get friendQonfodHello =>
      'Salut ! Je suis Qonfod le hérisson. J\'adore les énigmes !';

  @override
  String get friendBip => 'Bip';

  @override
  String get friendBipHello => 'Bip bip ! Je suis Bip. Dis-moi où aller !';

  @override
  String get friendBellarej => 'Bellarej';

  @override
  String get friendBellarejHello =>
      'Bonjour ! Je suis Bellarej la cigogne. Viens voir les animaux !';

  @override
  String get friendMimi => 'Mimi';

  @override
  String get friendMimiHello => 'Miaou ! Je suis Mimi. Faisons de la musique !';

  @override
  String get friendTala => 'Tala';

  @override
  String get friendTalaHello =>
      'Coucou ! Je suis Tala le caméléon. Touche-moi et je change de couleur !';

  @override
  String get friendSalma => 'Salma';

  @override
  String get friendSalmaHello =>
      'Salam ! Je suis Salma la colombe. Soyons gentils ensemble.';

  @override
  String get dotsGameTitle => 'Le jeu des points';

  @override
  String dotsGameInstruction(String letter) {
    return 'Mets les points pour faire $letter';
  }

  @override
  String dotsGameMadeOther(String letter) {
    return 'C\'est la lettre $letter';
  }

  @override
  String dotsGameChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points',
      one: 'Un point',
    );
    return '$_temp0';
  }

  @override
  String get dotsGameAbove => 'Au-dessus de la lettre';

  @override
  String get dotsGameBelow => 'Au-dessous de la lettre';

  @override
  String get harakatTitle => 'Les voyelles courtes';

  @override
  String harakatInstruction(String sound) {
    return 'Trouve $sound.';
  }

  @override
  String get celebration => 'Hourra ! Tu as réussi !';

  @override
  String get homeButton => 'Accueil';

  @override
  String get repeatButton => 'Répète';

  @override
  String get playAgainButton => 'Rejouer';

  @override
  String get parentGateHint => 'Pour les grands : appuie 3 secondes';

  @override
  String get parentAreaTitle => 'Espace parents';

  @override
  String get languageSetting => 'Langue';

  @override
  String get draftContentNote =>
      'Les sons des lettres utilisent une voix de synthèse en attendant la voix enregistrée.';

  @override
  String get welcomeTitle => 'Bienvenue dans le monde de Yako';

  @override
  String get welcomeBody =>
      'Choisissez une langue, puis ajoutez l\'enfant qui va jouer.';

  @override
  String get addChild => 'Ajouter un enfant';

  @override
  String get editChild => 'Modifier l\'enfant';

  @override
  String get childName => 'Prénom ou surnom';

  @override
  String get ageBandSetting => 'Âge';

  @override
  String get ageBandLittleExplorers => '2–3 ans : Petits explorateurs';

  @override
  String get ageBandCuriousMinds => '3–4 ans : Esprits curieux';

  @override
  String get ageBandYoungLearners => '4–6 ans : Jeunes apprentis';

  @override
  String get ageBandBrightStars => '6–8 ans : Étoiles brillantes';

  @override
  String get avatarSetting => 'Image';

  @override
  String get saveButton => 'Enregistrer';

  @override
  String get deleteButton => 'Supprimer';

  @override
  String get cancelButton => 'Annuler';

  @override
  String deleteChildTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get deleteChildBody =>
      'Cela supprime la progression de l\'enfant sur cet appareil.';

  @override
  String get childrenSetting => 'Enfants';

  @override
  String get maxChildrenNote => 'Vous pouvez ajouter jusqu\'à 6 enfants.';

  @override
  String get whoIsPlaying => 'Qui joue ?';

  @override
  String get toddlerModeNote =>
      'De 2 à 3 ans, on joue en mode tout-petits : chaque appui est un bon appui.';

  @override
  String get islandLetters => 'Le coin des lettres';

  @override
  String get islandNumbers => 'La plage des nombres';

  @override
  String get islandLogic => 'La forêt de la logique';

  @override
  String get islandRobots => 'L\'atelier du robot';

  @override
  String get islandZoo => 'Le zoo des découvertes';

  @override
  String get islandMusic => 'Le studio de musique';

  @override
  String get islandArt => 'Le coin des artistes';

  @override
  String get islandValues => 'La maison des valeurs';

  @override
  String get islandNoor => 'Le jardin de Noor';

  @override
  String get islandComingSoon => 'Cette île pousse encore. Reviens bientôt !';

  @override
  String get musicPadTitle => 'Faisons de la musique';

  @override
  String get musicPadInstruction =>
      'Touche les barres et le tambour pour faire de la musique !';

  @override
  String musicBarLabel(int number) {
    return 'Barre $number';
  }

  @override
  String get musicDrum => 'Tambour';

  @override
  String get musicBell => 'Cloche';

  @override
  String get musicShaker => 'Maracas';

  @override
  String get echoTitle => 'Répète la mélodie';

  @override
  String get echoInstruction => 'Écoute Yako, puis joue les mêmes notes.';

  @override
  String get echoYourTurn => 'À toi !';

  @override
  String get echoListenAgain => 'Écoute encore.';

  @override
  String get drawingTitle => 'Dessine';

  @override
  String get drawingInstruction =>
      'Choisis une couleur et dessine avec ton doigt !';

  @override
  String get drawingPaper => 'Feuille de dessin';

  @override
  String get drawingUndo => 'Annuler';

  @override
  String get drawingClear => 'Nettoyer la feuille';

  @override
  String get drawingThin => 'Pinceau fin';

  @override
  String get drawingThick => 'Gros pinceau';

  @override
  String get drawingEraser => 'Gomme';

  @override
  String get zooTitle => 'Les cris des animaux';

  @override
  String zooInstruction(String sound) {
    return 'Qui fait $sound ?';
  }

  @override
  String get colorsTitle => 'Trouve la couleur';

  @override
  String whereIs(String thing) {
    return 'Où est $thing ?';
  }

  @override
  String get memoryTitle => 'Le jeu de mémoire';

  @override
  String get memoryInstruction => 'Trouve deux cartes pareilles.';

  @override
  String get countingTitle => 'Compte les poissons';

  @override
  String get countingInstruction => 'Combien de poissons ?';

  @override
  String fishCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count poissons !',
      one: 'Un poisson !',
    );
    return '$_temp0';
  }

  @override
  String get parentChallengeTitle => 'Pour les adultes';

  @override
  String parentChallengeQuestion(String a, String b) {
    return 'Combien font $a plus $b ?';
  }

  @override
  String numberWord(String n) {
    String _temp0 = intl.Intl.selectLogic(n, {
      '2': 'deux',
      '3': 'trois',
      '4': 'quatre',
      '5': 'cinq',
      '6': 'six',
      '7': 'sept',
      '8': 'huit',
      '9': 'neuf',
      'other': '$n',
    });
    return '$_temp0';
  }

  @override
  String get playSettings => 'Réglages du jeu';

  @override
  String get dailyLimitSetting => 'Temps de jeu par jour';

  @override
  String get dailyLimitNote =>
      'Quand le temps est écoulé, Yako dit au revoir et va dormir.';

  @override
  String get limitByAge => 'Selon l\'âge (20 ou 30 min)';

  @override
  String get noLimit => 'Sans limite';

  @override
  String minutes(int count) {
    return '$count min';
  }

  @override
  String get noorGardenSetting => 'Le jardin de Noor';

  @override
  String get noorGardenNote =>
      'Histoires islamiques, du\'a et sourates courtes.';

  @override
  String get allGamesSetting => 'Jeux de tous les âges';

  @override
  String get allGamesNote =>
      'Montrer tous les jeux, pas seulement ceux de l\'âge de votre enfant.';

  @override
  String get soundSetting => 'Voix et sons';

  @override
  String get highContrastSetting => 'Contraste élevé';

  @override
  String get sleepGoodbye =>
      'Yako a sommeil. C\'est l\'heure de jouer dehors ! À demain.';

  @override
  String get moreTimeHint =>
      'Adultes : appuyez 3 secondes pour donner 10 minutes de plus';

  @override
  String get progressTitle => 'Progrès';

  @override
  String get progressNote => 'Temps de jeu et compétences de chaque enfant';

  @override
  String get noChildrenYet => 'Pas encore d\'enfant.';

  @override
  String get progressPrivacyNote =>
      'Ces progrès sont enregistrés uniquement sur cet appareil.';

  @override
  String playTimeSummary(int today, int week) {
    return 'Aujourd\'hui : $today min · Cette semaine : $week min';
  }

  @override
  String skillsMastered(int count) {
    return 'Acquis ($count)';
  }

  @override
  String skillsPractising(int count) {
    return 'En cours ($count)';
  }

  @override
  String skillKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'letter_sound': 'Son de lettre',
      'count': 'Compter',
      'other': 'Compétence',
    });
    return '$_temp0';
  }

  @override
  String get spellItTitle => 'Épelle le mot';

  @override
  String get spellItInstruction =>
      'Remets les lettres dans l\'ordre pour écrire le mot.';

  @override
  String get letterMatchTitle => 'Majuscules et minuscules';

  @override
  String get letterMatchInstruction =>
      'Glisse chaque majuscule sur sa minuscule.';

  @override
  String get letterMatchTapInstruction =>
      'Touche une lettre pour la ramener chez elle.';

  @override
  String get addingTitle => 'Additionne les coquillages';

  @override
  String get addingInstruction => 'Combien de coquillages en tout ?';

  @override
  String sumAnswer(int a, int b, int total) {
    return '$a et $b, ça fait $total !';
  }

  @override
  String get findNumberTitle => 'Trouve le nombre';

  @override
  String findNumberInstruction(int number) {
    return 'Trouve le nombre $number.';
  }

  @override
  String get nextNumberTitle => 'Et après ?';

  @override
  String get nextNumberInstruction => 'Quel nombre vient après ?';

  @override
  String get patternsTitle => 'Les suites';

  @override
  String get patternsInstruction => 'Qu\'est-ce qui vient après ?';

  @override
  String get oddOneOutTitle => 'L\'intrus';

  @override
  String get oddOneOutInstruction => 'Lequel est différent ?';

  @override
  String get bigAndSmallTitle => 'Grand et petit';

  @override
  String get sizeBiggestInstruction => 'Touche le plus grand.';

  @override
  String get sizeSmallestInstruction => 'Touche le plus petit.';

  @override
  String get colorRed => 'Rouge';

  @override
  String get colorBlue => 'Bleu';

  @override
  String get colorYellow => 'Jaune';

  @override
  String get colorGreen => 'Vert';

  @override
  String get moreOrFewerTitle => 'Plus ou moins';

  @override
  String get compareMoreInstruction =>
      'Où y a-t-il le plus d\'étoiles de mer ?';

  @override
  String get compareFewerInstruction =>
      'Où y a-t-il le moins d\'étoiles de mer ?';

  @override
  String get tracingNumbersTitle => 'Trace les chiffres';

  @override
  String get tracingInstruction => 'Suis les points avec ton doigt.';

  @override
  String get robotDriveTitle => 'Conduis Bip';

  @override
  String get robotDriveInstruction =>
      'Aide Bip à atteindre l\'étoile. Touche une flèche pour avancer.';

  @override
  String get robotPlanTitle => 'Prépare le chemin de Bip';

  @override
  String get robotPlanInstruction =>
      'Mets les flèches dans l\'ordre, puis appuie sur jouer.';

  @override
  String get robotFixTitle => 'Répare le chemin de Bip';

  @override
  String get robotFixInstruction =>
      'Une flèche est fausse. Touche-la pour la tourner, puis appuie sur jouer.';

  @override
  String get robotPlayButton => 'Jouer';

  @override
  String get robotTryAgain => 'Presque ! Essayons encore.';

  @override
  String get robotUp => 'Haut';

  @override
  String get robotDown => 'Bas';

  @override
  String get robotLeft => 'Gauche';

  @override
  String get robotRight => 'Droite';

  @override
  String get tracingLettersTitle => 'Trace les lettres';

  @override
  String get blendingTitle => 'Assemble les sons';

  @override
  String blendingInstruction(String sound) {
    return 'Écoute : $sound. Quel est le mot ?';
  }

  @override
  String get rhymePairsTitle => 'Les rimes';

  @override
  String get rhymePairsInstruction => 'Touche deux images qui riment.';

  @override
  String get rhymePairsMatch => 'Ça rime !';

  @override
  String get rhymePairsNoMatch => 'Ces deux-là ne riment pas. Écoute encore.';

  @override
  String get sightWordsTitle => 'Mots outils';

  @override
  String sightWordsInstruction(String sound) {
    return 'Trouve le mot $sound.';
  }

  @override
  String get syllablesTitle => 'Les syllabes';

  @override
  String syllablesInstruction(String sound) {
    return 'Trouve la syllabe $sound.';
  }

  @override
  String get soundEffectsSetting => 'Effets sonores';

  @override
  String get musicSetting => 'Musique de fond';

  @override
  String get shapeHuntTitle => 'La chasse aux formes';

  @override
  String get findCircleInstruction => 'Trouve le cercle.';

  @override
  String get findSquareInstruction => 'Trouve le carré.';

  @override
  String get findTriangleInstruction => 'Trouve le triangle.';

  @override
  String get findStarInstruction => 'Trouve l\'étoile.';

  @override
  String get findHeartInstruction => 'Trouve le cœur.';

  @override
  String get shapeCircle => 'Cercle';

  @override
  String get shapeSquare => 'Carré';

  @override
  String get shapeTriangle => 'Triangle';

  @override
  String get shapeStar => 'Étoile';

  @override
  String get shapeHeart => 'Cœur';

  @override
  String get noorSurahsTitle => 'Petites sourates';

  @override
  String get noorSurahsInstruction =>
      'Choisis une sourate. Écoute, puis répète après le récitateur.';

  @override
  String get noorSurahDone => 'Machallah ! Tu as écouté toute la sourate.';

  @override
  String get noorRepeatOn => 'Répète après moi : activé';

  @override
  String get noorRepeatOff => 'Répète après moi : désactivé';

  @override
  String get noorRecitationPending =>
      'La récitation enregistrée en lecture Warch arrive bientôt. En attendant, lisez avec votre enfant.';

  @override
  String get backButton => 'Retour';

  @override
  String get playButton => 'Écouter';

  @override
  String get pauseButton => 'Pause';

  @override
  String get noorWuduTitle => 'Les étapes du woudou';

  @override
  String get noorWuduInstruction =>
      'Faisons le woudou ! Touche l\'étape suivante.';

  @override
  String get noorSalahTitle => 'Les positions de la prière';

  @override
  String get noorSalahInstruction =>
      'Prions une raka ! Touche la position suivante.';

  @override
  String get sequenceWhatNext => 'Hmm, qu\'est-ce qui vient après ?';

  @override
  String get noorDuaTitle => 'Les douas du jour';

  @override
  String get noorDuaInstruction =>
      'Écoute la doua de Yako. Quand la dit-on ? Touche l\'image.';

  @override
  String get nextButton => 'Suivant';

  @override
  String get noorKindTitle => 'Les gestes gentils';

  @override
  String get kindPraise => 'C\'est gentil ! Machallah !';

  @override
  String get kindThinkAgain =>
      'Hmm, qu\'est-ce qu\'il ressentirait ? Regarde encore.';

  @override
  String get animCousinFati => 'Fati';

  @override
  String get animCousinJasmine => 'Jasmine';

  @override
  String get animCousinJawhar => 'Jawhar';

  @override
  String get animCousinLyna => 'Lyna';

  @override
  String get storyIslandName => 'L\'arbre à histoires';

  @override
  String get storyFatiAppleTitle => 'La pomme de Fati';

  @override
  String get storyJawharBallTitle => 'Le ballon de Jawhar';

  @override
  String get storyJasmineTidyTitle => 'Jasmine range';

  @override
  String get storyRamadanTitle => 'La nuit des lanternes';

  @override
  String get storyKindPraise => 'Comme c\'est gentil !';

  @override
  String get storyThinkAgain => 'Hmm. Qu\'est-ce qui est plus gentil ?';

  @override
  String get storyKindShown => 'Soyons gentils, comme ça !';

  @override
  String get storyGoodChoice => 'Bon choix !';

  @override
  String get storyTheEnd => 'Fin ! Quelle belle histoire.';

  @override
  String get storyOptionShare => 'Partager';

  @override
  String get storyOptionKeep => 'Tout garder';

  @override
  String get storyOptionWalkAway => 'Partir';

  @override
  String get storyOptionGiveTurn => 'Laisser son tour';

  @override
  String get storyOptionKeepPlaying => 'Continuer à jouer';

  @override
  String get storyOptionTidy => 'Ranger';

  @override
  String get storyOptionRedBook => 'Le livre rouge';

  @override
  String get storyOptionBlueBook => 'Le livre bleu';

  @override
  String get storyOptionGreenBook => 'Le livre vert';

  @override
  String get storyNameYako => 'Yako';

  @override
  String get storyNameFati => 'Fati';

  @override
  String get storyNameJasmine => 'Jasmine';

  @override
  String get storyNameLyna => 'Lyna';

  @override
  String get storyNameJawhar => 'Jawhar';

  @override
  String get storyFatiApple1 => 'Fati a une grosse pomme rouge.';

  @override
  String get storyFatiApple2 => 'Yako a faim. Son ventre gargouille !';

  @override
  String get storyFatiApple3 => 'Que doit faire Fati ?';

  @override
  String get storyFatiApple4 => 'Coupons-la. Compte les morceaux !';

  @override
  String get storyFatiApple5 => 'Yako et Fati mangent ensemble. Miam !';

  @override
  String get storyFatiApple6 => 'Partager rend tout le monde heureux !';

  @override
  String get storyJawharBall1 => 'Jawhar adore jouer au foot.';

  @override
  String get storyJawharBall2 => 'Fati veut jouer aussi.';

  @override
  String get storyJawharBall3 => 'Que doit faire Jawhar ?';

  @override
  String get storyJawharBall4 => 'Tire, Fati ! Puis c\'est à Jawhar.';

  @override
  String get storyJawharBall5 => 'Compte les buts avec Jawhar !';

  @override
  String get storyJawharBall6 => 'Chacun son tour, c\'est plus drôle !';

  @override
  String get storyJasmineTidy1 => 'Oh non ! Des jouets partout !';

  @override
  String get storyJasmineTidy2 => 'Que doit faire Jasmine ?';

  @override
  String get storyJasmineTidy3 => 'Aide Jasmine à ranger les jouets !';

  @override
  String get storyJasmineTidy4 =>
      'Tout est rangé ! C\'est l\'heure de l\'histoire.';

  @override
  String get storyJasmineTidy5 => 'Quel livre on lit ?';

  @override
  String get storyJasmineTidy6 =>
      'Merci, Jasmine ! Lire ensemble, c\'est doux.';

  @override
  String get storyRamadan1 => 'Regarde la lune. C\'est le Ramadan !';

  @override
  String get storyRamadan2 => 'Allume les lanternes ! Compte-les.';

  @override
  String get storyRamadan3 => 'Le soleil se couche. C\'est l\'iftar !';

  @override
  String get storyRamadan4 => 'Jasmine a des biscuits. Que faire ?';

  @override
  String get storyRamadan5 => 'Jawhar aide à porter le repas.';

  @override
  String get storyRamadan6 => 'Ensemble, ils font une dou\'a. Ramadan Karim !';

  @override
  String get gamesALetterBalloonsTitle => 'Les ballons des lettres';

  @override
  String gamesABalloonsInstruction(String sound) {
    return 'Éclate les ballons qui disent : $sound';
  }

  @override
  String get gamesAFirstSoundTitle => 'Le premier son';

  @override
  String gamesAFirstSoundInstruction(String sound) {
    return 'Qu\'est-ce qui commence par $sound ?';
  }

  @override
  String get gamesAFeedCamelTitle => 'Nourris Jamal';

  @override
  String gamesAFeedCamelInstruction(int count) {
    return 'Jamal veut des dattes ! Donne-lui $count.';
  }

  @override
  String get gamesAFeedCamelYum => 'Miam ! Merci !';

  @override
  String get gamesAFeedCamelMore => 'Encore, s\'il te plaît !';

  @override
  String get gamesAFeedCamelLess => 'Oh, c\'est trop !';

  @override
  String get gamesAGiveButton => 'Donner';

  @override
  String get gamesANumberTrainTitle => 'Le train des nombres';

  @override
  String get gamesANumberTrainInstruction => 'Quel nombre manque ?';

  @override
  String get gamesAShadowTitle => 'Trouve l\'ombre';

  @override
  String get gamesAMissingTitle => 'Qu\'est-ce qui manque ?';

  @override
  String get gamesAMissingLook => 'Regarde bien !';

  @override
  String get sunMoonTitle => 'Lettres solaires et lunaires';

  @override
  String get sunMoonInstruction =>
      'Tu entends le lam ? Mets le mot avec la lune. Tu ne l\'entends pas ? Mets-le avec le soleil.';

  @override
  String get sunMoonHint => 'Écoute bien ! Tu entends le lam ?';

  @override
  String get gamesBHomesTitle => 'Où est-ce que je vis ?';

  @override
  String get gamesBHomesInstruction => 'Où vit-il ?';

  @override
  String get gamesBHidingTitle => 'Qui se cache ?';

  @override
  String get gamesBHidingInstruction => 'Qui se cache ? Écoute !';

  @override
  String get gamesBLoudQuietTitle => 'Fort et doux';

  @override
  String get gamesBLoud => 'Fort !';

  @override
  String get gamesBQuiet => 'Doucement !';

  @override
  String get gamesBLoudQuietListen => 'Écoute, puis joue-le sur les tambours !';

  @override
  String get gamesBStampTitle => 'Tampons magiques';

  @override
  String get gamesBStampInstruction =>
      'Choisis un tampon, puis touche l\'image !';

  @override
  String get gamesBStampBackground => 'Changer le fond';

  @override
  String get gamesBRobotCollectTitle => 'Ramasse les étoiles';

  @override
  String get gamesBRobotCollectInstruction =>
      'Ramasse toutes les étoiles, puis appuie sur jouer.';

  @override
  String get gamesBDeedsTitle => 'Les bonnes actions';

  @override
  String get gamesBDeedsQuestion => 'Quelle bonne action vois-tu ?';

  @override
  String get gamesBDeedsPraise => 'Oui ! C\'est une bonne action !';

  @override
  String get scratchTitle => 'Gratte et trouve';

  @override
  String get scratchInstruction =>
      'Frotte les couleurs pour trouver l\'animal caché !';

  @override
  String get copyPatternTitle => 'Copie le motif';

  @override
  String get copyPatternInstruction =>
      'Fais le même dessin ! Choisis une couleur, puis touche une case.';

  @override
  String get copyPatternModel => 'Le modèle';

  @override
  String get copyPatternAlmost => 'Presque ! Essaie encore les cases vides.';

  @override
  String get copyTrainTitle => 'Le train de mémoire';

  @override
  String get copyTrainLook => 'Regarde le train ! Retiens ses couleurs.';

  @override
  String get copyTrainInstruction => 'Maintenant, construis le même train !';

  @override
  String get copyTrainLookAgain => 'Regarde encore';

  @override
  String get placesTitle => 'Où est-il ?';

  @override
  String get placesAskOn => 'Lequel est sur la caisse ?';

  @override
  String get placesAskUnder => 'Lequel est sous la caisse ?';

  @override
  String get placesAskIn => 'Lequel est dans la caisse ?';

  @override
  String get placesAskNextTo => 'Lequel est à côté de la caisse ?';

  @override
  String get placesOn => 'Sur la caisse !';

  @override
  String get placesUnder => 'Sous la caisse !';

  @override
  String get placesIn => 'Dans la caisse !';

  @override
  String get placesNextTo => 'À côté de la caisse !';

  @override
  String get creditsTitle => 'Remerciements';

  @override
  String get creditsNote =>
      'Le monde de Yako est libre et gratuit. Il utilise ces sons, polices et textes libres. Merci à toutes les personnes qui les ont partagés.';

  @override
  String get tictactoeTitle => 'Joue avec Yako';

  @override
  String get tictactoeInstruction =>
      'Tu es l\'étoile, Yako est la lune. Aligne trois étoiles !';

  @override
  String get tictactoeYouWin => 'Trois étoiles alignées ! Tu as gagné !';

  @override
  String get tictactoeGoodGame => 'Belle partie ! On rejoue ?';

  @override
  String get tictactoeStar => 'Étoile';

  @override
  String get tictactoeMoon => 'Lune';

  @override
  String get tictactoeEmpty => 'Case vide';

  @override
  String get fairShareTitle => 'Partage juste';

  @override
  String get fairShareInstruction =>
      'Partage toutes les dattes. Chaque ami en a autant !';

  @override
  String fairShareEveryoneHas(int count) {
    return 'Chacun en a $count !';
  }

  @override
  String get fairShareFair => 'C\'est juste !';

  @override
  String get fairShareIsItFair => 'Hmm, est-ce juste ?';

  @override
  String get fairSharePlate => 'Donne une datte';

  @override
  String get fairShareTakeBack => 'Remets la datte';

  @override
  String get balanceTitle => 'Équilibre la balance';

  @override
  String balanceInstruction(int count) {
    return 'Équilibre la balance ! Le panier pèse $count.';
  }

  @override
  String get balanceTooHeavy => 'Trop lourd ! Enlève un poids.';

  @override
  String balanceThatMakes(int count) {
    return 'Ça fait $count !';
  }

  @override
  String balanceWeight(int count) {
    return 'Poids $count';
  }

  @override
  String get privacyTitle => 'Politique de confidentialité';

  @override
  String get songBoxTitle => 'Boîte à chansons';

  @override
  String get songBoxInstruction =>
      'Touche une image pour écouter une chanson ! Touche-la encore pour arrêter.';

  @override
  String get kidLockSetting => 'Verrou enfant sur cet ordinateur';

  @override
  String get kidLockNote =>
      'Plein écran. La touche Windows, Alt+Tab et le Gestionnaire des tâches sont bloqués. Alt+F4 ferme toujours l\'application.';

  @override
  String get closeAppButton => 'Fermer le monde de Yako';

  @override
  String get pointerSizeSetting => 'Taille du pointeur de la souris';

  @override
  String get pointerSizeNote =>
      'Un grand pointeur est plus facile à suivre pour les petits.';

  @override
  String get pointerNormal => 'Normal';

  @override
  String get pointerBig => 'Grand';

  @override
  String get pointerBigger => 'Plus grand';

  @override
  String get pointerHuge => 'Très grand';

  @override
  String get tvTitle => 'Yako TV';

  @override
  String get tvPick => 'Choisis une vidéo à regarder !';

  @override
  String get tvTimeUp =>
      'La télé, c\'est fini pour aujourd\'hui. On fait un jeu ?';

  @override
  String get tvCantPlay =>
      'Oh ! Cette vidéo ne marche pas. On en choisit une autre.';

  @override
  String get tvPlay => 'Lecture';

  @override
  String get tvPause => 'Pause';

  @override
  String get tvBack => 'Retour aux vidéos';

  @override
  String get tvSettingsNote => 'Vidéos et temps d\'écran';

  @override
  String get tvShowSetting => 'Afficher Yako TV à mon enfant';

  @override
  String get tvLimitSetting => 'Temps de télé par jour';

  @override
  String get tvLimitNote =>
      'Pour chaque enfant. Il fait partie du temps de jeu par jour.';

  @override
  String get tvLimitByAge => 'Selon l\'âge (10 ou 15 min)';

  @override
  String get tvYourVideos => 'Vos vidéos';

  @override
  String get tvIncludedVideos => 'Vidéos incluses';

  @override
  String get tvAddVideos => 'Ajouter des vidéos';

  @override
  String get tvAdding => 'Copie en cours…';

  @override
  String get tvAddNote =>
      'Choisissez des vidéos MP4 sur cet appareil. Elles sont copiées dans l\'application, marchent sans internet et ne quittent jamais l\'appareil.';

  @override
  String tvAddFailed(String names) {
    return 'Impossible d\'ajouter : $names. Utilisez des fichiers MP4 et vérifiez l\'espace libre.';
  }

  @override
  String get tvPickerFailed => 'La fenêtre des fichiers n\'a pas pu s\'ouvrir.';

  @override
  String tvMegabytes(int size) {
    return '$size Mo';
  }

  @override
  String get tvRename => 'Renommer la vidéo';

  @override
  String tvDeleteTitle(String title) {
    return 'Supprimer $title ?';
  }

  @override
  String get tvDeleteNote =>
      'Elle est retirée de Yako TV. Votre fichier d\'origine reste à sa place.';

  @override
  String castHello(String name) {
    return 'Bonjour ! Je suis $name. On joue ?';
  }

  @override
  String castFourInARow(String name) {
    return 'Tu es l\'étoile, $name est la lune. Touche une colonne pour lâcher un jeton. Aligne-en quatre !';
  }

  @override
  String castCode(String name, String gender) {
    return '$name a caché un code secret de couleurs. Choisis une couleur pour chaque place, puis touche la coche. Une étoile : bonne couleur, bonne place. Un rond : bonne couleur, mauvaise place.';
  }

  @override
  String castPlayWith(String name) {
    return 'Joue avec $name';
  }

  @override
  String castTicTacToe(String name) {
    return 'Tu es l\'étoile, $name est la lune. Aligne trois étoiles !';
  }

  @override
  String castEcho(String name) {
    return 'Écoute $name, puis joue les mêmes notes.';
  }

  @override
  String castSleepy(String name, String gender) {
    return '$name a sommeil. C\'est l\'heure de jouer dehors ! À demain.';
  }

  @override
  String castPillars(String name) {
    return 'Écoute $name et touche le bon pilier de l\'islam.';
  }

  @override
  String castRamadan(String name) {
    return 'C\'est le Ramadan ! Écoute $name et touche la bonne image.';
  }

  @override
  String castDua(String name) {
    return 'Écoute la doua de $name. Quand la dit-on ? Touche l\'image.';
  }

  @override
  String castFeelsTitle(String name, String gender) {
    return 'Comment se sent $name ?';
  }

  @override
  String castFeels(String name, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'girl': '-elle',
      'other': '-il',
    });
    return 'Regarde $name. Comment se sent$_temp0 ?';
  }

  @override
  String castAppleTitle(String name) {
    return 'La pomme de $name';
  }

  @override
  String castHasApple(String name) {
    return '$name a une grosse pomme rouge.';
  }

  @override
  String castHungry(String name, String gender) {
    return '$name a faim. Son ventre gargouille !';
  }

  @override
  String castWhatToDo(String name, String gender) {
    return 'Que doit faire $name ?';
  }

  @override
  String castEatTogether(String name, String other, String gender) {
    return '$name et $other mangent ensemble. Miam !';
  }

  @override
  String castBallTitle(String name) {
    return 'Le ballon de $name';
  }

  @override
  String castLovesFootball(String name, String gender) {
    return '$name adore jouer au foot.';
  }

  @override
  String castWantsTurn(String name, String gender) {
    return '$name veut jouer aussi.';
  }

  @override
  String castKick(String name, String other, String gender) {
    return 'Tire, $name ! Puis c\'est à $other.';
  }

  @override
  String castCountGoals(String name) {
    return 'Compte les buts avec $name !';
  }

  @override
  String castTidyTitle(String name, String gender) {
    return '$name range';
  }

  @override
  String castHelpTidy(String name) {
    return 'Aide $name à ranger les jouets !';
  }

  @override
  String castThankYou(String name) {
    return 'Merci, $name ! Lire ensemble, c\'est doux.';
  }

  @override
  String castHasCookies(String name, String gender) {
    return '$name a des biscuits. Que faire ?';
  }

  @override
  String castCarriesFood(String name, String gender) {
    return '$name aide à porter le repas.';
  }

  @override
  String get heroTitle => 'Qui veux-tu être ?';

  @override
  String heroConfirm(String name) {
    return 'Jouer avec $name';
  }

  @override
  String get heroChange => 'Changer de personnage';
}
