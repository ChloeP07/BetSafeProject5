import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/card_rarity.dart';
import '../models/demo_state.dart';
import '../theme.dart';
import 'collectible_card.dart';
import 'motion.dart';

/// Opens the unbox popup for [card]: a sealed pack the player taps open.
Future<void> showCardUnbox(BuildContext context, Collectible card) =>
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CardUnbox(card: card),
    );

/// A sealed card pack that opens after [tapsToOpen] taps and reveals [card].
/// Each tap wobbles the pack; a Skip button opens it at once.
class CardUnbox extends StatefulWidget {
  const CardUnbox({super.key, required this.card, this.tapsToOpen = 3});
  final Collectible card;
  final int tapsToOpen;

  @override
  State<CardUnbox> createState() => _CardUnboxState();
}

class _CardUnboxState extends State<CardUnbox> {
  int taps = 0;
  bool get opened => taps >= widget.tapsToOpen;
  int get left => widget.tapsToOpen - taps;

  void _tap() {
    if (opened) return;
    unawaitedHaptic(opened: taps + 1 >= widget.tapsToOpen);
    setState(() => taps++);
  }

  void _skip() => setState(() => taps = widget.tapsToOpen);

  /// A light tap for each knock, a stronger one when the pack opens.
  void unawaitedHaptic({required bool opened}) {
    if (opened) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rarity = CardRarity.from(widget.card.rarity);
    final motion = Motion.on(context);
    final duration = motion ? const Duration(milliseconds: 450) : Duration.zero;
    final text = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: BetSafeColors.paper,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                opened ? 'You unboxed a ${rarity.label} card!' : 'You won a card pack!',
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              opened
                  ? 'It’s in your Collection now.'
                  : 'Tap the pack $left more ${left == 1 ? 'time' : 'times'} to open it.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: BetSafeColors.muted),
            ),
            const SizedBox(height: 24),
            AnimatedSwitcher(
              duration: duration,
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: opened
                  ? CollectibleCard(
                      key: const ValueKey('revealed'),
                      card: widget.card,
                      width: 200,
                    )
                  : _Pack(
                      key: const ValueKey('pack'),
                      taps: taps,
                      tapsToOpen: widget.tapsToOpen,
                      motion: motion,
                      onTap: _tap,
                    ),
            ),
            const SizedBox(height: 24),
            if (opened)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: BetSafeColors.ink,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Nice!'),
                ),
              )
            else
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: BetSafeColors.ink,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: _skip,
                child: const Text('Skip and open'),
              ),
          ],
        ),
      ),
    );
  }
}

/// The sealed pack. Wobbles a little more with each tap.
class _Pack extends StatelessWidget {
  const _Pack({
    super.key,
    required this.taps,
    required this.tapsToOpen,
    required this.motion,
    required this.onTap,
  });
  final int taps, tapsToOpen;
  final bool motion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final left = tapsToOpen - taps;
    // Alternate the tilt each tap so the pack rocks side to side.
    final tilt = motion && taps > 0 ? (taps.isEven ? -1 : 1) * .03 * taps : 0.0;
    return Semantics(
      button: true,
      label: 'Card pack. Tap $left more ${left == 1 ? 'time' : 'times'} to open.',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedRotation(
          turns: tilt,
          duration: motion ? const Duration(milliseconds: 160) : Duration.zero,
          curve: Curves.elasticOut,
          child: AnimatedScale(
            scale: 1 + .04 * taps,
            duration: motion ? const Duration(milliseconds: 160) : Duration.zero,
            child: Container(
              width: 200,
              height: 280,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF4A3426), BetSafeColors.ink, Color(0xFF1C120C)],
                ),
                border: Border.all(color: BetSafeColors.yellow, width: 3),
                boxShadow: const [
                  BoxShadow(color: Color(0x40302016), blurRadius: 30, offset: Offset(0, 14)),
                ],
              ),
              child: Stack(
                children: [
                  // Yellow seal bands across the pack.
                  for (final top in [52.0, 200.0])
                    Positioned(
                      left: 0,
                      right: 0,
                      top: top,
                      height: 14,
                      child: const ColoredBox(color: BetSafeColors.yellow),
                    ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.auto_awesome, color: BetSafeColors.yellow, size: 40),
                        const SizedBox(height: 10),
                        const Text(
                          'BetSafe',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            fontVariations: [FontVariation('wght', 900)],
                          ),
                        ),
                        const Text(
                          'card pack',
                          style: TextStyle(color: Color(0xFFEDE6DF), fontSize: 14),
                        ),
                        const SizedBox(height: 18),
                        // Fills one dot per tap.
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < tapsToOpen; i++)
                              Container(
                                key: ValueKey('tap-dot-$i'),
                                width: 14,
                                height: 14,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i < taps ? BetSafeColors.yellow : Colors.transparent,
                                  border: Border.all(color: BetSafeColors.yellow, width: 2),
                                ),
                              ),
                          ],
                        ),
                      ],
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
