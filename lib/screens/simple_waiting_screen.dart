// screens/simple_waiting_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:genlayer_shooter/models/room_model.dart';
import 'package:genlayer_shooter/services/room_manager.dart';
import 'package:genlayer_shooter/screens/multiplayer_game_screen.dart';

class SimpleWaitingScreen extends StatefulWidget {
  final GameRoom room;
  final String playerId;
  final String playerName;
  final bool isHost;

  const SimpleWaitingScreen({
    super.key,
    required this.room,
    required this.playerId,
    required this.playerName,
    required this.isHost,
  });

  @override
  State<SimpleWaitingScreen> createState() => _SimpleWaitingScreenState();
}

class _SimpleWaitingScreenState extends State<SimpleWaitingScreen> {
  final RoomManager _roomManager = RoomManager();

  @override
  void dispose() {
    // Leave room when user exits
    _roomManager.leaveRoom(
      roomId: widget.room.id,
      playerId: widget.playerId,
    );
    super.dispose();
  }

  void _startGame() {
    _roomManager.startGame(widget.room.id);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => MultiplayerGameScreen(
          roomId: widget.room.id,
          playerId: widget.playerId,
          playerName: widget.playerName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.room.name),
        backgroundColor: Colors.deepPurple,
      ),
      body: StreamBuilder<GameRoom>(
        stream: _roomManager.listenToRoom(widget.room.id),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final room = snapshot.data!;

          // Navigate to game when host starts
          if (room.status == RoomStatus.playing && !widget.isHost) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MultiplayerGameScreen(
                      roomId: room.id,
                      playerId: widget.playerId,
                      playerName: widget.playerName,
                    ),
                  ),
                );
              }
            });
          }

          return Column(
            children: [
              // Room Info
              Container(
                padding: const EdgeInsets.all(20),
                color: Colors.deepPurple.shade50,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Room Code:',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  SelectableText(
                                    room.id.substring(room.id.length - 8).toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  GestureDetector(
                                    onTap: () {
                                      // Copy to clipboard
                                      final code = room.id.substring(room.id.length - 8).toUpperCase();
                                      Clipboard.setData(ClipboardData(text: code));
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Room code $code copied!'),
                                          duration: const Duration(seconds: 2),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                    },
                                    child: const Icon(
                                      Icons.copy,
                                      size: 18,
                                      color: Colors.deepPurple,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${room.players.length}/${room.maxPlayers}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (widget.isHost)
                      const Text(
                        '👑 You are the host',
                        style: TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Players',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: room.players.length,
                  itemBuilder: (context, index) {
                    final player = room.players[index];
                    final isCurrentPlayer = player.id == widget.playerId;
                    final isHostPlayer = index == 0; // First player is host

                    return Card(
                      color: isCurrentPlayer
                          ? Colors.deepPurple.shade50
                          : Colors.white,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isCurrentPlayer
                              ? Colors.deepPurple
                              : Colors.grey,
                          child: Text(
                            player.name[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white),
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
                            if (isHostPlayer) ...[
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 20,
                              ),
                            ],
                          ],
                        ),
                        subtitle: isCurrentPlayer ? const Text('You') : null,
                      ),
                    );
                  },
                ),
              ),
              // Start Game Button (Host Only)
              if (widget.isHost)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: ElevatedButton(
                    onPressed: room.players.length >= 2 ? _startGame : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 15,
                        horizontal: 40,
                      ),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: Text(
                      room.players.length >= 2
                          ? 'Start Game'
                          : 'Waiting for players...',
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Waiting for host to start the game...',
                    style: TextStyle(
                      fontSize: 16,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}