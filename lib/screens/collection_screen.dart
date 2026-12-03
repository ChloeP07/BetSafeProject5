import 'package:flutter/material.dart';

import '../models/card_rarity.dart';
import '../models/demo_state.dart';
import '../services/betsafe_api.dart';
import '../theme.dart';
import '../widgets/collectible_card.dart';
import '../widgets/motion.dart';
import '../widgets/shared.dart';
import '../widgets/sports_ui.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key, required this.api});
  final BetSafeApi api;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  /// The rarity being shown, or null for every card.
  CardRarity? shown;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final state = widget.api.state;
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
        if (state.collection.isNotEmpty) ...[
          _RarityFilter(
            collection: state.collection,
            shown: shown,
            onSelected: (rarity) => setState(() => shown = rarity),
          ),
          const SizedBox(height: 20),
          for (final rarity in CardRarity.values.reversed)
            if (shown == null || shown == rarity)
              ..._section(context, rarity, state.collection),
        ],
      ],
    );
  }

  /// One rarity's heading and cards, rarest first. Empty unless the player
  /// has that rarity, except when it is the one chosen in the filter.
  List<Widget> _section(
    BuildContext context,
    CardRarity rarity,
    List<Collectible> collection,
  ) {
    final stacks = cardStacks(
      collection,
    ).where((stack) => CardRarity.from(stack.card.rarity) == rarity).toList();
    if (stacks.isEmpty) {
      return [
        if (shown == rarity)
          EmptyMessage(
            title: 'No ${rarity.label} cards yet',
            message: rarity.howToEarn,
            icon: Icons.layers_outlined,
          ),
      ];
    }
    return [
      Semantics(
        header: true,
        child: Text(
          '${rarity.label} cards',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
      ),
      const SizedBox(height: 12),
      _CardGrid(stacks: stacks),
      const SizedBox(height: 28),
    ];
  }
}

/// Cards two to a row, each up to the full mockup size.
class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.stacks});
  final List<CardStack> stacks;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 16.0;
      final width = ((constraints.maxWidth - gap) / 2)
          .clamp(120.0, 232.0)
          .toDouble();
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
  );
}

/// Chips that show every card or one rarity, each with its count.
class _RarityFilter extends StatelessWidget {
  const _RarityFilter({
    required this.collection,
    required this.shown,
    required this.onSelected,
  });
  final List<Collectible> collection;
  final CardRarity? shown;
  final ValueChanged<CardRarity?> onSelected;

  @override
  Widget build(BuildContext context) {
    int count(CardRarity rarity) => collection
        .where((card) => CardRarity.from(card.rarity) == rarity)
        .length;
    // The count sits in its own badge beside the name, so "Rare 1" reads
    // as a label and a number rather than one run of text.
    Widget chip(
      String name,
      int total, {
      required bool selected,
      CardRarity? rarity,
    }) => ChoiceChip(
      label: Semantics(
        label: '$name, $total ${total == 1 ? 'card' : 'cards'}',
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
                  '$total',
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
      onSelected: (_) => onSelected(rarity),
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
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chip('All', collection.length, selected: shown == null),
        for (final rarity in CardRarity.values.reversed)
          chip(
            rarity.label,
            count(rarity),
            selected: shown == rarity,
            rarity: rarity,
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
