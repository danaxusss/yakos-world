import 'dart:math';
import 'dart:ui';

/// What a friend looks like at one moment, beyond their shape: eyes, mouth
/// and a waving limb. Every value goes from 0 to 1.
class FriendLook {
  const FriendLook({this.blink = 0, this.smile = 0, this.wave = 0, this.hue});

  /// 0 = eyes open, 1 = eyes shut.
  final double blink;

  /// 0 = soft smile, 1 = big open laugh.
  final double smile;

  /// How far a wing, arm or tail is raised.
  final double wave;

  /// Only Tala the chameleon uses it: a body colour that changes.
  final Color? hue;

  static const FriendLook rest = FriendLook();
}

/// Paints one friend in a 100 × 100 box (the canvas is already scaled).
typedef FriendPainterFn = void Function(Canvas canvas, FriendLook look);

const Color _ink = Color(0xFF3D3227);
const Color _cheek = Color(0x55FF7A8A);
const Color _white = Color(0xFFFFFFFF);

Paint _fill(Color c) => Paint()..color = c;

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round;

void _oval(Canvas c, double x, double y, double rx, double ry, Color color) =>
    c.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
      _fill(color),
    );

/// A big cartoon eye that closes into a curve when blinking.
void _eye(Canvas c, double x, double y, double r, double blink) {
  if (blink > 0.6) {
    final p = Path()
      ..moveTo(x - r, y)
      ..quadraticBezierTo(x, y + r * 0.8, x + r, y);
    c.drawPath(p, _stroke(_ink, r * 0.45));
    return;
  }
  final open = 1 - blink;
  _oval(c, x, y, r, r * open, _white);
  _oval(c, x, y + r * 0.1, r * 0.62, r * 0.66 * open, _ink);
  _oval(
    c,
    x + r * 0.25,
    y - r * 0.25 * open,
    r * 0.22,
    r * 0.22 * open,
    _white,
  );
}

/// A smile that opens into a laugh.
void _mouth(
  Canvas c,
  double x,
  double y,
  double w,
  double smile, {
  Color color = _ink,
}) {
  if (smile < 0.3) {
    final p = Path()
      ..moveTo(x - w, y)
      ..quadraticBezierTo(x, y + w * 0.9, x + w, y);
    c.drawPath(p, _stroke(color, w * 0.28));
    return;
  }
  final h = w * (0.5 + 0.6 * smile);
  final p = Path()
    ..moveTo(x - w, y)
    ..quadraticBezierTo(x, y + h * 2, x + w, y)
    ..close();
  c.drawPath(p, _fill(const Color(0xFF8A2C2C)));
  final tongue = Path()
    ..moveTo(x - w * 0.45, y + h * 0.75)
    ..quadraticBezierTo(x, y + h * 1.5, x + w * 0.45, y + h * 0.75)
    ..quadraticBezierTo(x, y + h * 0.5, x - w * 0.45, y + h * 0.75);
  c.drawPath(p, _stroke(color, w * 0.15));
  c.drawPath(tongue, _fill(const Color(0xFFFF8A8A)));
}

void _cheeks(Canvas c, double y, double dx, double r) {
  _oval(c, 50 - dx, y, r, r * 0.7, _cheek);
  _oval(c, 50 + dx, y, r, r * 0.7, _cheek);
}

void _shadow(Canvas c, double w) =>
    _oval(c, 50, 96, w, 3.5, const Color(0x22000000));

