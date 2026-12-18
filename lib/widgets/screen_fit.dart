import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Screens shorter than this (a phone held sideways) get compact layouts:
/// smaller characters in the bars and cards sized to fit without scrolling.
const double shortScreenHeight = 500;

/// Whether the screen is short, like a phone held sideways.
bool isShortScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).height < shortScreenHeight;

/// Equal square cards laid out in [columns] and [rows], each [side] wide.
@immutable
class CardGrid {
  const CardGrid({
    required this.columns,
    required this.rows,
    required this.side,
  });

  final int columns;
  final int rows;
  final double side;

  /// Width of the whole grid, with [gap] between cards.
  double width(double gap) => columns * side + (columns - 1) * gap;

  @override
  String toString() => 'CardGrid($columns x $rows, side $side)';
}

/// The biggest square cards that fit [count] of them into [area] with [gap]
/// between them, never larger than [maxSide]. Tries every number of rows and
/// keeps the one that gives the biggest cards (fewer rows on a tie).
CardGrid fitCardGrid({
  required int count,
  required Size area,
  double gap = 16,
  double maxSide = 200,
}) {
  if (count <= 0) return CardGrid(columns: 0, rows: 0, side: maxSide);
  var best = const CardGrid(columns: 1, rows: 1, side: 0);
  for (var rows = 1; rows <= count; rows++) {
    final columns = (count / rows).ceil();
    // Skip layouts that leave a whole row empty.
    if ((columns * (rows - 1)) >= count) continue;
    final byWidth = (area.width - (columns - 1) * gap) / columns;
    final byHeight = (area.height - (rows - 1) * gap) / rows;
    final side = min(min(byWidth, byHeight), maxSide);
    if (side > best.side + 0.5) {
      best = CardGrid(columns: columns, rows: rows, side: side);
    }
  }
  return CardGrid(
    columns: best.columns,
    rows: best.rows,
    side: max(0, best.side).floorToDouble(),
  );
}
