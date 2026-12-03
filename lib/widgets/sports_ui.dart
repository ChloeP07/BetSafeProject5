import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../models/demo_state.dart';
import '../models/game_status.dart';
import '../models/game_time.dart';
import '../models/leagues.dart';
import '../models/team_looks.dart';
import '../theme.dart';
import 'glass.dart';

/// The team's abbreviation: the server's when it sends one, then the known
/// code, then the name's initials ("?" for a blank name).
String nflTeamCode(String team, [String provided = '']) =>
    TeamLooks.of(team, code: provided).code;

/// The team's main color, for stripes and dots.
Color nflTeamColor(String team) => TeamLooks.of(team).color;

/// Team logo in the existing circular badge, with initials as a fallback.
class TeamBadge extends StatelessWidget {
  const TeamBadge({
    super.key,
    required this.team,
    this.size = 48,
    this.code,
    this.league,
    this.logoUrl,
    this.ring = BetSafeColors.yellow,
    this.heroTag,
  });
  final String team;
  final double size;
  final String? code, logoUrl;
  final Color ring;
  final League? league;

  /// When set, the badge flies between pages that show the same team of the
  /// same game, such as from a game card to its pick page.
  final Object? heroTag;

  /// The hero tag for one side of a game, shared by every page that shows it.
  static String heroFor(Game game, {required bool home}) =>
      'team-${game.id}-${home ? 'home' : 'away'}';

  factory TeamBadge.forGame(
    Game game, {
    required bool home,
    double size = 48,
  }) => TeamBadge(
    team: home ? game.home : game.away,
    code: home ? game.homeAbbreviation : game.awayAbbreviation,
    logoUrl: home ? game.homeLogoUrl : game.awayLogoUrl,
    league: game.league,
    size: size,
    heroTag: heroFor(game, home: home),
  );

  @override
  Widget build(BuildContext context) {
    final look = TeamLooks.of(team, league: league, code: code ?? '');
    final abbreviation = look.code;
    final sport = league ?? look.league;
    final cdnCode = abbreviation == 'WAS' && sport == League.nfl
        ? 'wsh'
        : abbreviation.toLowerCase();
    final cdn = sport.isCollege || !RegExp(r'^[a-z0-9]+$').hasMatch(cdnCode)
        ? null
        : 'https://a.espncdn.com/i/teamlogos/${sport.name}/500/$cdnCode.png';
    final provided = logoUrl?.trim();
    final initials = ColoredBox(
      color: look.color,
      child: Center(
        child: Text(
          abbreviation,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: look.color.computeLuminance() > .45
                ? BetSafeColors.ink
                : Colors.white,
            fontSize: size * .24,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
    // The initials sit under the logo, so they show while it loads and stay if
    // it never does.
    Widget logo(String url, Widget Function() fallback) => Stack(
      fit: StackFit.expand,
      children: [
        initials,
        Image.network(
          url,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
          frameBuilder: (context, child, frame, synchronous) =>
              frame == null && !synchronous
              ? const SizedBox.shrink()
              : ColoredBox(
                  color: Colors.white,
                  child: Padding(
                    padding: EdgeInsets.all(size * .10),
                    child: child,
                  ),
                ),
          errorBuilder: (_, _, _) => fallback(),
        ),
      ],
    );
    final badge = Semantics(
      label: team,
      image: true,
      child: ExcludeSemantics(
        child: Container(
          key: ValueKey('badge-${sport.name}'),
          width: size,
          height: size,
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          foregroundDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ring, width: 2),
          ),
          child: provided != null && provided.isNotEmpty
              ? logo(
                  provided,
                  () => cdn == null || provided == cdn
                      ? initials
                      : logo(cdn, () => initials),
                )
              : cdn == null
              ? initials
              : logo(cdn, () => initials),
        ),
      ),
    );
    return heroTag == null ? badge : Hero(tag: heroTag!, child: badge);
  }
}

/// Paints a team badge: a football shield, a basketball, a hockey crest or a
/// baseball, filled with the team's color and trimmed with its accent.
class BadgePainter extends CustomPainter {
  const BadgePainter({required this.look, required this.league});
  final TeamLook look;
  final League league;

