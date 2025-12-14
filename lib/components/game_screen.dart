import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:genlayer_shooter/my_game.dart';
import 'package:genlayer_shooter/overlays/game_over_overlay.dart';
import 'package:genlayer_shooter/overlays/title_overlay.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final MyGame game = MyGame();

    return Scaffold(
      body: GameWidget(
        game: game,
        overlayBuilderMap: {
          'GameOver': (context, MyGame game) => GameOverOverlay(game: game),
          'Title': (context, MyGame game) => TitleOverlay(game: game),
        },
        initialActiveOverlays: const ['Title'],
      ),
    );
  }
}