/// Kiki the parrot: repeats every sound, so she lives on Letter Island.
void paintKiki(Canvas c, FriendLook look) {
  _shadow(c, 20);
  // Tail feathers.
  for (final (dx, color) in [
    (-6.0, const Color(0xFF2B7A9B)),
    (0.0, const Color(0xFFD64541)),
    (6.0, const Color(0xFFE8B931)),
  ]) {
    c.save();
    c.translate(50 + dx, 82);
    c.rotate(dx * 0.04);
    _oval(c, 0, 6, 4, 10, color);
    c.restore();
  }
  const green = Color(0xFF3FAE5A);
  const dark = Color(0xFF2C8A45);
  _oval(c, 50, 64, 24, 24, green);
  _oval(c, 50, 70, 14, 16, const Color(0xFFF3D46B));
  // Wings: the far one rises when Kiki waves.
  _oval(c, 28, 66, 7, 15, dark);
  c.save();
  c.translate(72, 60);
  c.rotate(-0.9 * look.wave);
  _oval(c, 0, 6, 7, 15, dark);
  c.restore();
  // Crest.
  for (final (dx, a) in [(-5.0, -0.4), (0.0, 0.0), (5.0, 0.4)]) {
    c.save();
    c.translate(50 + dx, 18);
    c.rotate(a);
    _oval(c, 0, -5, 3, 7, const Color(0xFFD64541));
    c.restore();
  }
  _oval(c, 50, 36, 22, 20, green);
  _oval(c, 50, 40, 15, 13, const Color(0xFFBFE8B0));
  _eye(c, 41, 32, 5.5, look.blink);
  _eye(c, 59, 32, 5.5, look.blink);
  // Hooked beak, open when laughing.
  final open = look.smile * 5;
  final upper = Path()
    ..moveTo(44, 40)
    ..quadraticBezierTo(50, 34, 56, 40)
    ..quadraticBezierTo(54, 48 + open * 0.2, 50, 50)
    ..quadraticBezierTo(46, 48, 44, 40);
  final lower = Path()
    ..moveTo(46, 44 + open)
    ..quadraticBezierTo(50, 52 + open, 54, 44 + open)
    ..close();
  c.drawPath(lower, _fill(const Color(0xFF6B4A2E)));
  c.drawPath(upper, _fill(const Color(0xFFF29A3A)));
  _cheeks(c, 40, 14, 3.5);
  // Feet.
  _oval(c, 43, 89, 4, 2.5, const Color(0xFFF29A3A));
  _oval(c, 57, 89, 4, 2.5, const Color(0xFFF29A3A));
}

/// Jamal the camel: carries the shells and counts the steps on Number Beach.
void paintJamal(Canvas c, FriendLook look) {
  _shadow(c, 26);
  const tan = Color(0xFFD9A35E);
  const dark = Color(0xFFB98345);
  // Legs.
  for (final x in [36.0, 46.0, 54.0, 64.0]) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 3.5, 74, 7, 20),
        const Radius.circular(3.5),
      ),
      _fill(dark),
    );
  }
  // Tail swishes when waving.
  c.save();
  c.translate(74, 68);
  c.rotate(-0.5 - look.wave * 0.8);
  c.drawLine(Offset.zero, const Offset(0, 12), _stroke(dark, 2.5));
  _oval(c, 0, 13, 2.5, 3.5, _ink);
  c.restore();
  _oval(c, 50, 60, 18, 16, dark); // Hump.
  _oval(c, 50, 72, 26, 14, tan);
  // A little red Moroccan blanket with a yellow stripe.
  final blanket = RRect.fromRectAndRadius(
    Rect.fromLTWH(34, 62, 32, 14),
    const Radius.circular(5),
  );
  c.drawRRect(blanket, _fill(const Color(0xFFC8433B)));
  c.drawRect(Rect.fromLTWH(34, 67, 32, 3), _fill(const Color(0xFFE8B931)));
  // Ears and tuft.
  _oval(c, 31, 28, 5, 3.5, dark);
  _oval(c, 69, 28, 5, 3.5, dark);
  _oval(c, 50, 36, 20, 19, tan);
  for (final dx in [-4.0, 0.0, 4.0]) {
    _oval(c, 50 + dx, 18, 3.5, 4.5, dark);
  }
  // Snout.
  _oval(c, 50, 47, 13, 9, const Color(0xFFF0CB94));
  _oval(c, 45, 45, 1.6, 2.2, _ink);
  _oval(c, 55, 45, 1.6, 2.2, _ink);
  _mouth(c, 50, 50, 5, look.smile);
  _eye(c, 42, 32, 5, look.blink);
  _eye(c, 58, 32, 5, look.blink);
  // Long lashes.
  if (look.blink < 0.6) {
    for (final x in [42.0, 58.0]) {
      for (final a in [-0.5, 0.0, 0.5]) {
        final from = Offset(x + sin(a) * 5, 27.5);
        c.drawLine(from, from + Offset(sin(a) * 2.5, -2.5), _stroke(_ink, 1));
      }
    }
  }
  _cheeks(c, 40, 15, 3);
}