  /// The outline of the badge for [league], in a [size] square.
  static Path outline(League league, Size size) {
    final w = size.width, h = size.height;
    return switch (league.badgeSport) {
      League.nfl || League.ncaaf =>
        Path()
          ..moveTo(w * .5, h * .03)
          ..quadraticBezierTo(w * .72, h * .13, w * .93, h * .1)
          ..lineTo(w * .93, h * .5)
          ..quadraticBezierTo(w * .9, h * .82, w * .5, h * .98)
          ..quadraticBezierTo(w * .1, h * .82, w * .07, h * .5)
          ..lineTo(w * .07, h * .1)
          ..quadraticBezierTo(w * .28, h * .13, w * .5, h * .03)
          ..close(),
      League.nhl =>
        Path()
          ..moveTo(w * .5, h * .02)
          ..lineTo(w * .94, h * .26)
          ..lineTo(w * .94, h * .74)
          ..lineTo(w * .5, h * .98)
          ..lineTo(w * .06, h * .74)
          ..lineTo(w * .06, h * .26)
          ..close(),
      League.nba || League.ncaam || League.ncaaw || League.mlb =>
        Path()..addOval(Rect.fromLTWH(w * .03, h * .03, w * .94, h * .94)),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = outline(league, size);
    canvas.drawPath(
      path.shift(Offset(0, h * .03)),
      Paint()
        ..color = Colors.black.withValues(alpha: .18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .03),
    );
    canvas.drawPath(path, Paint()..color = look.color);
    // Sport markings in the accent color, kept inside the shape.
    canvas.save();
    canvas.clipPath(path);
    // Faint, so the letters on top stay easy to read.
    final mark = Paint()
      ..color = look.accent.withValues(alpha: .32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .045
      ..strokeCap = StrokeCap.round;
    switch (league.badgeSport) {
      case League.nfl:
      case League.ncaaf:
        // A helmet stripe down the middle, behind the letters.
        canvas.drawRect(
          Rect.fromLTWH(w * .44, 0, w * .12, h),
          Paint()..color = look.accent.withValues(alpha: .35),
        );
      case League.nba:
      case League.ncaam:
      case League.ncaaw:
        // Basketball seams.
        canvas.drawLine(Offset(w * .5, 0), Offset(w * .5, h), mark);
        canvas.drawLine(Offset(0, h * .5), Offset(w, h * .5), mark);
        canvas.drawArc(
          Rect.fromLTWH(-w * .55, h * .1, w * .9, h * .8),
          -.9,
          1.8,
          false,
          mark,
        );
        canvas.drawArc(
          Rect.fromLTWH(w * .65, h * .1, w * .9, h * .8),
          math.pi - .9,
          1.8,
          false,
          mark,
        );
      case League.nhl:
        // Jersey stripes across the crest.
        final band = Paint()..color = look.accent.withValues(alpha: .45);
        canvas.drawRect(Rect.fromLTWH(0, h * .2, w, h * .07), band);
        canvas.drawRect(Rect.fromLTWH(0, h * .73, w, h * .07), band);
      case League.mlb:
        // Baseball stitches: two curves with short ticks along them.
        final seam = Paint()
          ..color = look.accent.withValues(alpha: .7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .03
          ..strokeCap = StrokeCap.round;
        for (final left in [true, false]) {
          final center = Offset(left ? -w * .22 : w * 1.22, h * .5);
          final radius = w * .5;
          final from = left ? -.75 : math.pi - .75;
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: radius),
            from,
            1.5,
            false,
            seam,
          );
          for (var i = 0; i <= 5; i++) {
            final angle = from + 1.5 * i / 5;
            final direction = Offset(math.cos(angle), math.sin(angle));
            final on = center + direction * radius;
            final out = direction * (w * .05);
            final across = Offset(-out.dy, out.dx);
            canvas.drawLine(
              on - out + across * .6,
              on + out - across * .6,
              seam,
            );
          }
        }
    }
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..color = look.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .06,
    );
    canvas.drawPath(
      outline(league, Size(w * .84, h * .84)).shift(Offset(w * .08, h * .08)),
      Paint()
        ..color = Colors.white.withValues(alpha: .28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .015,
    );
  }

  @override
  bool shouldRepaint(BadgePainter oldDelegate) =>
      oldDelegate.look.color != look.color ||
      oldDelegate.look.accent != look.accent ||
      oldDelegate.league != league;
}

class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    this.color = BetSafeColors.green,
    this.background = BetSafeColors.mint,
  });
  final String label;
  final Color color, background;

  /// A Forui badge in this pill's own colors.
  @override
  Widget build(BuildContext context) => FBadge(
    style: .delta(
      decoration: .boxDelta(
        color: background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: background),
      ),
      labelTextStyle: .delta(
        color: color,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
    child: Text(label),
  );
}

