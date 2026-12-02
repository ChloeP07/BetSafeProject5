import 'package:flutter/material.dart';

import '../services/betsafe_api.dart';
import '../theme.dart';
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
      return PageBody(
        children: const [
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
        const SizedBox(height: 8),
        Text('${state.collection.length} cards earned'),
        if (state.collection.isNotEmpty)
          Text(
            '${state.collection.map((card) => card.team).toSet().length} unique teams',
          ),
        if (state.collection.isNotEmpty)
          Text(
            '${state.collection.map((card) => card.rarity).toSet().length} rarity types',
          ),
        const SizedBox(height: 24),
        if (state.collection.isEmpty)
          const EmptyMessage(
            title: 'No cards yet',
            message: 'Win a pick to earn a team card.',
            icon: Icons.layers_outlined,
          ),
        if (state.collection.isNotEmpty)
          const Text('Most recently added first'),
        const SizedBox(height: 20),
        for (final (index, card) in state.collection.reversed.indexed) ...[
          Enter(
            index: index,
            child: SportsPanel(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TeamBadge(team: card.team, size: 56),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card.team,
                          style: text.titleLarge?.copyWith(
                            color: BetSafeColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          card.name.trim().isEmpty ? 'Team reward' : card.name,
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          card.rarity,
                          semanticsLabel: 'Rarity: ${card.rarity}',
                          style: const TextStyle(color: BetSafeColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}