/// Qonfod the hedgehog: curious and clever, the puzzle friend in Logic Forest.
void paintQonfod(Canvas c, FriendLook look) {
  _shadow(c, 26);
  const spikes = Color(0xFF7A5536);
  final spike = Path();
  const n = 22;
  for (var i = 0; i <= n; i++) {
    final a = pi + pi * 1.15 * i / n - 0.07 * pi;
    final r = i.isEven ? 40.0 : 30.0;
    final p = Offset(50 + cos(a) * r, 60 + sin(a) * r * 0.95);
    if (i == 0) {
      spike.moveTo(p.dx, p.dy);
    } else {
      spike.lineTo(p.dx, p.dy);
    }
  }
  spike.close();
  c.drawPath(spike, _fill(spikes));
  _oval(c, 50, 64, 30, 28, const Color(0xFF94694A));
  _oval(c, 50, 66, 22, 22, const Color(0xFFF2D7B5));
  // Ears.
  _oval(c, 33, 44, 5, 5, const Color(0xFFF2D7B5));
  _oval(c, 67, 44, 5, 5, const Color(0xFFF2D7B5));
  _eye(c, 42, 59, 5, look.blink);
  _eye(c, 58, 59, 5, look.blink);
  _oval(c, 50, 68, 4, 3, _ink);
  _mouth(c, 50, 73, 5, look.smile);
  _cheeks(c, 69, 13, 3);
  // Little hands, one waves.
  _oval(c, 30, 80, 5, 4, const Color(0xFFF2D7B5));
  c.save();
  c.translate(70, 78);
  c.rotate(-1.2 * look.wave);
  _oval(c, 0, 2, 5, 4, const Color(0xFFF2D7B5));
  c.restore();
  _oval(c, 40, 92, 7, 4, const Color(0xFF94694A));
  _oval(c, 60, 92, 7, 4, const Color(0xFF94694A));
}

/// Bip the robot, who already rolls through Robot Workshop.
void paintBip(Canvas c, FriendLook look) {
  _shadow(c, 22);
  const body = Color(0xFF8E9BC7);
  const dark = Color(0xFF6B5CA5);
  // Antenna light glows when Bip laughs.
  c.drawLine(const Offset(50, 22), const Offset(50, 12), _stroke(dark, 2.5));
  _oval(
    c,
    50,
    10,
    4.5,
    4.5,
    Color.lerp(const Color(0xFFE8B931), const Color(0xFFFF5D5D), look.smile)!,
  );
  // Wheels.
  _oval(c, 38, 90, 7, 6, _ink);
  _oval(c, 62, 90, 7, 6, _ink);
  _oval(c, 38, 90, 3, 2.5, const Color(0xFFBBBBBB));
  _oval(c, 62, 90, 3, 2.5, const Color(0xFFBBBBBB));
  // Arms: one waves.
  c.drawLine(const Offset(32, 64), const Offset(22, 76), _stroke(dark, 5));
  _oval(c, 21, 78, 4, 4, dark);
  final a = 0.8 - look.wave * 1.9;
  final end = Offset(68 + cos(a) * 14, 64 + sin(a) * 14);
  c.drawLine(const Offset(68, 64), end, _stroke(dark, 5));
  _oval(c, end.dx, end.dy, 4, 4, dark);
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(31, 54, 69, 88),
      const Radius.circular(10),
    ),
    _fill(body),
  );
  // A heart on Bip's chest.
  final heart = Path()
    ..moveTo(50, 78)
    ..cubicTo(40, 70, 44, 62, 50, 67)
    ..cubicTo(56, 62, 60, 70, 50, 78);
  c.drawPath(heart, _fill(const Color(0xFFD64541)));
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(26, 20, 74, 54),
      const Radius.circular(14),
    ),
    _fill(body),
  );
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(32, 26, 68, 48),
      const Radius.circular(9),
    ),
    _fill(const Color(0xFF2E2A45)),
  );
  // Screen face: glowing eyes and mouth.
  const glow = Color(0xFF6FE3F0);
  final eyeH = 8 * (1 - look.blink * 0.85);
  for (final x in [42.0, 58.0]) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, 35), width: 6, height: eyeH),
        const Radius.circular(3),
      ),
      _fill(glow),
    );
  }
  _mouth(c, 50, 41, 5, look.smile, color: glow);
  _oval(c, 24, 37, 3, 6, dark);
  _oval(c, 76, 37, 3, 6, dark);
}

