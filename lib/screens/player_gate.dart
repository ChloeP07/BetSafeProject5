import 'dart:async';

import 'package:flutter/material.dart';

import '../services/betsafe_api.dart';
import '../services/player_store.dart';
import '../widgets/glass.dart';
import 'home_screen.dart';
import 'sign_in_screen.dart';

/// Decides what the app opens on: the sign-in screen, or the app itself for
/// a player who signed in before (signed in again by their saved name) or
/// chose to play as a guest.
class PlayerGate extends StatefulWidget {
  const PlayerGate({super.key, this.api, this.store});
  final BetSafeApi? api;
  final PlayerStore? store;

  @override
  State<PlayerGate> createState() => _PlayerGateState();
}

enum _Stage { checking, signIn, playing }

class _PlayerGateState extends State<PlayerGate> {
  late final BetSafeApi api = widget.api ?? BetSafeApi();
  late final PlayerStore store = widget.store ?? DevicePlayerStore();
  _Stage stage = _Stage.checking;
  String savedName = '';

  @override
  void initState() {
    super.initState();
    unawaited(_resume());
  }

  @override
  void dispose() {
    if (widget.api == null) api.dispose();
    super.dispose();
  }

  /// Signs a returning player back in by name. If that fails, for example
  /// because the server is down, the sign-in screen opens with their name.
  Future<void> _resume() async {
    String? name;
    try {
      name = await store.load();
    } on Object catch (_) {
      name = null;
    }
    final resumed = name != null && name.isNotEmpty && await api.signIn(name);
    if (!mounted) return;
    setState(() {
      savedName = name ?? '';
      stage = resumed ? _Stage.playing : _Stage.signIn;
    });
  }

  Future<void> _signedIn(String name) async {
    setState(() => stage = _Stage.playing);
    try {
      await store.save(name);
    } on Object catch (_) {
      // Not remembered on this device; they sign in again next launch.
    }
  }

  void _playAsGuest() {
    api
      ..playerId = null
      ..clearError();
    setState(() => stage = _Stage.playing);
  }

  Future<void> _signOut() async {
    api.playerId = null;
    try {
      await store.clear();
    } on Object catch (_) {
      // Still signed out for now; the old name may come back next launch.
    }
    if (mounted) {
      setState(() {
        savedName = '';
        stage = _Stage.signIn;
      });
    }
  }

  @override
  Widget build(BuildContext context) => switch (stage) {
    _Stage.checking => const GlassScaffold(
      body: Center(
        child: CircularProgressIndicator(semanticsLabel: 'Signing in'),
      ),
    ),
    _Stage.signIn => SignInScreen(
      api: api,
      initialName: savedName,
      onSignedIn: (name) => unawaited(_signedIn(name)),
      onGuest: _playAsGuest,
    ),
    _Stage.playing => HomeScreen(api: api, onSignOut: () => unawaited(_signOut())),
  };
}
