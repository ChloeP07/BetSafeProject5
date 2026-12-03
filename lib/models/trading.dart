import 'demo_state.dart';

/// Another player and the cards they could trade.
class Trader {
  const Trader({required this.id, required this.name, required this.cards});
  factory Trader.fromJson(Map<String, dynamic> json) => Trader(
    id: json['id'] as String,
    name: json['name'] as String,
    cards: (json['cards'] as List<dynamic>)
        .map((item) => Collectible.fromJson(item as Map<String, dynamic>))
        .toList(),
  );
  final String id, name;
  final List<Collectible> cards;
}

/// An open trade offer: one card for another between this player and
/// [otherPlayer]. [incoming] offers are waiting on this player to answer.
class TradeOffer {
  const TradeOffer({
    required this.id,
    required this.incoming,
    required this.otherPlayer,
    required this.offerCard,
    required this.wantCard,
  });
  factory TradeOffer.fromJson(Map<String, dynamic> json) => TradeOffer(
    id: json['id'] as String,
    incoming: json['direction'] == 'incoming',
    otherPlayer: json['otherPlayer'] as String,
    offerCard: _card(json['offerCard']),
    wantCard: _card(json['wantCard']),
  );

  static Collectible? _card(Object? json) =>
      json is Map<String, dynamic> ? Collectible.fromJson(json) : null;

  final String id, otherPlayer;
  final bool incoming;

  /// The card the offering player gives, and the one they ask for. Null if
  /// a card has since left both collections.
  final Collectible? offerCard, wantCard;
}
