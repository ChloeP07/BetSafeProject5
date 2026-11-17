import 'package:flutter/material.dart';

import '../models/favorite_team.dart';
import '../models/nfl_teams.dart';
import '../services/favorite_teams_store.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/shared.dart';
import '../widgets/sports_ui.dart';

class FavoriteTeamsScreen extends StatefulWidget {
  const FavoriteTeamsScreen({super.key, this.store});
  final FavoriteTeamsStore? store;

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

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _clearFilters() => setState(() {
    search.clear();
    savedOnly = false;
  });

  @override
  void initState() {
    super.initState();
    store = widget.store ?? FavoriteTeamsStore();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final saved = await store.load();
      if (mounted) setState(() => favorites = saved);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Couldn’t load your favorite teams. Try again.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _toggle(FavoriteTeam team) async {
    if (loading || saving || error != null) return;
    setState(() => saving = true);
    try {
      final saved = favorites.contains(team)
          ? await store.remove(team)
          : await store.add(team);
      if (mounted) setState(() => favorites = saved);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t save that change. Try again.')),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = search.text.trim().toLowerCase();
    final teams = nflTeamCodes.entries.where((entry) {
      final matches =
          entry.key.toLowerCase().contains(query) ||
          entry.value.toLowerCase().contains(query);
      final saved = favorites.any(
        (team) =>
            team.league == 'nfl' && team.teamId == entry.value.toLowerCase(),
      );
      return matches && (!savedOnly || saved);
    }).toList();
    return DetailPage(
      title: 'Favorite teams',
      children: [
        Text('Your teams', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Tap a star to keep your favorites saved on this device.'),
        const SizedBox(height: 16),
        if (loading)
          const Center(child: CircularProgressIndicator())
        else if (error != null)
          Column(
            children: [
              Text(error!),
              TextButton(onPressed: _load, child: const Text('Try again')),
            ],
          )
        else ...[
          Text(
            favorites.isEmpty
                ? 'No favorites yet'
                : '${favorites.length} favorite${favorites.length == 1 ? '' : 's'} saved',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Search teams',
              hintText: 'Team, city, or abbreviation',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () => setState(() => search.clear()),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilterChip(
              label: const Text('Saved only'),
              selected: savedOnly,
              onSelected: (value) => setState(() => savedOnly = value),
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
          const SizedBox(height: 12),
          if (teams.isEmpty) ...[
            Text(
              savedOnly && query.isEmpty
                  ? 'No saved NFL teams yet. Add a star from the full list.'
                  : 'No teams match your search.',
            ),
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Show all teams'),
            ),
          ],
          for (final entry in teams) ...[
            Builder(
              builder: (context) {
                final team = FavoriteTeam(
                  league: 'nfl',
                  teamId: entry.value,
                  name: entry.key,
                );
                final selected = favorites.contains(team);
                return GlassPanel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      TeamBadge(team: team.name, size: 44),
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
    );
  }
}
