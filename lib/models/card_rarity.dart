import 'package:flutter/material.dart';

import 'demo_state.dart';

/// The four card rarities, from most to least common. Each one has its own
/// frame so a card's rarity shows at a glance.
enum CardRarity {
  starter(
    label: 'Starter',
    howToEarn: 'Win any pick.',
    frame: [Color(0xFF8A5A41), Color(0xFF694431), Color(0xFF4A2E20)],
    sheen: [],
    pill: Color(0xFFEFEDE8),
    pillInk: Color(0xFF302016),
  ),
  rare(
    label: 'Rare',
    howToEarn: 'Win 3 picks in a row.',
    frame: [
      Color(0xFFDCE6F4),
      Color(0xFF8FA9CF),
      Color(0xFFF4F8FD),
      Color(0xFF6F8DBA),
    ],
    sheen: [Color(0x00FFFFFF), Color(0x2EFFFFFF), Color(0x00FFFFFF)],
    pill: Color(0xFFDCE6F4),
    pillInk: Color(0xFF1D3A66),
  ),
  epic(
    label: 'Epic',
    howToEarn: 'Win a 250-coin pick.',
    frame: [
      Color(0xFFB18CFF),
      Color(0xFF6A3FD0),
      Color(0xFFD9C7FF),
      Color(0xFF4B2A9E),
    ],
    sheen: [Color(0x00FFFFFF), Color(0x42D6BEFF), Color(0x00FFFFFF)],
    pill: Color(0xFFE6DAFF),
    pillInk: Color(0xFF3D2280),
  ),
  legendary(
    label: 'Legendary',
    howToEarn: 'Win 6 picks in a row.',
    frame: [
      Color(0xFFFFF1B8),
      Color(0xFFF7C948),
      Color(0xFFC9874E),
      Color(0xFFFFE58A),
      Color(0xFFB9772F),
    ],
    sheen: [Color(0x00FFE58A), Color(0x4DFFE58A), Color(0x00FFE58A)],
    pill: Color(0xFFF7C948),
    pillInk: Color(0xFF302016),
  );

  const CardRarity({
    required this.label,
    required this.howToEarn,
    required this.frame,
    required this.sheen,
    required this.pill,
    required this.pillInk,
  });

  final String label;

  /// One line on how a player earns this rarity.
  final String howToEarn;

  /// Gradient colors for the card's outer frame.
  final List<Color> frame;

  /// A light shine across the card; empty for a plain Starter card.
  final List<Color> sheen;

  /// The rarity label's background and text colors.
  final Color pill, pillInk;

  /// The rarity the server named, ignoring case. Anything unknown is drawn
  /// as a Starter card rather than failing.
  static CardRarity from(String? name) {
    final key = name?.trim().toLowerCase();
    return values.where((rarity) => rarity.name == key).firstOrNull ??
        starter;
  }
}

/// The rarest card the pick with [pickId] earned, or null when it earned
/// none (or the server sent no ids). A win can earn several cards at once,
/// such as Game Day and Hot Streak; the rarest is the one to show off.
Collectible? rarestCardFor(List<Collectible> collection, String pickId) {
  if (pickId.isEmpty) return null;
  Collectible? best;
  for (final card in collection.where((card) => card.pickId == pickId)) {
    if (best == null ||
        CardRarity.from(card.rarity).index >
            CardRarity.from(best.rarity).index) {
      best = card;
    }
  }
  return best;
}
