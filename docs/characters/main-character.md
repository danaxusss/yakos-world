# Choosing the main character

Before a child's first game, and from the round face button on the map, the
child picks who to play as: Yako, a cousin or one of the friends
(`lib/screens/hero_picker_screen.dart`). Each child on the device has their
own choice, kept in the setting `hero.<profile id>`.

The chosen character takes Yako's place everywhere, and Yako takes the place
they left. Games and content packs keep naming the usual characters; the swap
happens in one place, `lib/characters/cast.dart`:

- Pictures: `CastScope` swaps every `assets/characters/...` picture. When a
  character lacks a pose, the closest one is shown. Pass `bundle: rootBundle`
  for a picture that must not change.
- Texts: `CastText` replaces the messages that name someone with the `cast*`
  messages of the ARB files.
- Voice: `CastVoice` asks for `ui/<template>_<who>.mp3`, such as
  `castHungry_fati.mp3`. `tools/audio/clip_list.py --missing` lists the ones to
  record; until then the device voice reads the text.

A new message that names a character needs a `cast*` template and a line in
`Cast._lines`.

Painted scenes (`assets/pictures/`) with Yako in them do not change. In Noor
Garden and the feelings game an animal friend hands the lead back to Yako.
