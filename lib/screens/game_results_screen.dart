
import 'package:flutter/material.dart';
import 'package:genlayer_shooter/models/room_model.dart';
import 'package:genlayer_shooter/services/room_manager.dart';

class GameResultsScreen extends StatelessWidget {
  final String roomId;
  final String currentPlayerId;

  const GameResultsScreen({
    super.key,
    required this.roomId,
    required this.currentPlayerId,
  });

  @override
  Widget build(BuildContext context) {
    final RoomManager roomManager = RoomManager();
    final room = roomManager.getRoom(roomId);

    if (room == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Game Results'),
          backgroundColor: Colors.deepPurple,
        ),
        body: const Center(child: Text('Room not found')),
      );
    }

    final sortedPlayers = room.sortedByScore;
    final currentPlayerRank = sortedPlayers.indexWhere((p) => p.id == currentPlayerId) + 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Game Results'),
        backgroundColor: Colors.deepPurple,
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Winner Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.amber.shade400,
                  Colors.amber.shade700,
                ],
              ),
            ),
            child: Column(
              children: [
                const Text(
                  '🏆',
                  style: TextStyle(fontSize: 60),
                ),
                const SizedBox(height: 10),
                const Text(
                  'WINNER',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  sortedPlayers[0].name,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${sortedPlayers[0].score} points',
                  style: const TextStyle(
                    fontSize: 20,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),

          // Your Rank
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.deepPurple.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Your Rank: ',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                  decoration: BoxDecoration(
                    color: _getRankColor(currentPlayerRank),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '#$currentPlayerRank',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Final Leaderboard',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Leaderboard
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: sortedPlayers.length,
              itemBuilder: (context, index) {
                final player = sortedPlayers[index];
                final rank = index + 1;
                final isCurrentPlayer = player.id == currentPlayerId;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  color: isCurrentPlayer
                      ? Colors.deepPurple.shade50
                      : rank <= 3
                      ? _getRankColor(rank).withOpacity(0.1)
                      : Colors.white,
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _getRankColor(rank),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          rank <= 3 ? _getRankEmoji(rank) : '$rank',
                          style: TextStyle(
                            fontSize: rank <= 3 ? 20 : 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          player.name,
                          style: TextStyle(
                            fontWeight: isCurrentPlayer
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        if (isCurrentPlayer) ...[
                          const SizedBox(width: 8),
                          const Text(
                            '(You)',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              color: Colors.deepPurple,
                            ),
                          ),
                        ],
                      ],
                    ),
                    trailing: Text(
                      '${player.score}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepPurple,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Action Buttons
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      roomManager.deleteRoom(roomId);
                      // Pop back to title screen (pop all routes)
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(15),
                    ),
                    child: const Text('Back to Menu'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber;
      case 2:
        return Colors.grey.shade400;
      case 3:
        return Colors.brown.shade300;
      default:
        return Colors.grey;
    }
  }

  String _getRankEmoji(int rank) {
    switch (rank) {
      case 1:
        return '🥇';
      case 2:
        return '🥈';
      case 3:
        return '🥉';
      default:
        return '';
    }
  }
}