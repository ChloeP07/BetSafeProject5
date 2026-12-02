import 'package:flutter/material.dart';

import '../theme.dart';

/// The balance now and, once a stake is chosen, what it would be after the
/// pick. For a light panel. The server debits the stake and has the final word.
class BalancePreview extends StatelessWidget {
  const BalancePreview({super.key, required this.coins, required this.stake});
  final int coins;

  /// The chosen stake, or null when none fits.
  final int? stake;

  @override
  Widget build(BuildContext context) {
    final insufficient = stake != null && stake! > coins;
    final rows = [
      ('Balance now', '$coins coins'),
      if (stake case final value? when value > 0 && value <= coins)
        ('After this pick', '${coins - value} coins'),
      if (stake case final value? when value > 0 && value <= coins)
        ('Stake cost', '$value coins deducted'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stake != null && stake! <= 0)
          const Text('Choose a positive stake'),
        if (insufficient)
          const Text('Not enough coins for this stake'),
        for (final (label, amount) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: MergeSemantics(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: BetSafeColors.muted),
                  ),
                  Text(
                    amount,
                    style: const TextStyle(
                      color: BetSafeColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
