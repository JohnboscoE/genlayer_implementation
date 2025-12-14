
import 'dart:async';
import 'package:genlayer_shooter/models/room_model.dart';

class RoomManager {
  static final RoomManager _instance = RoomManager._internal();
  factory RoomManager() => _instance;
  RoomManager._internal();

  final Map<String, GameRoom> _rooms = {};
  final _roomsController = StreamController<List<GameRoom>>.broadcast();
  final Map<String, StreamController<GameRoom>> _roomControllers = {};

  Stream<List<GameRoom>> get roomsStream => _roomsController.stream;

  // Create a new room
  GameRoom createRoom({
    required String roomName,
    required String playerId,
    required String playerName,
  }) {
    final roomId = DateTime.now().millisecondsSinceEpoch.toString();

    final room = GameRoom(
      id: roomId,
      name: roomName,
      players: [
        GamePlayer(
          id: playerId,
          name: playerName,
          score: 0,
          isAlive: true,
        ),
      ],
      status: RoomStatus.waiting,
    );

    _rooms[roomId] = room;
    _roomControllers[roomId] = StreamController<GameRoom>.broadcast();
    _notifyRoomsUpdate();
    _notifyRoomUpdate(roomId);

    return room;
  }

  // Join an existing room
  bool joinRoom({
    required String roomId,
    required String playerId,
    required String playerName,
  }) {
    final room = _rooms[roomId];

    if (room == null || room.isFull || room.status != RoomStatus.waiting) {
      return false;
    }

    // Check if player already in room
    if (room.players.any((p) => p.id == playerId)) {
      return false;
    }

    room.players.add(GamePlayer(
      id: playerId,
      name: playerName,
      score: 0,
      isAlive: true,
    ));

    _notifyRoomsUpdate();
    _notifyRoomUpdate(roomId);

    return true;
  }

  // Join room by code (last 8 characters of room ID)
  bool joinRoomByCode({
    required String roomCode,
    required String playerId,
    required String playerName,
  }) {
    // Find room by matching last 8 characters of ID
    final matchingRoom = _rooms.entries.firstWhere(
          (entry) => entry.key.substring(entry.key.length - 8).toUpperCase() == roomCode.toUpperCase(),
      orElse: () => MapEntry('', GameRoom(id: '', name: '', players: [])),
    );

    if (matchingRoom.key.isEmpty) return false;

    return joinRoom(
      roomId: matchingRoom.key,
      playerId: playerId,
      playerName: playerName,
    );
  }

  // Get all available rooms
  List<GameRoom> getAvailableRooms() {
    return _rooms.values
        .where((room) => room.status == RoomStatus.waiting && !room.isFull)
        .toList();
  }

  // Get a specific room
  GameRoom? getRoom(String roomId) {
    return _rooms[roomId];
  }

  // Listen to room updates
  Stream<GameRoom> listenToRoom(String roomId) {
    if (!_roomControllers.containsKey(roomId)) {
      _roomControllers[roomId] = StreamController<GameRoom>.broadcast();
    }

    final room = _rooms[roomId];
    if (room != null) {
      // Send initial state
      Future.microtask(() => _notifyRoomUpdate(roomId));
    }

    return _roomControllers[roomId]!.stream;
  }

  // Update player score
  void updatePlayerScore({
    required String roomId,
    required String playerId,
    required int score,
  }) {
    final room = _rooms[roomId];
    if (room == null) return;

    final playerIndex = room.players.indexWhere((p) => p.id == playerId);
    if (playerIndex == -1) return;

    room.players[playerIndex].score = score;
    _notifyRoomUpdate(roomId);
  }

  // Mark player as dead
  void markPlayerDead({
    required String roomId,
    required String playerId,
  }) {
    final room = _rooms[roomId];
    if (room == null) return;

    final playerIndex = room.players.indexWhere((p) => p.id == playerId);
    if (playerIndex == -1) return;

    room.players[playerIndex].isAlive = false;

    // Check if all players are dead
    if (room.allPlayersDead && room.status == RoomStatus.playing) {
      room.status = RoomStatus.finished;
    }

    _notifyRoomUpdate(roomId);
  }

  // Start game
  void startGame(String roomId) {
    final room = _rooms[roomId];
    if (room == null) return;

    room.status = RoomStatus.playing;
    _notifyRoomsUpdate();
    _notifyRoomUpdate(roomId);
  }

  // End game
  void endGame(String roomId) {
    final room = _rooms[roomId];
    if (room == null) return;

    room.status = RoomStatus.finished;
    _notifyRoomUpdate(roomId);
  }

  // Leave room
  void leaveRoom({
    required String roomId,
    required String playerId,
  }) {
    final room = _rooms[roomId];
    if (room == null) return;

    room.players.removeWhere((p) => p.id == playerId);

    if (room.players.isEmpty) {
      // Delete room if no players left
      deleteRoom(roomId);
    } else {
      _notifyRoomsUpdate();
      _notifyRoomUpdate(roomId);
    }
  }

  // Delete room
  void deleteRoom(String roomId) {
    _rooms.remove(roomId);
    _roomControllers[roomId]?.close();
    _roomControllers.remove(roomId);
    _notifyRoomsUpdate();
  }

  // Clean up finished rooms (optional)
  void cleanupFinishedRooms() {
    final finishedRoomIds = _rooms.entries
        .where((entry) => entry.value.status == RoomStatus.finished)
        .map((entry) => entry.key)
        .toList();

    for (final roomId in finishedRoomIds) {
      deleteRoom(roomId);
    }
  }

  void _notifyRoomsUpdate() {
    _roomsController.add(getAvailableRooms());
  }

  void _notifyRoomUpdate(String roomId) {
    final room = _rooms[roomId];
    if (room != null && _roomControllers.containsKey(roomId)) {
      _roomControllers[roomId]!.add(room);
    }
  }

  void dispose() {
    _roomsController.close();
    for (final controller in _roomControllers.values) {
      controller.close();
    }
    _roomControllers.clear();
    _rooms.clear();
  }
}