/// Status pill colored by what the game's status means for the player.
class GameStatusPill extends StatelessWidget {
  const GameStatusPill({super.key, required this.game});
  final Game game;
  @override
  Widget build(BuildContext context) {
    final (color, background) = switch (game.tone) {
      GameTone.open => (BetSafeColors.green, BetSafeColors.mint),
      GameTone.live => (BetSafeColors.onAccent, BetSafeColors.yellow),
      GameTone.waiting => (BetSafeColors.lossInk, BetSafeColors.loss),
      GameTone.finished => (BetSafeColors.muted, BetSafeColors.soft),
    };
    return StatusPill(game.statusLabel, color: color, background: background);
  }
}

/// A frosted-glass panel. White (the default) or [BetSafeColors.soft] is
/// plain glass; any other [color] tints it, such as mint for a win.
class SportsPanel extends StatelessWidget {
  const SportsPanel({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.solid = false,
  });
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;

  /// Draws an opaque white card instead of glass.
  final bool solid;

  /// Makes the whole panel tappable. Screen readers skip this, so a tappable
  /// panel needs its own button for the same action.
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GlassPanel(
    radius: 24,
    padding: padding,
    tint: color == Colors.white || color == BetSafeColors.soft ? null : color,
    solid: solid,
    onTap: onTap,
    child: child,
  );
}

class MatchTicket extends StatelessWidget {
  const MatchTicket({
    super.key,
    required this.game,
    this.footer,
    this.color = Colors.white,
    this.onTap,
    this.onTeamTap,
    this.selectedTeam,
    this.solid = false,
  });
  final Game game;
  final Widget? footer;
  final Color color;

  /// Draws the ticket as an opaque white card instead of glass.
  final bool solid;
  final VoidCallback? onTap;

  /// Lets a tap on either team choose it. The pick screen's team options give
  /// screen readers the same action, so this stays out of their way.
  final ValueChanged<String>? onTeamTap;
  final String? selectedTeam;

  VoidCallback? _tapFor(String team) =>
      onTeamTap == null ? null : () => onTeamTap!(team);

