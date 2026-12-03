import 'package:flutter/material.dart';

import '../theme.dart';
import 'motion.dart';

/// A small gold coin drawn in code. Decorative: the amount beside it is what
/// screen readers hear.
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE58A), BetSafeColors.yellow, BetSafeColors.copper],
        ),
        border: Border.all(color: const Color(0xFFB9772F), width: size * .06),
      ),
      alignment: Alignment.center,
      child: Container(
        width: size * .56,
        height: size * .56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0x99FFF1B8),
            width: size * .07,
          ),
        ),
      ),
    ),
  );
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
    this.coins = 18,
    this.duration = const Duration(milliseconds: 1800),
  });

  final int coins;
  final Duration duration;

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
        delay: ((i * 53) % 40) / 100,
        size: 14 + (i * 7) % 12,
        spin: i.isEven ? 1 : -1,
      ),
  ];
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && Motion.on(context)) {
      _started = true;
      _controller.forward();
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
      final radius = drop.size / 2;
      canvas
        ..drawCircle(
          Offset.zero,
          radius,
          Paint()..color = BetSafeColors.yellow.withValues(alpha: alpha),
        )
        ..drawCircle(
          Offset.zero,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = radius * .18
            ..color = const Color(0xFFB9772F).withValues(alpha: alpha),
        )
        ..drawCircle(
          Offset.zero,
          radius * .5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = radius * .12
            ..color = const Color(0xFFFFF1B8).withValues(alpha: alpha * .8),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_CoinShowerPainter oldDelegate) =>
      oldDelegate.drops != drops;
}
