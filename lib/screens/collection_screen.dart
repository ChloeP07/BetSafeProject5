import 'package:flutter/material.dart';

import '../models/card_rarity.dart';
import '../models/demo_state.dart';
import '../services/betsafe_api.dart';
import '../theme.dart';
import '../widgets/collectible_card.dart';
import '../widgets/count_chip.dart';
import '../widgets/motion.dart';
import '../widgets/shared.dart';
import '../widgets/sports_ui.dart';
import 'trade_screen.dart';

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
        Row(
          children: [
            Expanded(
              child: Text(
                'Collection',
                style: text.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _TradeButton(
              api: widget.api,
              waiting: state.trades.where((trade) => trade.incoming).length,
            ),
          ],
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

/// Opens the trade screen. A count shows how many offers are waiting for
/// this player to answer.
class _TradeButton extends StatelessWidget {
  const _TradeButton({required this.api, required this.waiting});
  final BetSafeApi api;
  final int waiting;

  @override
  Widget build(BuildContext context) => Badge.count(
    count: waiting,
    isLabelVisible: waiting > 0,
    backgroundColor: BetSafeColors.yellow,
    textColor: BetSafeColors.ink,
    child: FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: BetSafeColors.ink,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => TradeScreen(api: api)),
      ),
      icon: const Icon(Icons.swap_horiz),
      label: Semantics(
        label: waiting == 0
            ? 'Trade'
            : 'Trade, $waiting ${waiting == 1 ? 'offer' : 'offers'} waiting',
        child: const ExcludeSemantics(child: Text('Trade')),
      ),
    ),
  );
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
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        CountChip(
          name: 'All',
          count: collection.length,
          selected: shown == null,
          onSelected: () => onSelected(null),
        ),
        for (final rarity in CardRarity.values.reversed)
          CountChip(
            name: rarity.label,
            count: count(rarity),
            selected: shown == rarity,
            onSelected: () => onSelected(rarity),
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
