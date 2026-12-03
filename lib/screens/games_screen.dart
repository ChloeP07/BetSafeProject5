import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forui/forui.dart';

import '../models/demo_state.dart';
import '../models/favorite_team.dart';
import '../models/favorite_team_options.dart';
import '../models/game_list.dart';
import '../models/game_status.dart';
import '../models/game_time.dart';
import '../models/leagues.dart';
import '../models/nfl_teams.dart';
import '../models/pick_rules.dart';
import '../models/week_schedule.dart';
import '../services/betsafe_api.dart';
import '../services/favorite_teams_store.dart';
import '../theme.dart';
import '../widgets/coins.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/shared.dart';
import '../widgets/side_panel.dart';
import '../widgets/sports_ui.dart';
import 'favorite_teams_screen.dart';
import 'game_screen.dart';
import 'pick_screen.dart';

const _ink = BetSafeColors.ink;
const _yellow = BetSafeColors.yellow;
const _muted = BetSafeColors.muted;

TextStyle _type(double size, double weight, [Color color = _ink]) => TextStyle(
  fontFamily: 'Inter',
  fontSize: size,
  color: color,
  fontVariations: [FontVariation('wght', weight)],
);

class GamesScreen extends StatefulWidget {
  const GamesScreen({
    super.key,
    required this.api,
    this.favoritesStore,
    this.searchController,
    this.onSignOut,
  });
  final BetSafeApi api;
  final FavoriteTeamsStore? favoritesStore;

  /// Holds the team search. Pass one from a parent that outlives this screen
  /// to keep the search when the player leaves the Games tab and comes back.
  final TextEditingController? searchController;

  /// Switches to another player from the profile panel. Null hides it.
  final VoidCallback? onSignOut;

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  DateTime? selectedDay;
  bool? demo;

  /// The sport shown, or null for every sport.
  League? league;
  late final TextEditingController search =
      widget.searchController ?? TextEditingController();

  /// A search kept from an earlier visit opens with the field showing, so
  /// the player can see why the list is filtered.
  late bool showSearch = search.text.isNotEmpty;
  GameFilter statusFilter = GameFilter.all;
  late final Timer clock;
  FavoriteTeamsStore? _favoritesStore;
  List<FavoriteTeam> favorites = const [];
  bool favoriteGamesOnly = false;
  bool loadingFavorites = false;

  FavoriteTeamsStore get favoritesStore =>
      _favoritesStore ??= widget.favoritesStore ?? FavoriteTeamsStore();

