import 'dart:ui';

/// Reads the path data written by `tools/art/trace_colouring.py`: absolute
/// `M`, `L`, `C` and `Z` only, filled even-odd so that holes stay open.
Path parseTracedPath(String data) {
  final path = Path()..fillType = PathFillType.evenOdd;
  for (final match in _command.allMatches(data)) {
    final n = [
      for (final number in _number.allMatches(match[2]!))
        double.parse(number[0]!),
    ];
    switch ((match[1]!, n)) {
      case ('M', [final x, final y]):
        path.moveTo(x, y);
      case ('L', [final x, final y]):
        path.lineTo(x, y);
      case ('C', [final x1, final y1, final x2, final y2, final x, final y]):
        path.cubicTo(x1, y1, x2, y2, x, y);
      case ('Z', []):
        path.close();
      default:
        throw FormatException('Bad path command "${match[0]}".');
    }
  }
  return path;
}

final RegExp _command = RegExp('([A-Za-z])([^A-Za-z]*)');
final RegExp _number = RegExp(r'-?\d+(?:\.\d+)?');
