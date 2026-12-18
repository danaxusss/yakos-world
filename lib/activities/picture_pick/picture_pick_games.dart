import 'package:material_ui/material_ui.dart';

import '../../characters/friends.dart';
import '../../content/letter_sounds_pack.dart';
import 'picture_catalog.dart';
import 'picture_pick.dart';
import 'picture_pick_screen.dart';

/// Letter Garden: "What starts with sss?" Pick the picture.
final PicturePickGame firstSoundGame = PicturePickGame(
  id: 'first_sound',
  friend: Friend.kiki,
  color: const Color(0xFFE6F0F3),
  load: (language) async {
    final pack = await FirstSoundPack.load(language);
    final letters = await LetterSoundsPack.load(language);
    final catalog = await PictureCatalog.load();
    return firstSoundMaker(pack, letters, catalog);
  },
  question: (l10n, sound) => l10n.gamesAFirstSoundInstruction(sound),
  questionKey: 'gamesAFirstSoundInstruction',
);

/// Logic Forest: a picture in colour, find its shadow.
final PicturePickGame shadowGame = PicturePickGame(
  id: 'find_shadow',
  friend: Friend.qonfod,
  load: (_) async => shadowMaker(await PictureCatalog.load()),
  question: (l10n, _) => l10n.gamesAShadowTitle,
  questionKey: 'gamesAShadowTitle',
);

/// Logic Forest: remember the pictures; one goes away. Which one?
final PicturePickGame missingGame = PicturePickGame(
  id: 'whats_missing',
  friend: Friend.qonfod,
  load: (_) async => missingMaker(await PictureCatalog.load()),
  question: (l10n, _) => l10n.gamesAMissingTitle,
  questionKey: 'gamesAMissingTitle',
);
