import 'dart:async';

import 'package:flutter/material.dart';

import '../models/demo_state.dart';
import '../models/trading.dart';
import '../services/betsafe_api.dart';
import '../theme.dart';
import '../widgets/collectible_card.dart';
import '../widgets/shared.dart';

/// Trading cards with other players: offers to answer, offers to take back,
/// and a new offer of one of your cards for one of theirs.
class TradeScreen extends StatefulWidget {
  const TradeScreen({super.key, required this.api});
  final BetSafeApi api;

  @override
  State<TradeScreen> createState() => _TradeScreenState();
}

class _TradeScreenState extends State<TradeScreen> {
  String? traderId, giveId, getId;

  BetSafeApi get api => widget.api;

  Future<void> _send(Trader trader) async {
    final sent = await api.offerTrade(
      toPlayerId: trader.id,
      offerCardId: giveId!,
      wantCardId: getId!,
    );
    if (!sent || !mounted) return;
    setState(() => giveId = getId = null);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Offer sent to ${trader.name}.')));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: api,
    builder: (context, _) {
      final state = api.state;
      if (state == null) {
        return const DetailPage(
          title: 'Trade cards',
          children: [
            EmptyMessage(
              title: 'Trading unavailable',
              message: 'Return to this screen after your account loads.',
              icon: Icons.info_outline,
            ),
          ],
        );
      }
      final incoming = state.trades.where((trade) => trade.incoming).toList();
      final outgoing = state.trades.where((trade) => !trade.incoming).toList();
      final traders = state.traders.where((trader) => trader.cards.isNotEmpty);
      final trader = traders.where((item) => item.id == traderId).firstOrNull;
      final text = Theme.of(context).textTheme;
      Widget heading(String label) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        child: Semantics(
          header: true,
          child: Text(
            label,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      );
      return DetailPage(
        title: 'Trade cards',
        children: [
          if (api.error case final error?)
            ServerError(
              message: error,
              onRetry: api.busy ? null : api.refresh,
            ),
          if (incoming.isNotEmpty) ...[
            heading('Offers for you'),
            for (final trade in incoming)
              _OfferTile(
                trade: trade,
                summary:
                    '${trade.otherPlayer} offers ${_name(trade.offerCard)} for your ${_name(trade.wantCard)}.',
                actions: [
                  _Action(
                    'Accept',
                    filled: true,
                    onPressed: api.busy
                        ? null
                        : () => unawaited(
                            api.answerTrade(trade.id, TradeAnswer.accept),
                          ),
                  ),
                  _Action(
                    'Decline',
                    onPressed: api.busy
                        ? null
                        : () => unawaited(
                            api.answerTrade(trade.id, TradeAnswer.decline),
                          ),
                  ),
                ],
              ),
          ],
          if (outgoing.isNotEmpty) ...[
            heading('Your offers'),
            for (final trade in outgoing)
              _OfferTile(
                trade: trade,
                summary:
                    'You offered ${_name(trade.offerCard)} to ${trade.otherPlayer} for their ${_name(trade.wantCard)}.',
                actions: [
                  _Action(
                    'Cancel offer',
                    onPressed: api.busy
                        ? null
                        : () => unawaited(
                            api.answerTrade(trade.id, TradeAnswer.cancel),
                          ),
                  ),
                ],
              ),
          ],
          heading('Make an offer'),
          if (state.collection.isEmpty)
            const EmptyMessage(
              title: 'No cards to trade yet',
              message: 'Win a pick to earn a card, then come back to trade it.',
              icon: Icons.layers_outlined,
            )
          else if (traders.isEmpty)
            const EmptyMessage(
              title: 'No one to trade with yet',
              message:
                  'When another player signs in and wins a card, they show up here.',
              icon: Icons.group_outlined,
            )
          else ...[
            const Text('Trade with'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in traders)
                  ChoiceChip(
                    label: Text(option.name),
                    selected: option.id == traderId,
                    onSelected: (_) => setState(() {
                      traderId = option.id;
                      getId = null;
                    }),
                    showCheckmark: false,
                    selectedColor: BetSafeColors.yellow,
                    backgroundColor: BetSafeColors.soft,
                    side: BorderSide.none,
                    labelStyle: const TextStyle(
                      color: BetSafeColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Your card to give'),
            const SizedBox(height: 8),
            _CardPicker(
              cards: state.collection,
              selectedId: giveId,
              onPick: (id) => setState(() => giveId = id),
            ),
            if (trader != null) ...[
              const SizedBox(height: 20),
              Text('${trader.name}’s card to get'),
              const SizedBox(height: 8),
              _CardPicker(
                cards: trader.cards,
                selectedId: getId,
                onPick: (id) => setState(() => getId = id),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: BetSafeColors.ink,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed:
                  trader == null || giveId == null || getId == null || api.busy
                  ? null
                  : () => unawaited(_send(trader)),
              child: Text(api.busy ? 'Sending…' : 'Send offer'),
            ),
          ],
        ],
      );
    },
  );

  static String _name(Collectible? card) => card == null
      ? 'a card that is gone'
      : '${card.team} ${card.name}';
}

/// One open offer: the card given, an arrow, the card asked for, a sentence
/// saying what happens, and the buttons to answer.
class _OfferTile extends StatelessWidget {
  const _OfferTile({
    required this.trade,
    required this.summary,
    required this.actions,
  });
  final TradeOffer trade;
  final String summary;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: BetSafeColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (trade.offerCard case final card?)
              CollectibleCard(card: card, width: 110),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Icon(Icons.swap_horiz, color: BetSafeColors.ink, size: 32),
            ),
            if (trade.wantCard case final card?)
              CollectibleCard(card: card, width: 110),
          ],
        ),
        const SizedBox(height: 12),
        Text(summary, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: actions,
        ),
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, {required this.onPressed, this.filled = false});
  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(120, 48)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
    return filled
        ? FilledButton(
            style: style.copyWith(
              backgroundColor: const WidgetStatePropertyAll(BetSafeColors.ink),
              foregroundColor: const WidgetStatePropertyAll(Colors.white),
            ),
            onPressed: onPressed,
            child: Text(label),
          )
        : OutlinedButton(
            style: style.copyWith(
              foregroundColor: const WidgetStatePropertyAll(BetSafeColors.ink),
            ),
            onPressed: onPressed,
            child: Text(label),
          );
  }
}

/// A sideways row of cards to choose one from. The chosen card gets a yellow
/// ring and a check, and screen readers hear it as selected.
class _CardPicker extends StatelessWidget {
  const _CardPicker({
    required this.cards,
    required this.selectedId,
    required this.onPick,
  });
  final List<Collectible> cards;
  final String? selectedId;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 120 * 340 / 232 + 16,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: cards.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (context, index) {
        final card = cards[index];
        final selected = card.id == selectedId;
        return Semantics(
          selected: selected,
          button: true,
          child: GestureDetector(
            key: ValueKey('pick-card-${card.id}'),
            onTap: () => onPick(card.id),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected ? BetSafeColors.yellow : Colors.transparent,
                  width: 4,
                ),
              ),
              child: Stack(
                children: [
                  CollectibleCard(card: card, width: 120),
                  if (selected)
                    const Positioned(
                      right: 6,
                      bottom: 6,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: BetSafeColors.yellow,
                        child: Icon(
                          Icons.check,
                          size: 18,
                          color: BetSafeColors.ink,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