  @override
  Widget build(BuildContext context) {
    // A game that never got a score, such as a postponed one, stays "VS". A live
    // game keeps its score line, because its first points are on the way.
    final showScore =
        game.status != 'scheduled' &&
        (game.status == 'live' ||
            game.awayScore != null ||
            game.homeScore != null);
    final text = Theme.of(context).textTheme;
    final countdown = game.canPick && game.kickoff != null
        ? kickoffCountdown(game.kickoff!)
        : null;
    return SportsPanel(
      color: color,
      solid: solid,
      onTap: onTap,
      child: Column(
        children: [
          // One description for the whole matchup. The footer keeps its own
          // buttons and text, so it stays outside this.
          Semantics(
            container: true,
            label: game.matchupDescription,
            child: ExcludeSemantics(
              child: Column(
                children: [
                  GameStatusPill(game: game),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _TeamColumn(
                          game: game,
                          home: false,
                          won: game.winner == game.away,
                          picked: selectedTeam == game.away,
                          onTap: _tapFor(game.away),
                        ),
                      ),
                      // At large text sizes a score such as "14 : 10" can be
                      // wider than the ticket. It shrinks to a third of the
                      // row instead of pushing the teams off the edge.
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width / 3,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              children: [
                                Text(
                                  showScore
                                      ? '${game.awayScore ?? '–'} : ${game.homeScore ?? '–'}'
                                      : 'VS',
                                  style: text.headlineSmall?.copyWith(
                                    color: BetSafeColors.ink,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                if (showScore &&
                                    (game.status != 'final' ||
                                        game.isTied)) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    game.status == 'live'
                                        ? (game.isSimulation
                                              ? '4th quarter'
                                              : game.liveProgress ??
                                                    'Live score')
                                        : game.isTied
                                        ? 'Tied'
                                        : game.status == 'final'
                                        ? 'Final score'
                                        : 'Score',
                                    style: const TextStyle(
                                      color: BetSafeColors.muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: _TeamColumn(
                          game: game,
                          home: true,
                          won: game.winner == game.home,
                          picked: selectedTeam == game.home,
                          onTap: _tapFor(game.home),
                        ),
                      ),
                    ],
                  ),
                  if (!game.isSimulation) ...[
                    const SizedBox(height: 16),
                    Text(
                      game.kickoffLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: BetSafeColors.muted,
                      ),
                    ),
                    if (countdown != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        countdown,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: BetSafeColors.ink,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          if (footer != null) ...[
            const SizedBox(height: 20),
            const Divider(height: 1, color: BetSafeColors.line),
            const SizedBox(height: 16),
            footer!,
          ],
        ],
      ),
    );
  }
}

class _TeamColumn extends StatelessWidget {
  const _TeamColumn({
    required this.game,
    required this.home,
    required this.won,
    required this.picked,
    required this.onTap,
  });
  final Game game;
  final bool home, won, picked;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      excludeFromSemantics: true,
      child: Column(
        children: [
          TeamBadge.forGame(game, home: home),
          const SizedBox(height: 10),
          Text(
            home ? game.home : game.away,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: won ? FontWeight.w900 : FontWeight.w700,
              height: 1.25,
              // Set directly, because the Material above resets inherited text
              // styles to the theme's.
              color: won || picked ? BetSafeColors.green : BetSafeColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            picked ? 'Your pick' : (home ? 'Home' : 'Away'),
            style: TextStyle(
              fontSize: 11,
              fontWeight: picked ? FontWeight.w700 : null,
              color: picked ? BetSafeColors.green : BetSafeColors.muted,
            ),
          ),
          if (won) ...[
            const SizedBox(height: 4),
            // Wraps instead of overflowing when the column is narrow.
            const Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                Icon(Icons.emoji_events, size: 14, color: BetSafeColors.green),
                Text(
                  'Winner',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: BetSafeColors.green,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

/// Yard markings are football-field geometry, not simulated sports statistics.
class FieldArtwork extends StatelessWidget {
  const FieldArtwork({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: CustomPaint(
        painter: _FieldPainter(),
        child: const SizedBox(
          width: 86,
          height: 112,
          child: Center(
            child: RotatedBox(
              quarterTurns: 3,
              child: Icon(
                Icons.sports_football,
                size: 48,
                color: Color(0xFFF3F0EA),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _FieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF245B43),
    );
    final paint = Paint()
      ..color = const Color(0x59DCEACD)
      ..strokeWidth = 1;
    for (double y = 12; y < size.height; y += 26) {
      canvas.drawLine(Offset(10, y), Offset(size.width - 10, y), paint);
    }
    canvas.drawLine(const Offset(10, 0), Offset(10, size.height), paint);
    canvas.drawLine(
      Offset(size.width - 10, 0),
      Offset(size.width - 10, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
