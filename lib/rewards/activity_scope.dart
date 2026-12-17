import 'package:flutter/widgets.dart';

import '../characters/friends.dart';

/// Tells an activity screen which activity it plays and whose island it is
/// on, so the shared reward can give the right sticker and friend.
class ActivityScope extends InheritedWidget {
  const ActivityScope({
    super.key,
    required this.activityId,
    required this.friend,
    required super.child,
  });

  final String activityId;
  final Friend friend;

  static ActivityScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ActivityScope>();

  @override
  bool updateShouldNotify(ActivityScope old) =>
      old.activityId != activityId || old.friend != friend;
}
