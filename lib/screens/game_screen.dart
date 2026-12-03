import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../models/game_time.dart';
import '../services/betsafe_api.dart';
import '../theme.dart';
import '../widgets/coins.dart';
import '../widgets/motion.dart';
import '../widgets/shared.dart';
import '../widgets/sports_ui.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({super.key, required this.api, required this.gameId});

  final BetSafeApi api;
  final String gameId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: api,
    builder: (context, _) {
      final state = api.state;
      final game = state?.gameById(gameId);
      if (game == null) {
        return DetailPage(
          title: 'Game details',
          children: [
            const EmptyMessage(
              title: 'Game unavailable',
              message: 'This game is no longer in the current schedule. Your saved picks are still in My picks.',
              icon: Icons.event_busy_outlined,
            ),
            if (api.error != null)
              ServerError(
                message: api.error!,
                onRetry: api.busy ? null : api.refresh,
              ),
            FButton(
              onPress: api.busy ? null : api.refresh,
              child: ButtonLabel(
                api.busy ? 'Checking scores…' : 'Refresh scores',
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to games'),
            ),
          ],
        );
      }
      final pick = state!.pickFor(gameId);
      final text = Theme.of(context).textTheme;
      final feedNotice = api.state!.nfl.description;

      final finalGame =
          game.status == 'final' || (pick != null && pick.status != 'pending');

      return DetailPage(
        title: finalGame ? 'Result' : 'Game details',
        children: [
          Enter(child: MatchTicket(game: game)),
          if (game.status == 'final' &&
              game.homeScore != null &&
              game.homeScore == game.awayScore)
            const Text('Final result: Tie'),
          if (game.status == 'final' &&
              game.homeScore != null &&
              game.awayScore != null &&
              game.homeScore != game.awayScore)
            Text(
              'Winner: ${game.homeScore! > game.awayScore! ? game.home : game.away}',
            ),
          if (game.status == 'final' &&
              (game.homeScore == null || game.awayScore == null))
            const Text('Final score unavailable'),
          const SizedBox(height: 24),

          if (pick != null) ...[
            Enter(
              index: 1,
              child: _WinCelebration(
                won: finalGame && pick.status == 'won',
                child: SportsPanel(
                color: pick.status == 'lost'
                    ? BetSafeColors.loss
                    : pick.status == 'won'
                    ? BetSafeColors.mint
                    : Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // project05's success check celebrates a win.
                        if (pick.status == 'won') ...const [
                          GlassLottie('success', size: 40),
                          SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your pick: ${pick.team}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                pick.status == 'won'
                                    ? 'Won'
                                    : pick.status == 'lost'
                                    ? 'Lost'
                                    : pick.status == 'refunded'
                                    ? 'Refunded'
                                    : 'Pending',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1,
                                  color: pick.status == 'won'
                                      ? BetSafeColors.green
                                      : pick.status == 'lost'
                                      ? BetSafeColors.lossInk
                                      : BetSafeColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Text(
                      '${pick.stake} virtual coins staked',
                      style: const TextStyle(color: BetSafeColors.muted),
                    ),

                    if (finalGame && pick.status == 'pending') ...[
                      const SizedBox(height: 24),
                      const Text(
                        'Result pending',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'The game has ended. Your coins will update when your pick is settled.',
                      ),
                    ] else if (finalGame) ...[
                      const SizedBox(height: 24),
                      Text(
                        pick.status == 'refunded'
                            ? 'Your stake was returned.'
                            : pick.status == 'won'
                            ? 'You won'
                            : 'You lost',
                        style: text.headlineSmall?.copyWith(
                          color: BetSafeColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (pick.status == 'won') ...[
                        // The coins count up to what came back.
                        CoinCountUp(amount: pick.payout),
                        const SizedBox(height: 6),
                        Text(
                          'coins returned, ${pick.payout - pick.stake} more than you staked',
                          style: const TextStyle(color: BetSafeColors.muted),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        pick.status == 'refunded'
                            ? '${pick.payout} coins refunded for a tie or canceled game.'
                            : pick.status == 'won'
                            ? 'You earned a team card. Find it in Collection.'
                            : 'Your stake was spent. Only virtual coins were at play.',
                        style: const TextStyle(height: 1.5),
                      ),
                    ],
                  ],
                ),
              ),
              ),
            ),
          ],

          if (api.error != null)
            ServerError(
              message: api.error!,
              onRetry: api.busy ? null : api.refresh,
            ),

          const SizedBox(height: 24),

          if (!finalGame && pick != null && game.isSimulation) ...[
            const Text('Play through a simulated game to see your result.'),
            const SizedBox(height: 16),
            FButton(
              size: .lg,
              onPress: api.busy ? null : () => api.advance(gameId),
              child: ButtonLabel(
                api.busy
                    ? 'Updating…'
                    : game.status == 'scheduled'
                    ? 'Start simulation'
                    : 'Finish simulation',
              ),
            ),
          ],

          if (!game.isSimulation) ...[
            if (api.state!.nfl.fetchedAt case final fetchedAt?) ...[
              Text(
                updatedAgo(fetchedAt).replaceFirst('Updated', 'Last checked'),
                style: text.bodySmall?.copyWith(color: BetSafeColors.muted),
              ),
              const SizedBox(height: 12),
            ],
            if (feedNotice != null) ...[
              Text(feedNotice, style: text.bodySmall),
              const SizedBox(height: 12),
            ],
            FButton(
              variant: .outline,
              size: .lg,
              onPress: api.busy ? null : api.refresh,
              child: ButtonLabel(
                api.busy ? 'Checking scores…' : 'Refresh scores',
              ),
            ),
            const SizedBox(height: 16),
          ],

          if (finalGame && pick?.status == 'pending' && game.isSimulation)
            FButton(
              variant: .outline,
              onPress: api.busy ? null : api.refresh,
              child: const ButtonLabel('Refresh settlement'),
            ),
          if (finalGame)
            FButton(
              size: .lg,
              onPress: () => Navigator.of(context).pop(),
              child: const ButtonLabel('Done'),
            ),
        ],
      );
    },
  );
}

/// Lays falling coins over [child] when a pick has just been won.
class _WinCelebration extends StatelessWidget {
  const _WinCelebration({required this.won, required this.child});
  final bool won;
  final Widget child;

  @override
  Widget build(BuildContext context) => won
      ? Stack(
          children: [
            child,
            const Positioned.fill(child: CoinShower()),
          ],
        )
      : child;
}
