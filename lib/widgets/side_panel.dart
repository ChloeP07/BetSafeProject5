import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';
import 'motion.dart';

/// Slides a panel in from the left edge over a dimmed screen. Tapping
/// outside it, the close button or system back closes it.
Future<T?> showSidePanel<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Close menu',
  barrierColor: const Color(0x66302016),
  transitionDuration: Motion.on(context)
      ? const Duration(milliseconds: 260)
      : Duration.zero,
  pageBuilder: (context, _, _) {
    final width = min(320.0, MediaQuery.sizeOf(context).width * .86);
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: BetSafeColors.paper,
        elevation: 12,
        borderRadius: const BorderRadius.horizontal(
          right: Radius.circular(28),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: width,
          height: double.infinity,
          child: SafeArea(right: false, child: builder(context)),
        ),
      ),
    );
  },
  transitionBuilder: (context, animation, _, child) => SlideTransition(
    position: Tween(begin: const Offset(-1, 0), end: Offset.zero).animate(
      CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
    ),
    child: child,
  ),
);
