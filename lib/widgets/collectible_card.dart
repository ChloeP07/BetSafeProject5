import 'package:flutter/material.dart';

import '../models/card_rarity.dart';
import '../models/demo_state.dart';
import '../models/team_looks.dart';

/// A collection card in its team's colors, framed by its rarity. Shows team
/// initials rather than logos or player photos.
class CollectibleCard extends StatelessWidget {
  const CollectibleCard({
    super.key,
    required this.card,
    this.copies = 1,
    this.width = 232,
  });

  final Collectible card;

  /// How many of this card the player has; more than one marks it tradeable.
  final int copies;

  final double width;

  static const _shade = Color(0xDB140C08);

  @override
  Widget build(BuildContext context) {
    final look = TeamLooks.of(card.team);
    final rarity = CardRarity.from(card.rarity);
    final s = width / 232;
    final height = width * 340 / 232;
    final name = card.name.trim().isEmpty ? 'Team reward' : card.name;
    final serial = card.serial;
    final number = serial == null
        ? null
        : '#${serial.toString().padLeft(3, '0')}';
    final label = [
      '${card.rarity} card: $name, ${card.team}.',
      if (card.position.isNotEmpty) '${card.position}.',
      if (number != null) 'Card $number.',
      if (copies > 1) 'You have $copies, tradeable.',
    ].join(' ');
    TextStyle heavy(double size, Color color) => TextStyle(
      fontSize: size * s,
      height: 1,
      color: color,
      fontWeight: FontWeight.w900,
      fontVariations: const [FontVariation('wght', 900)],
    );
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Container(
          width: width,
          height: height,
          padding: EdgeInsets.all(6 * s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20 * s),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: rarity.frame,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x38302016),
                blurRadius: 32,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15 * s),
            child: ColoredBox(
              color: look.color,
              child: Stack(
                children: [
                  Positioned(
                    left: -60 * s,
                    right: -60 * s,
                    top: 132 * s,
                    height: 58 * s,
                    child: Transform.rotate(
                      angle: -.24,
                      child: ColoredBox(color: look.accent),
                    ),
                  ),
                  Positioned(
                    left: -14 * s,
                    top: 20 * s,
                    child: Transform.rotate(
                      angle: -.14,
                      child: Text(
                        look.code,
                        textScaler: TextScaler.noScaling,
                        style: heavy(
                          150,
                          const Color(0x29FFFFFF),
                        ).copyWith(letterSpacing: -6 * s),
                      ),
                    ),
                  ),
                  if (rarity.sheen.isNotEmpty)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: rarity.sheen,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 12 * s,
                    left: 12 * s,
                    right: 12 * s,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46 * s,
                          height: 46 * s,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: look.accent,
                              width: 3 * s,
                            ),
                          ),
                          child: Text(
                            look.code,
                            textScaler: TextScaler.noScaling,
                            style: heavy(14, look.color),
                          ),
                        ),
                        SizedBox(width: 8 * s),
                        // Shrinks the tags rather than running past the
                        // card's edge on a narrow card or at large text.
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (number != null)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: _Tag(
                                    number,
                                    scale: s,
                                    color: const Color(0x8C140C08),
                                    ink: Colors.white,
                                  ),
                                ),
                              if (copies > 1) ...[
                                SizedBox(height: 4 * s),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: _Tag(
                                    '×$copies · tradeable',
                                    scale: s,
                                    color: const Color(0xFFF7C948),
                                    ink: const Color(0xFF302016),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        14 * s,
                        40 * s,
                        14 * s,
                        14 * s,
                      ),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00140C08), _shade],
                          stops: [0, .32],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              name,
                              maxLines: 1,
                              style: heavy(28, Colors.white),
                            ),
                          ),
                          SizedBox(height: 4 * s),
                          Text(
                            card.team,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14 * s,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 6 * s),
                          Row(
                            children: [
                              _Tag(
                                card.rarity,
                                scale: s,
                                color: rarity.pill,
                                ink: rarity.pillInk,
                                radius: 6,
                              ),
                              SizedBox(width: 6 * s),
                              if (card.position.isNotEmpty)
                                Expanded(
                                  child: Text(
                                    card.position,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      fontSize: 11 * s,
                                      color: const Color(0xFFEDE6DF),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(
    this.text, {
    required this.scale,
    required this.color,
    required this.ink,
    this.radius = 999,
  });
  final String text;
  final double scale;
  final Color color, ink;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 8 * scale, vertical: 3 * scale),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius * scale),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 11 * scale,
        color: ink,
        fontWeight: FontWeight.w800,
        letterSpacing: .5,
      ),
    ),
  );
}
