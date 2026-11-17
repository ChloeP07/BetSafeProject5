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
  Widget build(BuildContext context) => DetailPage(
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
        for (final entry in nflTeamCodes.entries) ...[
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
