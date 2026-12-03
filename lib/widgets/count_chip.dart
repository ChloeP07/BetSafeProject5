import 'package:flutter/material.dart';

import '../theme.dart';

/// A filter chip with a name and its count in a small badge, such as
/// "Rare" with "1". Yellow when selected. Screen readers hear "Rare, 1 card".
class CountChip extends StatelessWidget {
  const CountChip({
    super.key,
    required this.name,
    required this.count,
    required this.selected,
    required this.onSelected,
    this.noun = 'card',
  });

  final String name;
  final int count;
  final bool selected;
  final VoidCallback onSelected;

  /// What is being counted, for the spoken label ("card" or "pick").
  final String noun;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Semantics(
      label: '$name, $count $noun${count == 1 ? '' : 's'}',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(name),
            const SizedBox(width: 8),
            Container(
              key: ValueKey('count-$name'),
              constraints: const BoxConstraints(minWidth: 24),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: selected ? BetSafeColors.ink : Colors.white,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : BetSafeColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    selected: selected,
    onSelected: (_) => onSelected(),
    showCheckmark: false,
    selectedColor: BetSafeColors.yellow,
    backgroundColor: BetSafeColors.soft,
    side: BorderSide.none,
    labelStyle: const TextStyle(
      color: BetSafeColors.ink,
      fontWeight: FontWeight.w700,
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
}