/// Bellarej the stork: Moroccan storks nest on old city walls; she shows the
/// animals of Discovery Zoo.
void paintBellarej(Canvas c, FriendLook look) {
  _shadow(c, 18);
  const orange = Color(0xFFE8743B);
  // Long thin legs.
  c.drawLine(const Offset(45, 70), const Offset(44, 94), _stroke(orange, 2.5));
  c.drawLine(const Offset(55, 70), const Offset(56, 94), _stroke(orange, 2.5));
  c.drawLine(const Offset(40, 94), const Offset(48, 94), _stroke(orange, 2.5));
  c.drawLine(const Offset(52, 94), const Offset(60, 94), _stroke(orange, 2.5));
  _oval(c, 50, 62, 22, 15, _white);
  // Black wing tips; one opens when waving.
  _oval(c, 32, 62, 8, 12, const Color(0xFF2B2B2B));
  c.save();
  c.translate(68, 56);
  c.rotate(-1.1 * look.wave);
  _oval(c, 0, 6, 8, 12, const Color(0xFF2B2B2B));
  c.restore();
  // Neck.
  c.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(45, 30, 55, 56),
      const Radius.circular(5),
    ),
    _fill(_white),
  );
  _oval(c, 50, 30, 15, 14, _white);
  c.drawOval(
    Rect.fromCenter(center: const Offset(50, 30), width: 30, height: 28),
    _stroke(const Color(0x22000000), 1),
  );
  // Long beak pointing down, a little open when laughing.
  final open = look.smile * 3;
  final beak = Path()
    ..moveTo(46, 36)
    ..lineTo(50, 58)
    ..lineTo(54, 36)
    ..close();
  c.save();
  c.translate(50, 36);
  c.rotate(-open * 0.05);
  c.translate(-50, -36);
  c.drawPath(beak, _fill(orange));
  c.restore();
  _eye(c, 43, 27, 4, look.blink);
  _eye(c, 57, 27, 4, look.blink);
  _cheeks(c, 33, 11, 2.5);
}

/// Mimi the cat: purrs in tune and loves the drums of Music Studio.
void paintMimi(Canvas c, FriendLook look) {
  _shadow(c, 22);
  const fur = Color(0xFFB0B4BE);
  const dark = Color(0xFF7D8290);
  // Tail curls up and swishes.
  final tail = Path()
    ..moveTo(66, 82)
    ..quadraticBezierTo(88, 80, 84 - look.wave * 6, 58 - look.wave * 6);
  c.drawPath(tail, _stroke(dark, 6));
  _oval(c, 50, 76, 20, 17, fur);
  _oval(c, 50, 80, 11, 11, _white);
  // Paws.
  _oval(c, 41, 92, 6, 4, _white);
  _oval(c, 59, 92, 6, 4, _white);
  // Ears.
  for (final s in [-1.0, 1.0]) {
    final ear = Path()
      ..moveTo(50 + s * 22, 30)
      ..lineTo(50 + s * 24, 8)
      ..lineTo(50 + s * 8, 20)
      ..close();
    c.drawPath(ear, _fill(fur));
    final inner = Path()
      ..moveTo(50 + s * 20, 26)
      ..lineTo(50 + s * 21, 13)
      ..lineTo(50 + s * 12, 21)
      ..close();
    c.drawPath(inner, _fill(const Color(0xFFF4A6B6)));
  }
  _oval(c, 50, 40, 26, 22, fur);
  // Stripes.
  for (final dx in [-6.0, 0.0, 6.0]) {
    c.drawLine(Offset(50 + dx, 19), Offset(50 + dx, 25), _stroke(dark, 2.5));
  }
  _eye(c, 40, 38, 6, look.blink);
  _eye(c, 60, 38, 6, look.blink);
  final nose = Path()
    ..moveTo(47, 46)
    ..lineTo(53, 46)
    ..lineTo(50, 49)
    ..close();
  c.drawPath(nose, _fill(const Color(0xFFE07A8E)));
  _mouth(c, 50, 51, 4, look.smile);
  for (final s in [-1.0, 1.0]) {
    for (final dy in [-2.0, 2.0]) {
      c.drawLine(
        Offset(50 + s * 10, 49 + dy),
        Offset(50 + s * 26, 47 + dy * 2),
        _stroke(dark, 0.9),
      );
    }
  }
  // A pink bow.
  _oval(c, 66, 22, 5, 4, const Color(0xFFE85D8A));
  _oval(c, 74, 22, 5, 4, const Color(0xFFE85D8A));
  _oval(c, 70, 22, 2.5, 2.5, const Color(0xFFC83D6A));
}

