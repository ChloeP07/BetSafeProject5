import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';
import 'motion.dart';

/// A gold coin drawn in code: a shaded rim with ridges, a raised face and a
/// star in the middle. Decorative: the amount beside it is what screen
/// readers hear.
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: const _CoinPainter()),
  );
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter();

  @override
  void paint(Canvas canvas, Size size) => paintCoin(
    canvas,
    size.center(Offset.zero),
    size.shortestSide / 2,
  );

  @override
  bool shouldRepaint(_CoinPainter oldDelegate) => false;
}

/// Draws one coin centered on [center]. Shared by [CoinIcon] and the falling
/// coins, so both look the same. [opacity] fades it.
void paintCoin(
  Canvas canvas,
  Offset center,
  double radius, {
  double opacity = 1,
}) {
  Color fade(Color color) =>
      color.withValues(alpha: color.a * opacity.clamp(0.0, 1.0));
  final rect = Rect.fromCircle(center: center, radius: radius);
  // Rim: darker gold, lit from the top left.
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          fade(const Color(0xFFFFE9A3)),
          fade(const Color(0xFFD9A23A)),
          fade(const Color(0xFF9C5F1E)),
        ],
      ).createShader(rect),
  );
  // Ridges around the edge, like a real coin.
  final ridge = Paint()
    ..color = fade(const Color(0x668A4F16))
    ..strokeWidth = radius * .05;
  for (var i = 0; i < 24; i++) {
    final angle = i * pi * 2 / 24;
    final direction = Offset(cos(angle), sin(angle));
    canvas.drawLine(
      center + direction * radius * .86,
      center + direction * radius * .97,
      ridge,
    );
  }
  // Raised face with a soft highlight.
  final face = radius * .78;
  canvas
    ..drawCircle(
      center,
      face,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.4),
          radius: .95,
          colors: [
            fade(const Color(0xFFFFF4C2)),
            fade(BetSafeColors.yellow),
            fade(const Color(0xFFC98A2B)),
          ],
          stops: const [0, .55, 1],
        ).createShader(Rect.fromCircle(center: center, radius: face)),
    )
    ..drawCircle(
      center,
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * .06
        ..color = fade(const Color(0xFFA8691F)),
    );
  // A five-point star stamped in the middle.
  final star = Path();
  for (var i = 0; i < 10; i++) {
    final r = i.isEven ? face * .55 : face * .23;
    final angle = -pi / 2 + i * pi / 5;
    final point = center + Offset(cos(angle), sin(angle)) * r;
    if (i == 0) {
      star.moveTo(point.dx, point.dy);
    } else {
      star.lineTo(point.dx, point.dy);
    }
  }
  star.close();
  canvas
    ..drawPath(
      star.shift(Offset(radius * .04, radius * .05)),
      Paint()..color = fade(const Color(0x66804A12)),
    )
    ..drawPath(star, Paint()..color = fade(const Color(0xFFFFE58A)));
}

/// A labeled coin figure, such as "Staked" over a coin and "50".
class CoinStat extends StatelessWidget {
  const CoinStat({
    super.key,
    required this.label,
    required this.amount,
    this.color = BetSafeColors.ink,
    this.prefix = '',
  });

  final String label;
  final int amount;
  final Color color;

  /// Put before the number, such as "+" for coins gained.
  final String prefix;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label: $prefix$amount coins',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: BetSafeColors.muted),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoinIcon(size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                '$prefix$amount',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Counts up from 0 to [amount] with a coin beside it, like coins being
/// added. Shows the final number at once when the phone asks for reduced
/// motion, and screen readers only ever hear the final amount.
class CoinCountUp extends StatelessWidget {
  const CoinCountUp({
    super.key,
    required this.amount,
    this.size = 44,
    this.duration = const Duration(milliseconds: 1400),
  });

  final int amount;
  final double size;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final animate = Motion.on(context);
    Widget figure(int shown) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CoinIcon(size: size * .8),
        SizedBox(width: size * .25),
        Text(
          '$shown',
          style: TextStyle(
            fontSize: size,
            height: 1,
            fontWeight: FontWeight.w900,
            fontVariations: const [FontVariation('wght', 900)],
            color: BetSafeColors.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
    return Semantics(
      label: '$amount coins',
      excludeSemantics: true,
      child: animate
          ? TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: amount.toDouble()),
              duration: duration,
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => figure(value.round()),
            )
          : figure(amount),
    );
  }
}

/// Gold coins that fall once across the area it covers, to celebrate a win.
/// Purely decorative: it ignores taps, is hidden from screen readers, and
/// draws nothing when the phone asks for reduced motion.
class CoinShower extends StatefulWidget {
  const CoinShower({
    super.key,
    this.coins = 36,
    this.duration = const Duration(milliseconds: 2600),
    this.onDone,
  });

  final int coins;
  final Duration duration;

  /// Called once the last coin has fallen.
  final VoidCallback? onDone;

  @override
  State<CoinShower> createState() => _CoinShowerState();
}

class _CoinShowerState extends State<CoinShower>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final List<_FallingCoin> _drops = [
    // A fixed pattern rather than random numbers, so every win looks the
    // same and tests stay repeatable.
    for (var i = 0; i < widget.coins; i++)
      _FallingCoin(
        x: ((i * 37) % 100) / 100,
        delay: ((i * 53) % 45) / 100,
        size: (24 + (i * 7) % 24).toDouble(),
        spin: i.isEven ? 1 : -1,
      ),
  ];
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && Motion.on(context)) {
      _started = true;
      unawaited(
        _controller.forward().whenComplete(() {
          if (mounted) widget.onDone?.call();
        }),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!Motion.on(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: _CoinShowerPainter(_controller, _drops),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// Lets coins fall over the whole screen once, above everything else, then
/// clears them away. Does nothing when the phone asks for reduced motion.
void showCoinShower(BuildContext context) {
  if (!Motion.on(context)) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => SizedBox.expand(child: CoinShower(onDone: entry.remove)),
  );
  overlay.insert(entry);
}

class _FallingCoin {
  const _FallingCoin({
    required this.x,
    required this.delay,
    required this.size,
    required this.spin,
  });

  /// Across the width, from 0 to 1.
  final double x;

  /// When it starts falling, as a share of the whole shower.
  final double delay;
  final double size;
  final int spin;
}

class _CoinShowerPainter extends CustomPainter {
  _CoinShowerPainter(this.progress, this.drops) : super(repaint: progress);
  final Animation<double> progress;
  final List<_FallingCoin> drops;

  @override
  void paint(Canvas canvas, Size size) {
    for (final drop in drops) {
      final t = ((progress.value - drop.delay) / (1 - drop.delay))
          .clamp(0.0, 1.0)
          .toDouble();
      if (t == 0 || t == 1) continue;
      final fall = Curves.easeIn.transform(t);
      final center = Offset(
        drop.x * size.width,
        -drop.size + fall * (size.height + drop.size * 2),
      );
      // Fade out over the last part of the fall.
      final alpha = t < .8 ? 1.0 : (1 - t) / .2;
      // Squashing the width makes the coin look like it is turning.
      final turn = (0.35 + 0.65 * ((t * 6 * drop.spin) % 1 - .5).abs() * 2)
          .clamp(.2, 1.0)
          .toDouble();
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(turn, 1);
      paintCoin(canvas, Offset.zero, drop.size / 2, opacity: alpha);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CoinShowerPainter oldDelegate) =>
      oldDelegate.drops != drops;
}
