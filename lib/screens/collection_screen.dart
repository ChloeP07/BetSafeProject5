import 'package:flutter/material.dart';

import '../models/demo_state.dart';
import '../services/betsafe_api.dart';
import '../theme.dart';
import '../widgets/collectible_card.dart';
import '../widgets/motion.dart';
import '../widgets/shared.dart';
import '../widgets/sports_ui.dart';

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key, required this.api});
  final BetSafeApi api;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final state = api.state;
    if (state == null) {
      return const PageBody(
        children: [
          EmptyMessage(
            title: 'Collection unavailable',
            message: 'Return to this screen after your account loads.',
            icon: Icons.info_outline,
          ),
        ],
      );
    }
    return PageBody(
      children: [
        Text(
          'Collection',
          style: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 20),
        // Summary pills in the same style as My picks.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusPill(
              '${state.collection.length} cards earned',
              background: BetSafeColors.yellow,
              color: BetSafeColors.onAccent,
            ),
            if (state.collection.isNotEmpty) ...[
              StatusPill(
                '${state.collection.map((card) => card.team).toSet().length} teams',
                background: BetSafeColors.soft,
                color: BetSafeColors.ink,
              ),
              StatusPill(
                '${cardStacks(state.collection).where((stack) => stack.copies > 1).length} tradeable',
                background: BetSafeColors.soft,
                color: BetSafeColors.ink,
              ),
            ],
          ],
        ),
        const SizedBox(height: 24),
        if (state.collection.isEmpty)
          const EmptyMessage(
            title: 'No cards yet',
            message: 'Win a pick to earn a team card.',
            icon: Icons.layers_outlined,
          ),
        const SizedBox(height: 20),
        if (state.collection.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 16.0;
              final width = ((constraints.maxWidth - gap) / 2)
                  .clamp(120.0, 232.0)
                  .toDouble();
              final stacks = cardStacks(state.collection);
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final (index, stack) in stacks.indexed)
                    Enter(
                      index: index,
                      child: CollectibleCard(
                        card: stack.card,
                        copies: stack.copies,
                        width: width,
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

/// One card on screen with how many copies the player holds, newest first.
typedef CardStack = ({Collectible card, int copies});

/// Groups identical cards (same team, name and rarity) so duplicates show as
/// one card with a count. Each stack shows its newest copy.
List<CardStack> cardStacks(List<Collectible> collection) {
  final stacks = <String, CardStack>{};
  for (final card in collection.reversed) {
    final key = '${card.team}|${card.name}|${card.rarity}';
    final seen = stacks[key];
    stacks[key] = seen == null
        ? (card: card, copies: 1)
        : (card: seen.card, copies: seen.copies + 1);
  }
  return stacks.values.toList();
}
