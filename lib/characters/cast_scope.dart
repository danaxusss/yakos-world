import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'cast.dart';
import 'cast_text.dart';

/// The app's assets with the characters' pictures swapped for [cast].
class CastBundle extends AssetBundle {
  CastBundle(this.cast);

  final Cast cast;

  @override
  Future<ByteData> load(String key) => rootBundle.load(cast.picture(key));

  @override
  Future<ImmutableBuffer> loadBuffer(String key) =>
      rootBundle.loadBuffer(cast.picture(key));

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      rootBundle.loadString(key, cache: cache);

  @override
  Future<T> loadStructuredBinaryData<T>(
    String key,
    FutureOr<T> Function(ByteData data) parser,
  ) => rootBundle.loadStructuredBinaryData(key, parser);

  // Equal bundles share the pictures in the image cache.
  @override
  bool operator ==(Object other) => other is CastBundle && other.cast == cast;

  @override
  int get hashCode => cast.hashCode;
}

/// Shows [cast] in everything below: every `Image.asset` of a character, and
/// the names in the texts (at the root of the app, `CastTextDelegate` in the
/// `MaterialApp` does the texts). A picture that must not change passes
/// `bundle: rootBundle`.
class CastScope extends InheritedWidget {
  CastScope({super.key, required this.cast, required Widget child})
    : super(
        child: DefaultAssetBundle(
          bundle: cast.isStandard ? rootBundle : CastBundle(cast),
          child: child,
        ),
      );

  final Cast cast;

  static Cast of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CastScope>()?.cast ??
      Cast.standard;

  @override
  bool updateShouldNotify(CastScope old) => old.cast != cast;
}

/// The same with the texts, for one screen below the `MaterialApp`.
class LocalCast extends StatelessWidget {
  const LocalCast({super.key, required this.cast, required this.child});

  final Cast cast;
  final Widget child;

  @override
  Widget build(BuildContext context) => Localizations.override(
    context: context,
    delegates: [CastTextDelegate(cast)],
    child: CastScope(cast: cast, child: child),
  );
}

/// The cast one game is played with (see [Cast.forActivity]).
class ActivityCast extends StatelessWidget {
  const ActivityCast({
    super.key,
    required this.activityId,
    required this.noor,
    required this.child,
  });

  final String activityId;

  /// Whether the game is in Noor Garden.
  final bool noor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cast = CastScope.of(context);
    final here = cast.forActivity(activityId, noor: noor);
    return here == cast ? child : LocalCast(cast: here, child: child);
  }
}