  Future<void> _filterFavorites(bool selected) async {
    if (loadingFavorites) return;
    if (!selected) {
      setState(() => favoriteGamesOnly = false);
      return;
    }
    setState(() => loadingFavorites = true);
    try {
      final saved = await favoritesStore.load();
      if (!mounted) return;
      setState(() {
        favorites = saved;
        favoriteGamesOnly = true;
      });
    } on Object catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t load favorites. Try again.')),
      );
    } finally {
      if (mounted) setState(() => loadingFavorites = false);
    }
  }

  Future<void> _manageFavorites() async {
    try {
      final store = favoritesStore;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              FavoriteTeamsScreen(games: widget.api.state!.games, store: store),
        ),
      );
      if (mounted && favoriteGamesOnly) await _filterFavorites(true);
    } on Object catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t open favorites. Try again.')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    // Keeps kickoff countdowns and "Updated N min ago" current.
    clock = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    clock.cancel();
    if (widget.searchController == null) search.dispose();
    super.dispose();
  }

  /// Switches between days and Demo games. A team search stays until the
  /// player clears it, so searching LSU keeps showing only LSU.
  void _showList({DateTime? day, required bool isDemo}) => setState(() {
    demo = isDemo;
    if (day != null) selectedDay = day;
  });

  /// Change the league without discarding the player's team search.
  void _showLeague(League? value) => setState(() {
    league = value;
    demo = false;
  });

  void _clearFilters() => setState(search.clear);

  static String _initial(String name) =>
      name.trim().isEmpty ? 'P' : name.trim()[0].toUpperCase();

  /// The profile side panel: the player, their coins, and where to go next.
  Future<void> _openProfile(DemoState state) => showSidePanel<void>(
    context,
    builder: (panel) {
      void go(VoidCallback action) {
        Navigator.of(panel).pop();
        action();
      }

      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: 'Close menu',
              onPressed: () => Navigator.of(panel).pop(),
              icon: const Icon(Icons.close, color: _ink),
            ),
          ),
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: _ink,
                child: Text(
                  _initial(state.playerName),
                  style: _type(26, 800, _yellow),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  state.playerName,
                  style: _type(22, 800),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: BetSafeColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CoinStat(label: 'Balance', amount: state.coins),
                const SizedBox(height: 12),
                Text(
                  '${state.dailyRemaining} coins left to stake today',
                  style: _type(14, 600, _muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final (icon, label, action) in [
            (Icons.star_rounded, 'Favorite teams', () => unawaited(_manageFavorites())),
            (Icons.sports_esports_outlined, 'Demo games', () => _showList(isDemo: true)),
          ])
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              minTileHeight: 56,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              leading: Icon(icon, color: _ink),
              title: Text(label, style: _type(17, 700)),
              trailing: const Icon(Icons.chevron_right, color: _muted),
              onTap: () => go(action),
            ),
          if (widget.onSignOut case final signOut?) ...[
            const Divider(height: 32),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              minTileHeight: 56,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              leading: const Icon(Icons.swap_horiz, color: _ink),
              title: Text('Switch player', style: _type(17, 700)),
              onTap: () => go(signOut),
            ),
          ],
        ],
      );
    },
  );

  void _open(Game game, {String? team}) {
    final api = widget.api;
    if (api.busy) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => api.state!.pickFor(game.id) == null && game.canPick
            ? PickScreen(api: api, gameId: game.id, initialTeam: team)
            : GameScreen(api: api, gameId: game.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = widget.api;
    final state = api.state!;
    final now = DateTime.now();
    // Only the chosen sport, in both the live and the demo lists.
    final inLeague = state.games
        .where(
          (game) =>
              (league == null || game.league == league) &&
              (!favoriteGamesOnly || isFavoriteGame(game, favorites)),
        )
        .toList();
    final realGames = gamesForSource(inLeague, simulation: false);
    final gamesPerDay = <DateTime, int>{};
    for (final game
        in realGames
            .where(statusFilter.matches)
            .where((game) => matchesTeamSearch(game, search.text))) {
      final kickoff = game.kickoff;
      if (kickoff == null) continue;
      final day = calendarDay(kickoff.toLocal());
      gamesPerDay.update(day, (count) => count + 1, ifAbsent: () => 1);
    }
    final isDemo = demo ?? !state.nfl.configured;
    final activeDay = selectedDay ?? calendarDay(now);
    final days = weekDays(weekStart(activeDay));
    final listGames = isDemo
        ? gamesForSource(inLeague, simulation: true)
        : (realGames
              .where(
                (game) =>
                    game.kickoff != null &&
                    DateUtils.isSameDay(game.kickoff!.toLocal(), activeDay),
              )
              .toList()
            ..sort(compareGames));
    final matchingSearch = listGames.where(
      (game) => matchesTeamSearch(game, search.text),
    );
    final shown = matchingSearch.where(statusFilter.matches).toList();
    final sections = groupGames(shown);
    final nextGame = nextScheduledGame(
      realGames
          .where(statusFilter.matches)
          .where((game) => matchesTeamSearch(game, search.text)),
      activeDay,
      now,
    );
    final locale = MaterialLocalizations.of(context);
    final dayName = const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][activeDay.weekday - 1];
    final nextLabel = search.text.trim().isEmpty
        ? 'View next ${league?.label ?? 'scheduled'} game'
        : 'View next matching${league == null ? '' : ' ${league!.label}'} game';
    final walletNotice = noStakeMessage(
      coins: state.coins,
      dailyRemaining: state.dailyRemaining,
    );

    Widget ticket(Game game) => _GameCard(
      game: game,
      showLeague: league == null,
      pick: state.pickFor(game.id),
      now: now,
      onOpen: api.busy ? null : (team) => _open(game, team: team),
    );

    // Each block rises in after the one above it.
    var order = 0;
    Widget enter(Widget child) => Enter(index: order++, child: child);

    return RefreshIndicator(
      color: BetSafeColors.onAccent,
      backgroundColor: _yellow,
      onRefresh: api.refresh,
      child: PageBody(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          enter(
            Row(
              children: [
                IconButton(
                  tooltip: 'Profile menu',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: () => unawaited(_openProfile(state)),
                  icon: CircleAvatar(
                    radius: 21,
                    backgroundColor: _ink,
                    child: Text(
                      _initial(state.playerName),
                      style: _type(18, 800, _yellow),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hey, ${state.playerName}',
                        style: _type(12, 600, _muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text('Games', style: _type(26, 800)),
                    ],
                  ),
                ),
                _CoinChip(state: state),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey(
                    'league-${isDemo ? 'demo' : league?.name ?? 'all'}',
                  ),
                  initialValue: isDemo ? 'demo' : league?.name ?? 'all',
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                    ),
                  ),
                  isExpanded: true,
                  style: _type(15, 700),
                  items: [
                    const DropdownMenuItem(
                      value: 'all',
                      child: Text('All sports'),
                    ),
                    for (final option in League.values)
                      DropdownMenuItem(
                        value: option.name,
                        child: Text(
                          '${option.sport} · ${option.label}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    const DropdownMenuItem(
                      value: 'demo',
                      child: Text('Demo games'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    if (value == 'demo') {
                      _showList(isDemo: true);
                    } else {
                      _showLeague(value == 'all' ? null : League.from(value));
                    }
                  },
                ),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<GameFilter>(
                tooltip: statusFilter == GameFilter.all
                    ? 'Filter by game status'
                    : 'Game status: ${statusFilter.label}',
                icon: Icon(
                  statusFilter == GameFilter.all
                      ? Icons.filter_list
                      : Icons.filter_alt,
                  color: _ink,
                ),
                initialValue: statusFilter,
                onSelected: (filter) => setState(() => statusFilter = filter),
                itemBuilder: (_) => [
                  for (final filter in GameFilter.values)
                    CheckedPopupMenuItem(
                      value: filter,
                      checked: statusFilter == filter,
                      child: Text(filter.label),
                    ),
                ],
              ),
              IconButton(
                tooltip: showSearch ? 'Close search' : 'Search teams',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  showSearch ? Icons.close : Icons.search,
                  color: _ink,
                ),
                onPressed: () => setState(() {
                  showSearch = !showSearch;
                  if (!showSearch) search.clear();
                }),
              ),
            ],
          ),
          if (showSearch) ...[
            const SizedBox(height: 10),
            FTextField(
              control: .managed(
                controller: search,
                onChange: (_) => setState(() {}),
              ),
              hint: 'Search teams',
              textInputAction: TextInputAction.search,
              clearable: (value) => value.text.isNotEmpty,
            ),
          ],
          const SizedBox(height: 10),
          if (!isDemo) ...[
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous week',
                  onPressed: () => _showList(
                    day: DateTime(
                      activeDay.year,
                      activeDay.month,
                      activeDay.day - 7,
                    ),
                    isDemo: false,
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: DateUtils.isSameDay(activeDay, now)
                      ? Text('This week', style: _type(18, 800))
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () =>
                                _showList(day: calendarDay(now), isDemo: false),
                            style: TextButton.styleFrom(
                              foregroundColor: _ink,
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                            ),
                            child: Text('Back to today', style: _type(14, 800)),
                          ),
                        ),
                ),
                Flexible(
                  child: Text(
                    '${locale.formatShortMonthDay(days.first)} – ${locale.formatShortMonthDay(days.last)}',
                    style: _type(12, 600, _muted),
                    textAlign: TextAlign.right,
                  ),
                ),
                IconButton(
                  tooltip: 'Next week',
                  onPressed: () => _showList(
                    day: DateTime(
                      activeDay.year,
                      activeDay.month,
                      activeDay.day + 7,
                    ),
                    isDemo: false,
                  ),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Row(
              children: [
                for (final day in days)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Semantics(
                        label:
                            '${locale.formatFullDate(day)}'
                            '${DateUtils.isSameDay(day, now) ? ', today' : ''}'
                            ', ${gamesPerDay[day] ?? 0} '
                            '${gamesPerDay[day] == 1 ? 'game' : 'games'}',
                        selected: DateUtils.isSameDay(activeDay, day),
                        child: TextButton(
                          key: ValueKey('day-${day.weekday}'),
                          onPressed: () => _showList(day: day, isDemo: false),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(44, 52),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            foregroundColor: _ink,
                            backgroundColor: DateUtils.isSameDay(activeDay, day)
                                ? _yellow
                                : Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: ExcludeSemantics(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FittedBox(
                                  child: Text(
                                    const [
                                      'Mon',
                                      'Tue',
                                      'Wed',
                                      'Thu',
                                      'Fri',
                                      'Sat',
                                      'Sun',
                                    ][day.weekday - 1],
                                    style: _type(12, 700),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: (gamesPerDay[day] ?? 0) > 0
                                        ? _ink
                                        : Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('All games')),
                ButtonSegment(value: true, label: Text('My teams')),
              ],
              selected: {favoriteGamesOnly},
              onSelectionChanged: loadingFavorites
                  ? null
                  : (values) => _filterFavorites(values.first),
              style: ButtonStyle(
                minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? _ink
                      : BetSafeColors.soft,
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? Colors.white
                      : _ink,
                ),
                side: const WidgetStatePropertyAll(BorderSide.none),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
          if (loadingFavorites)
            const LinearProgressIndicator(
              semanticsLabel: 'Loading your teams',
              color: BetSafeColors.brownStrong,
              backgroundColor: BetSafeColors.soft,
            ),
          if (walletNotice != null) ...[
            const SizedBox(height: 12),
            _Notice(icon: Icons.info_outline, message: walletNotice),
          ],
          if (!isDemo && state.nfl.hasProblem) ...[
            const SizedBox(height: 12),
            _Notice(
              icon: Icons.cloud_off,
              message:
                  state.nfl.description ??
                  'Scores may be out of date. Try refreshing.',
              action: 'Try again',
              onAction: api.busy ? null : api.refresh,
            ),
          ] else if (isDemo) ...[
            const SizedBox(height: 10),
            Text(
              'Simulation · sample games, scores and payouts.',
              style: _type(12, 600, _muted),
            ),
          ],
          const SizedBox(height: 18),
          if (shown.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                Text(isDemo ? 'Demo games' : dayName, style: _type(20, 800)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      gameCountLabel(shown.length),
                      style: _type(12, 600, _muted),
                    ),
                    if (!isDemo && state.nfl.fetchedAt != null)
                      Text(
                        updatedAgo(state.nfl.fetchedAt!, now: now),
                        style: _type(11, 600, _muted),
                      ),
                  ],
                ),
              ],
            ),
          const SizedBox(height: 10),
          if (shown.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Column(
                children: [
                  Text(
                    matchingSearch.isNotEmpty
                        ? 'No games match this status'
                        : search.text.trim().isNotEmpty
                        ? isDemo
                              ? 'No demo games match your search'
                              : 'No matching games on $dayName'
                        : favoriteGamesOnly && favorites.isEmpty
                        ? 'No saved teams yet'
                        : isDemo
                        ? 'No demo games available'
                        : 'No games on $dayName',
                    style: _type(20, 800),
                    textAlign: TextAlign.center,
                  ),
                  if (favoriteGamesOnly && favorites.isEmpty)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: _ink,
                        minimumSize: const Size(44, 48),
                      ),
                      onPressed: _manageFavorites,
                      child: const Text('Choose your teams'),
                    )
                  else if (matchingSearch.isNotEmpty)
                    TextButton(
                      onPressed: () =>
                          setState(() => statusFilter = GameFilter.all),
                      child: const Text('Show any status'),
                    )
                  else if (search.text.trim().isNotEmpty)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: _ink,
                        minimumSize: const Size(44, 48),
                      ),
                      onPressed: _clearFilters,
                      child: const Text('Clear search'),
                    ),
                  if (!isDemo && nextGame != null)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: _ink,
                        minimumSize: const Size(44, 48),
                      ),
                      onPressed: () => _showList(
                        day: calendarDay(nextGame.kickoff!.toLocal()),
                        isDemo: false,
                      ),
                      child: Text('$nextLabel →'),
                    ),
                ],
              ),
            ),
          ],
          for (final (index, section) in sections.indexed) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(6, index == 0 ? 2 : 14, 0, 8),
              child: Row(
                children: [
                  // project05's pulse animation marks live games.
                  if (section.tone == GameTone.live) ...const [
                    GlassLottie('pulse', size: 28, loops: 3),
                    SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        section.tone == GameTone.open
                            ? 'Upcoming'
                            : section.title,
                        style: _type(16, 800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (final (gameIndex, game) in section.games.indexed) ...[
              if (gameIndex > 0) const SizedBox(height: 12),
              // Keyed by game, so a card that a filter or search
              // brings in rises in too.
              Enter(
                key: ValueKey('card-${game.id}'),
                index: gameIndex,
                child: ticket(game),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// A Forui alert with an optional action, such as Try again.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.message,
    this.action,
    this.onAction,
  });
  final IconData icon;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FAlert(icon: Icon(icon), title: Text(message)),
      if (action != null) ...[
        const SizedBox(height: 8),
        FButton(
          variant: .outline,
          size: .lg,
          onPress: onAction,
          child: ButtonLabel(action!),
        ),
      ],
    ],
  );
}

class _CoinChip extends StatelessWidget {
  const _CoinChip({required this.state});
  final DemoState state;

  @override
  Widget build(BuildContext context) {
    // The balance drops into place whenever it changes.
    Widget coins = Text(
      MaterialLocalizations.of(context).formatDecimal(state.coins),
      style: _type(15, 800),
      semanticsLabel: '${state.coins} virtual coins',
    );
    if (Motion.on(context)) {
      coins = coins
          .animate(key: ValueKey(state.coins))
          .fadeIn(duration: 250.ms)
          .slideY(
            begin: -.6,
            end: 0,
            duration: 450.ms,
            curve: Curves.easeOutBack,
          );
    }
    return GlassPanel(
      radius: 24,
      strong: true,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.toll_outlined, color: BetSafeColors.sand, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [coins],
            ),
          ),
        ],
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.game,
    required this.showLeague,
    required this.pick,
    required this.now,
    required this.onOpen,
  });
  final Game game;
  final bool showLeague;
  final Pick? pick;
  final DateTime now;
  final void Function(String?)? onOpen;

  @override
  Widget build(BuildContext context) {
    final away = _Club.fromGame(game, home: false);
    final home = _Club.fromGame(game, home: true);
    final isFinal = game.status == 'final';
    final isLive = game.status == 'live';
    final canPick = game.canPick && pick == null;
    final time = game.kickoff == null
        ? 'TBD'
        : MaterialLocalizations.of(context)
              .formatTimeOfDay(TimeOfDay.fromDateTime(game.kickoff!.toLocal()));
    final headline = isFinal
        ? 'Game ended'
        : isLive
        ? '${game.awayScore ?? '–'} : ${game.homeScore ?? '–'}'
        : game.isSimulation
        ? 'Demo'
        : time;
    final caption = isLive
        ? game.liveProgress ?? game.clock ?? 'Live'
        : game.tone == GameTone.waiting
        ? game.statusLabel
        : isFinal
        ? null
        : 'Upcoming';
    Widget pickButton(_Club club) => Expanded(
      child: FButton(
        size: .lg,
        onPress: onOpen == null ? null : () => onOpen!(club.name),
        child: ButtonLabel('Pick ${club.code}'),
      ),
    );
    return GlassPanel(
      dark: true,
      strong: true,
      radius: 20,
      padding: const EdgeInsets.all(14),
      onTap: onOpen == null ? null : () => onOpen!(null),
      child: Column(
        children: [
          if (showLeague) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                game.league.label,
                style: _type(12, 700, const Color(0xFFF3E4D4)),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Semantics(
            container: true,
            label: isFinal
                ? '${game.away} at ${game.home}. Game ended.'
                : game.matchupDescription,
            child: ExcludeSemantics(
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: away.badge(Colors.white, featured: false),
                  ),
                  Expanded(
                    flex: 5,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              headline,
                              style: _type(
                                isFinal ? 15 : 22,
                                900,
                                Colors.white,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          if (caption != null) ...[
                            const SizedBox(height: 5),
                            Text(
                              caption,
                              textAlign: TextAlign.center,
                              style: _type(12, 600, const Color(0xFFF3E4D4)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 5,
                    child: home.badge(Colors.white, featured: false),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (game.tone == GameTone.waiting && game.closedReason != null) ...[
            const SizedBox(height: 8),
            Text(
              game.closedReason!,
              textAlign: TextAlign.center,
              style: _type(12, 600, const Color(0xFFF3E4D4)),
            ),
          ],
          if (pick != null) ...[
            const SizedBox(height: 8),
            Text(
              '${nflTeamCode(pick!.team)} picked',
              style: _type(12, 700, _yellow),
            ),
          ],
          if (canPick)
            Sweep(
              trigger: game.id,
              child: Row(
                children: [
                  pickButton(away),
                  const SizedBox(width: 8),
                  pickButton(home),
                ],
              ),
            )
          else
            FButton(
              size: .lg,
              onPress: onOpen == null ? null : () => onOpen!(null),
              child: ButtonLabel(
                isFinal
                    ? 'See score'
                    : pick != null
                    ? 'View your pick'
                    : 'View game',
              ),
            ),
        ],
      ),
    );
  }
}

class _Club {
  const _Club(
    this.name,
    this.code,
    this.color,
    this.league,
    this.heroTag,
    this.logo,
  );
  final String name, code;
  final String? logo;
  final Color color;
  final League league;

  /// Shared with the game's other pages, so the badge flies between them.
  final String heroTag;

  factory _Club.fromGame(Game game, {required bool home}) {
    final name = home ? game.home : game.away;
    return _Club(
      name,
      nflTeamCode(name, home ? game.homeAbbreviation : game.awayAbbreviation),
      (home ? game.homeColor : game.awayColor) ?? nflTeamColor(name),
      game.league,
      TeamBadge.heroFor(game, home: home),
      home ? game.homeLogoUrl : game.awayLogoUrl,
    );
  }

  Widget badge(Color foreground, {required bool featured}) => Column(
    children: [
      TeamBadge(
        team: name,
        code: code,
        league: league,
        logoUrl: logo,
        heroTag: heroTag,
        size: featured ? 64 : 52,
      ),
      const SizedBox(height: 6),
      Text(
        featured || league.isCollege ? name : teamShortName(name),
        textAlign: TextAlign.center,
        style: _type(12, 700, foreground),
      ),
    ],
  );
}
