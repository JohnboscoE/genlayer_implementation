// models/room_model.dart

class GameRoom {
  final String id;
  final String name;
  final List<GamePlayer> players;
  final int maxPlayers;
  RoomStatus status;

  GameRoom({
    required this.id,
    required this.name,
    required this.players,
    this.maxPlayers = 20,
    this.status = RoomStatus.waiting,
  });

  bool get isFull => players.length >= maxPlayers;

  bool get allPlayersDead => players.every((p) => !p.isAlive);

  List<GamePlayer> get sortedByScore {
    final sorted = List<GamePlayer>.from(players);
    sorted.sort((a, b) => b.score.compareTo(a.score));
    return sorted;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'players': players.map((p) => p.toJson()).toList(),
      'maxPlayers': maxPlayers,
      'status': status.toString(),
    };
  }

  factory GameRoom.fromJson(Map<String, dynamic> json) {
    return GameRoom(
      id: json['id'] as String,
      name: json['name'] as String,
      players: (json['players'] as List)
          .map((p) => GamePlayer.fromJson(p as Map<String, dynamic>))
          .toList(),
      maxPlayers: json['maxPlayers'] as int? ?? 20,
      status: RoomStatus.values.firstWhere(
            (e) => e.toString() == json['status'],
        orElse: () => RoomStatus.waiting,
      ),
    );
  }
}

class GamePlayer {
  final String id;
  final String name;
  int score;
  bool isAlive;

  GamePlayer({
    required this.id,
    required this.name,
    this.score = 0,
    this.isAlive = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'score': score,
      'isAlive': isAlive,
    };
  }

  factory GamePlayer.fromJson(Map<String, dynamic> json) {
    return GamePlayer(
      id: json['id'] as String,
      name: json['name'] as String,
      score: json['score'] as int? ?? 0,
      isAlive: json['isAlive'] as bool? ?? true,
    );
  }

  GamePlayer copyWith({
    String? id,
    String? name,
    int? score,
    bool? isAlive,
  }) {
    return GamePlayer(
      id: id ?? this.id,
      name: name ?? this.name,
      score: score ?? this.score,
      isAlive: isAlive ?? this.isAlive,
    );
  }
}

enum RoomStatus {
  waiting,
  playing,
  finished,
}