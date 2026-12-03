import 'dart:async';

import 'package:flutter/material.dart';

import '../services/betsafe_api.dart';
import '../theme.dart';
import '../widgets/coins.dart';
import '../widgets/glass.dart';

/// The first screen: the player types a name to get their own coins and
/// cards, or plays as a guest on the shared demo account.
class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.api,
    required this.onSignedIn,
    required this.onGuest,
    this.initialName = '',
  });

  final BetSafeApi api;

  /// Called with the name once the server has signed the player in.
  final ValueChanged<String> onSignedIn;
  final VoidCallback onGuest;

  /// A remembered name to try again, for example when the server was down.
  final String initialName;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  late final name = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final typed = name.text.trim();
    if (typed.isEmpty || widget.api.busy) return;
    if (await widget.api.signIn(typed)) widget.onSignedIn(typed);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GlassScaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListenableBuilder(
              listenable: widget.api,
              builder: (context, _) => ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(24),
                children: [
                  const Center(child: CoinIcon(size: 72)),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text(
                      'Welcome to BetSafe',
                      textAlign: TextAlign.center,
                      style: text.headlineLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Make picks with virtual coins and collect team cards. '
                    'What should we call you?',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: BetSafeColors.muted, height: 1.4),
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: name,
                    autofocus: widget.initialName.isEmpty,
                    maxLength: 20,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.go,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => unawaited(_submit()),
                    decoration: const InputDecoration(
                      labelText: 'Your name',
                      hintText: 'Letters, numbers and spaces',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  if (widget.api.error case final error?)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          error,
                          style: const TextStyle(color: BetSafeColors.lossInk),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: BetSafeColors.ink,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: name.text.trim().isEmpty || widget.api.busy
                        ? null
                        : () => unawaited(_submit()),
                    child: Text(
                      widget.api.busy ? 'Signing in…' : 'Start playing',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: BetSafeColors.ink,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: widget.api.busy ? null : widget.onGuest,
                    child: const Text('Play as a guest'),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No password needed. Coins are virtual and only for this demo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: BetSafeColors.muted),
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
