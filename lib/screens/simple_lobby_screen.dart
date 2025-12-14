// screens/simple_lobby_screen.dart

import 'package:flutter/material.dart';
import 'package:genlayer_shooter/models/room_model.dart';
import 'package:genlayer_shooter/services/room_manager.dart';
import 'package:genlayer_shooter/screens/simple_waiting_screen.dart';

class SimpleLobbyScreen extends StatefulWidget {
  final String playerId;
  final String playerName;

  const SimpleLobbyScreen({
    super.key,
    required this.playerId,
    required this.playerName,
  });

  @override
  State<SimpleLobbyScreen> createState() => _SimpleLobbyScreenState();
}

class _SimpleLobbyScreenState extends State<SimpleLobbyScreen> {
  final RoomManager _roomManager = RoomManager();
  final TextEditingController _roomNameController = TextEditingController();

  @override
  void dispose() {
    _roomNameController.dispose();
    super.dispose();
  }

  void _createRoom() {
    if (_roomNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a room name')),
      );
      return;
    }

    final room = _roomManager.createRoom(
      roomName: _roomNameController.text.trim(),
      playerId: widget.playerId,
      playerName: widget.playerName,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SimpleWaitingScreen(
          room: room,
          playerId: widget.playerId,
          playerName: widget.playerName,
          isHost: true,
        ),
      ),
    );
  }

  void _joinRoom(GameRoom room) {
    final success = _roomManager.joinRoom(
      roomId: room.id,
      playerId: widget.playerId,
      playerName: widget.playerName,
    );

    if (success) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SimpleWaitingScreen(
            room: room,
            playerId: widget.playerId,
            playerName: widget.playerName,
            isHost: false,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not join room')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Multiplayer Lobby'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Column(
        children: [
          // Create Room Section
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.deepPurple.shade50,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Create New Room',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _roomNameController,
                  decoration: const InputDecoration(
                    hintText: 'Enter room name',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _createRoom,
                  icon: const Icon(Icons.add),
                  label: const Text('Create Room'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(15),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Available Rooms Section
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Text(
                  'Available Rooms',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  'Player: ${widget.playerName}',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<GameRoom>>(
              stream: _roomManager.roomsStream,
              initialData: _roomManager.getAvailableRooms(),
              builder: (context, snapshot) {
                final rooms = snapshot.data ?? [];

                if (rooms.isEmpty) {
                  return const Center(
                    child: Text(
                      'No rooms available.\nCreate one to get started!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: rooms.length,
                  itemBuilder: (context, index) {
                    final room = rooms[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.deepPurple,
                          child: Text(
                            '${room.players.length}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(
                          room.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${room.players.length}/${room.maxPlayers} players',
                        ),
                        trailing: ElevatedButton(
                          onPressed: room.isFull ? null : () => _joinRoom(room),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Join'),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}