/// Tala the chameleon: changes colour, so she lives in Art Corner.
void paintTala(Canvas c, FriendLook look) {
  _shadow(c, 26);
  final skin = look.hue ?? const Color(0xFF5DBB63);
  final dark = Color.lerp(skin, _ink, 0.3)!;
  final belly = Color.lerp(skin, _white, 0.45)!;
  // Curly tail: a spiral that tightens as she waves.
  final tail = Path()..moveTo(30, 66);
  for (var i = 0; i <= 30; i++) {
    final t = i / 30;
    final a = pi / 2 + t * (2.6 + look.wave) * pi;
    final r = 13 * (1 - t * 0.75);
    tail.lineTo(20 + cos(a) * r, 74 - sin(a) * r);
  }
  c.drawPath(tail, _stroke(skin, 6));
  _oval(c, 50, 66, 25, 15, skin);
  _oval(c, 52, 72, 18, 7, belly);
  // Ridge on the back.
  for (var i = 0; i < 5; i++) {
    _oval(c, 34 + i * 7.0, 52 - sin(i / 4 * pi) * 2, 3, 3, dark);
  }
  // Feet gripping a branch.
  c.drawLine(
    const Offset(14, 88),
    const Offset(90, 86),
    _stroke(const Color(0xFF8B5E3C), 4),
  );
  for (final x in [36.0, 62.0]) {
    c.drawLine(Offset(x, 76), Offset(x, 86), _stroke(skin, 5));
  }
  // Head with a big turret eye.
  final head = Path()
    ..moveTo(62, 54)
    ..quadraticBezierTo(74, 32, 90, 52)
    ..quadraticBezierTo(90, 66, 70, 70)
    ..close();
  c.drawPath(head, _fill(skin));
  _oval(c, 74, 48, 9, 9, dark);
  _eye(c, 75, 48, 6.5, look.blink);
  _mouth(c, 84, 60, 4, look.smile);
  _oval(c, 82, 55, 2.5, 1.8, _cheek);
}

/// Salma the dove: carries an olive branch, the friend of kindness and peace
/// in Values House and Noor Garden.
void paintSalma(Canvas c, FriendLook look) {
  _shadow(c, 20);
  const feather = Color(0xFFF4F6FA);
  const shade = Color(0xFFC9D3E3);
  // Tail fan.
  final tail = Path()
    ..moveTo(42, 74)
    ..lineTo(34, 92)
    ..lineTo(50, 88)
    ..lineTo(66, 92)
    ..lineTo(58, 74)
    ..close();
  c.drawPath(tail, _fill(shade));
  _oval(c, 50, 64, 22, 20, feather);
  // Wings rise like a hug when she waves.
  for (final s in [-1.0, 1.0]) {
    c.save();
    c.translate(50 + s * 18, 60);
    c.rotate(s * (0.3 + look.wave * 0.9));
    _oval(c, s * 4, 4, 8, 15, shade);
    c.restore();
  }
  _oval(c, 50, 36, 17, 16, feather);
  _eye(c, 43, 33, 4.5, look.blink);
  _eye(c, 57, 33, 4.5, look.blink);
  _cheeks(c, 40, 11, 3);
  // Olive branch held in the beak.
  c.drawLine(
    const Offset(52, 44),
    const Offset(70, 48),
    _stroke(const Color(0xFF6B7F2E), 1.6),
  );
  for (final (x, y, a) in [
    (58.0, 44.0, -0.6),
    (64.0, 50.0, 0.7),
    (69.0, 45.0, -0.4),
  ]) {
    c.save();
    c.translate(x, y);
    c.rotate(a);
    _oval(c, 0, 0, 4, 1.8, const Color(0xFF7A8B3C));
    c.restore();
  }
  _oval(c, 69, 49, 1.8, 2.2, const Color(0xFF3F4A1E)); // An olive.
  final beak = Path()
    ..moveTo(46, 41)
    ..lineTo(54, 41)
    ..lineTo(50, 47 + look.smile * 2)
    ..close();
  c.drawPath(beak, _fill(const Color(0xFFF29A3A)));
  _oval(c, 44, 92, 3, 2, const Color(0xFFE07A8E));
  _oval(c, 56, 92, 3, 2, const Color(0xFFE07A8E));
}
