
import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:genlayer_shooter/my_game.dart';
import 'package:genlayer_shooter/models/room_model.dart';
import 'package:genlayer_shooter/services/room_manager.dart';
import 'package:genlayer_shooter/screens/game_results_screen.dart';

class MultiplayerGameScreen extends StatefulWidget {
  final String roomId;
  final String playerId;
  final String playerName;

  const MultiplayerGameScreen({
    super.key,
    required this.roomId,
    required this.playerId,
    required this.playerName,
  });

  @override
  State<MultiplayerGameScreen> createState() => _MultiplayerGameScreenState();
}

class _MultiplayerGameScreenState extends State<MultiplayerGameScreen> {
  final RoomManager _roomManager = RoomManager();
  late MyGame game;
  bool _gameEnded = false;

  @override
  void initState() {
    super.initState();
    // Create game instance without multiplayer parameters for now
    // We'll update MyGame class next
    game = MyGame();
    // Set multiplayer properties after creation
    game.isMultiplayer = true;
    game.roomId = widget.roomId;
    game.playerId = widget.playerId;
    game.playerName = widget.playerName;
  }

  void _onGameOver() {
    if (_gameEnded) return;
    _gameEnded = true;

    // Mark player as dead
    _roomManager.markPlayerDead(
      roomId: widget.roomId,
      playerId: widget.playerId,
    );

    // Check if all players are dead
    final room = _roomManager.getRoom(widget.roomId);
    if (room != null && room.allPlayersDead) {
      _roomManager.endGame(widget.roomId);

      // Navigate to results screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => GameResultsScreen(
            roomId: widget.roomId,
            currentPlayerId: widget.playerId,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Game Widget
          GameWidget(
            game: game,
            overlayBuilderMap: {
              'GameOver': (context, MyGame game) {
                // Call game over callback
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _onGameOver();
                });
                return Container(); // Empty overlay, we'll show results screen instead
              },
            },
          ),

          // Live Leaderboard Overlay (Top Right)
          Positioned(
            top: 80,
            right: 10,
            child: StreamBuilder<GameRoom>(
              stream: _roomManager.listenToRoom(widget.roomId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();

                final room = snapshot.data!;
                final sortedPlayers = room.sortedByScore.take(5).toList();

                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '🏆 Live Scores',
                        style: TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 5),
                      ...sortedPlayers.map((player) {
                        final isCurrentPlayer = player.id == widget.playerId;
                        final isAlive = player.isAlive;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!isAlive)
                                const Text(
                                  '💀 ',
                                  style: TextStyle(fontSize: 12),
                                ),
                              Text(
                                player.name.length > 10
                                    ? '${player.name.substring(0, 10)}...'
                                    : player.name,
                                style: TextStyle(
                                  color: isCurrentPlayer
                                      ? Colors.amber
                                      : Colors.white,
                                  fontWeight: isCurrentPlayer
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${player.score}',
                                style: TextStyle(
                                  color: isCurrentPlayer
                                      ? Colors.amber
                                      : Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}