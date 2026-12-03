import 'package:flutter/material.dart';

import '../theme.dart';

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
