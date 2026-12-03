import 'dart:async';

import 'package:flutter/material.dart';

import '../models/demo_state.dart';
import '../models/favorite_team.dart';
import '../models/favorite_team_options.dart';
import '../models/leagues.dart';
import '../services/favorite_teams_store.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/shared.dart';
import '../widgets/sports_ui.dart';

class FavoriteTeamsScreen extends StatefulWidget {
  const FavoriteTeamsScreen({super.key, this.store, this.games = const []});
  final FavoriteTeamsStore? store;
  final List<Game> games;

  @override
  State<FavoriteTeamsScreen> createState() => _FavoriteTeamsScreenState();
}

class _FavoriteTeamsScreenState extends State<FavoriteTeamsScreen> {
  late final FavoriteTeamsStore store;
  List<FavoriteTeam> favorites = const [];
  bool loading = true;
  bool saving = false;
  String? error;
  final search = TextEditingController();
  bool savedOnly = false;
  League? selectedLeague;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _clearFilters() => setState(() {
    search.clear();
    savedOnly = false;
    selectedLeague = null;
  });

  @override
  void initState() {
    super.initState();
    store = widget.store ?? FavoriteTeamsStore();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final saved = await store.load();
      if (mounted) setState(() => favorites = saved);
    } on Object catch (_) {
      if (mounted) {
        setState(() => error = 'Couldn’t load your favorite teams. Try again.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _toggle(FavoriteTeam team) =>
      _setFavorite(team, selected: !favorites.contains(team));

  Future<void> _setFavorite(FavoriteTeam team, {required bool selected}) async {
    if (loading || saving || error != null) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => saving = true);
    try {
      final saved = selected ? await store.add(team) : await store.remove(team);
      if (mounted) setState(() => favorites = saved);
    } on Object catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Couldn’t save that change. Try again.'),
          action: SnackBarAction(
            label: 'Try again',
            onPressed: () => _setFavorite(team, selected: selected),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = search.text.trim().toLowerCase();
    final teams = favoriteTeamOptions(widget.games, favorites).where((option) {
      return option.matchesSearch(query) &&
          (!savedOnly || favorites.contains(option.team)) &&
          (selectedLeague == null || selectedLeague == option.league);
    }).toList();
    final emptyMessage = query.isNotEmpty
        ? 'No teams match your search.'
        : savedOnly
        ? selectedLeague == null
              ? 'No saved teams yet. Add a star from the full list.'
              : 'No saved teams in ${selectedLeague!.label} yet.'
        : selectedLeague == null
        ? 'No teams available yet.'
        : 'No ${selectedLeague!.label} teams in the loaded schedule yet.';
    return DetailPage(
      title: 'Favorite teams',
      children: [
        Semantics(
          header: true,
          child: Text(
            'Your teams',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Tap a star to save a team. Lists include recent and upcoming games.',
        ),
        const SizedBox(height: 16),
        if (loading)
          const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Loading favorite teams',
            ),
          )
        else if (error != null)
          Column(
            children: [
              Semantics(liveRegion: true, child: Text(error!)),
              TextButton(onPressed: _load, child: const Text('Try again')),
            ],
          )
        else ...[
          Semantics(
            liveRegion: true,
            child: Text(
              saving
                  ? 'Saving favorite teams…'
                  : favorites.isEmpty
                  ? 'No favorites yet'
                  : '${favorites.length} favorite${favorites.length == 1 ? '' : 's'} saved',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: search,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Search teams',
              hintText: 'Team, city, or abbreviation',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () => setState(search.clear),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                label: 'Filter by league',
                child: DropdownButton<League>(
                  isExpanded: true,
                  value: selectedLeague,
                  hint: const Text('All leagues'),
                  onChanged: (value) => setState(() => selectedLeague = value),
                  items: [
                    const DropdownMenuItem(child: Text('All leagues')),
                    for (final league in League.values)
                      DropdownMenuItem(
                        value: league,
                        child: Text(league.label, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                ),
              ),
              FilterChip(
                label: const Text('Saved only'),
                selected: savedOnly,
                onSelected: (value) => setState(() => savedOnly = value),
                materialTapTargetSize: MaterialTapTargetSize.padded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (teams.isEmpty) ...[
            Semantics(liveRegion: true, child: Text(emptyMessage)),
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Show all teams'),
            ),
          ],
          for (final league in League.values)
            if (teams.any((option) => option.league == league)) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Semantics(
                  header: true,
                  child: Text(
                    league.label,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              for (final option in teams.where(
                (option) => option.league == league,
              )) ...[
                Builder(
                  builder: (context) {
                    final team = option.team;
                    final selected = favorites.contains(team);
                    return GlassPanel(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          // The name beside it says the same thing, so the
                          // badge's letters are not read out a second time.
                          ExcludeSemantics(
                            child: TeamBadge(
                              team: team.name,
                              size: 44,
                              league: league,
                              code: option.code,
                              logoUrl: option.logoUrl,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(team.name)),
                          IconButton(
                            key: ValueKey('favorite-${team.id}'),
                            tooltip:
                                '${selected ? 'Remove' : 'Add'} ${team.name} ${selected ? 'from' : 'to'} favorites',
                            isSelected: selected,
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: saving ? null : () => _toggle(team),
                            icon: const Icon(Icons.star_border_rounded),
                            selectedIcon: const Icon(Icons.star_rounded),
                            color: selected
                                ? BetSafeColors.brownStrong
                                : BetSafeColors.muted,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ],
        ],
      ],
    );
  }
}
