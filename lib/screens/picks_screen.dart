import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../models/demo_state.dart';
import '../services/betsafe_api.dart';
import '../theme.dart';
import '../widgets/coins.dart';
import '../widgets/motion.dart';
import '../widgets/shared.dart';
import '../widgets/sports_ui.dart';
import 'game_screen.dart';

enum _PickFilter {
  all('All picks'),
  pending('Pending'),
  won('Won'),
  lost('Lost'),
  refunded('Refunded');

  const _PickFilter(this.label);
  final String label;

  bool matches(Pick pick) => this == all || pick.status == name;
}

class PicksScreen extends StatefulWidget {
  const PicksScreen({super.key, required this.api});
  final BetSafeApi api;

  @override
  State<PicksScreen> createState() => _PicksScreenState();
}

class _PicksScreenState extends State<PicksScreen> {
  _PickFilter filter = _PickFilter.all;

  @override
  Widget build(BuildContext context) {
    final api = widget.api;
    final state = api.state!;
    final visiblePicks = state.picks.reversed.where(filter.matches);
    final text = Theme.of(context).textTheme;
    return PageBody(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'My picks',
                style: text.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (state.picks.isNotEmpty)
              PopupMenuButton<_PickFilter>(
                tooltip: filter == _PickFilter.all
                    ? 'Filter picks by outcome'
                    : 'Pick outcome: ${filter.label}',
                icon: Icon(
                  filter == _PickFilter.all
                      ? Icons.filter_list
                      : Icons.filter_alt,
                ),
                initialValue: filter,
                onSelected: (value) => setState(() => filter = value),
                itemBuilder: (_) => [
                  for (final option in _PickFilter.values)
                    CheckedPopupMenuItem(
                      value: option,
                      checked: filter == option,
                      child: Text(option.label),
                    ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusPill(
              '${state.picks.where((p) => p.status == 'pending').length} pending',
              background: BetSafeColors.yellow,
              color: BetSafeColors.onAccent,
            ),
            StatusPill(
              '${state.picks.where((p) => p.status == 'won').length} won',
              background: BetSafeColors.soft,
              color: BetSafeColors.ink,
            ),
            StatusPill(
              '${state.picks.where((p) => p.status == 'lost').length} lost',
              background: BetSafeColors.loss,
              color: BetSafeColors.lossInk,
            ),
            StatusPill(
              '${state.picks.where((p) => p.status == 'refunded').length} refunded',
              background: BetSafeColors.soft,
              color: BetSafeColors.ink,
            ),
          ],
        ),
        if (state.picks.isEmpty)
          const EmptyMessage(
            title: 'No picks yet',
            message: 'Open Games and choose a team to make your first pick.',
            icon: Icons.bookmark_border,
          )
        else if (visiblePicks.isEmpty) ...[
          const EmptyMessage(
            title: 'No picks match this outcome',
            message: 'Show all picks to return to your pick history.',
            icon: Icons.filter_list,
          ),
          TextButton(
            onPressed: () => setState(() => filter = _PickFilter.all),
            child: const Text('Show all picks'),
          ),
        ],
        const SizedBox(height: 20),
        for (final (index, pick) in visiblePicks.indexed) ...[
          Enter(
            key: ValueKey('pick-${pick.gameId}'),
            index: index,
            child: _PickCard(api: api, pick: pick),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

/// One pick on My picks: its matchup, with the pick below. A game that has
/// left the server's data shows the pick on its own instead of failing.
class _PickCard extends StatelessWidget {
  const _PickCard({required this.api, required this.pick});
  final BetSafeApi api;
  final Pick pick;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final game = api.state!.gameById(pick.gameId);
    final footer = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your pick',
                    style: text.bodySmall?.copyWith(color: BetSafeColors.muted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    pick.team,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            StatusPill(
              pick.status == 'won'
                  ? 'Won'
                  : pick.status == 'lost'
                  ? 'Lost'
                  : pick.status == 'refunded'
                  ? 'Refunded'
                  : 'Pending',
              // Solid fills with white text, so a result stands out.
              background: pick.status == 'lost'
                  ? BetSafeColors.lossInk
                  : pick.status == 'won'
                  ? BetSafeColors.green
                  : pick.status == 'pending'
                  ? BetSafeColors.yellow
                  : BetSafeColors.soft,
              color: pick.status == 'lost' || pick.status == 'won'
                  ? Colors.white
                  : BetSafeColors.ink,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _CoinRow(pick: pick),
        const SizedBox(height: 16),
        FButton(
          size: .lg,
          onPress: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => GameScreen(api: api, gameId: pick.gameId),
            ),
          ),
          child: const ButtonLabel('View pick'),
        ),
      ],
    );
    if (game == null) {
      return SportsPanel(
        solid: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'This game is no longer in the schedule.',
              style: text.bodySmall?.copyWith(color: BetSafeColors.muted),
            ),
            const SizedBox(height: 12),
            footer,
          ],
        ),
      );
    }
    // Solid white cards read clearly on the paper background; the result
    // pill carries the outcome color instead of a pale tint.
    return MatchTicket(game: game, solid: true, footer: footer);
  }
}

/// What a pick put in and got back, side by side with coin icons. A win also
/// shows the coins gained on top of the stake.
class _CoinRow extends StatelessWidget {
  const _CoinRow({required this.pick});
  final Pick pick;

  @override
  Widget build(BuildContext context) {
    final (label, amount) = switch (pick.status) {
      // The pill above already says won, lost or refunded.
      'won' || 'refunded' => ('Returned', pick.payout),
      'lost' => ('Returned', 0),
      // A win returns twice the stake, the same demo rule the server uses.
      _ => ('If it wins', pick.stake * 2),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BetSafeColors.dusk,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BetSafeColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: CoinStat(label: 'Staked', amount: pick.stake),
          ),
          Expanded(
            child: CoinStat(
              label: label,
              amount: amount,
              color: pick.status == 'lost'
                  ? BetSafeColors.lossInk
                  : BetSafeColors.ink,
            ),
          ),
          if (pick.status == 'won')
            CoinStat(
              label: 'Gained',
              amount: pick.payout - pick.stake,
              prefix: '+',
              color: BetSafeColors.green,
            ),
        ],
      ),
    );
  }
}
