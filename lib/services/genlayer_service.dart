// services/genlayer_service.dart
// Flutter/Dart integration with GenLayer Intelligent Contracts

import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'ai_evaluation_service.dart';

class GenLayerService {

  //static const String localRpcUrl = 'http://localhost:9151';

  static const String testnetRpcUrl = 'https://testnet-rpc.genlayer.com';

  // Use local for now
  String rpcUrl = testnetRpcUrl;

  // Contract address (paste after deployment)
  String contractAddress = '0x86Cd41bD20FE44a1f2b8FF41DffdDdb26F1B77Df'; // PASTE YOUR CONTRACT ADDRESS HERE

  // Account private key (from genlayer account export)
  String privateKey = "0x18928a75364795c80002b8ae735b43ca9b4590cb94791ddee01e51c0e5485561";

  GenLayerService({required this.privateKey}) {
    // You can generate a random account for testing
    if (privateKey == null) {
      print('⚠️ No private key provided. Using test mode.');
    }
  }

  /// Get player address from private key
  Future<String> getPlayerAddress() async {
    if (privateKey == null) {
      return 'No wallet connected';
    }


    final cleanKey = privateKey!.replaceAll('0x', '');
    final address = '0x${cleanKey.substring(0, 40)}';

    return address;
  }

  /// Test connection to GenLayer node
  Future<bool> testConnection() async {
    try {
      print('🔷 Testing connection to GenLayer...');

      final payload = {
        'jsonrpc': '2.0',
        'method': 'gen_dbg_ping',
        'params': [],
        'id': 1,
      };

      final response = await http.post(
        Uri.parse(rpcUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Connected to GenLayer! Response: ${data['result']}');
        return true;
      }

      return false;
    } catch (e) {
      print('❌ Connection failed: $e');
      print('💡 Make sure GenLayer Studio is running: genlayer up');
      return false;
    }
  }


  /// Test connection to GenLayer node


  // ============================================
  // GAME SESSION MANAGEMENT
  // ============================================

  /// Create a new multiplayer game session on-chain
  Future<String> createGameSession({
    required String roomName,
    int maxPlayers = 20,
  }) async {
    try {
      print('🔷 Creating game session on GenLayer...');

      final response = await _writeContract(
        functionName: 'create_game_session',
        args: [roomName, maxPlayers],
      );

      // Extract game_id from response
      final gameId = response['result'] as String;

      print('✅ Game session created: $gameId');
      return gameId;
    } catch (e) {
      print('❌ Error creating game session: $e');
      rethrow;
    }
  }

  /// Join an existing game session
  Future<bool> joinGameSession({
    required String gameId,
    required String playerName,
  }) async {
    try {
      print('🔷 Joining game session: $gameId');

      final response = await _writeContract(
        functionName: 'join_game_session',
        args: [gameId, playerName],
      );

      final success = response['result'] as bool;

      if (success) {
        print('✅ Joined game session');
      } else {
        print('⚠️ Could not join game session');
      }

      return success;
    } catch (e) {
      print('❌ Error joining game: $e');
      return false;
    }
  }

  /// Start the game (host only)
  Future<bool> startGame(String gameId) async {
    try {
      final response = await _writeContract(
        functionName: 'start_game',
        args: [gameId],
      );

      return response['result'] as bool;
    } catch (e) {
      print('❌ Error starting game: $e');
      return false;
    }
  }

  // ============================================
  // AI EVALUATION & RESULTS
  // ============================================

  /// Submit game results and get AI evaluation
  Future<Map<String, dynamic>> submitGameResults({
    required String gameId,
    required PlayerGameData gameData,
  }) async {
    try {
      print('🤖 Submitting game results for AI evaluation...');

      // Convert game data to map
      final statsMap = {
        'score': gameData.score,
        'shots_fired': gameData.shotsFired,
        'accuracy': (gameData.accuracy * 100).toInt(),
        'survival_time': gameData.survivalTime.inSeconds,
        'asteroids_destroyed': gameData.asteroidsDestroyed,
        'pickups_collected': gameData.pickupsCollected,
        'damage_taken': gameData.damageTaken,
        'close_calls': gameData.closeCalls,
        'actions_per_second': gameData.actionsPerSecond,
        'reaction_times': gameData.reactionTimes,
      };

      // Call smart contract - AI evaluation happens on-chain!
      final response = await _writeContract(
        functionName: 'submit_game_results',
        args: [gameId, statsMap],
      );

      print('✅ AI evaluation complete!');
      return response['result'] as Map<String, dynamic>;
    } catch (e) {
      print('❌ Error submitting results: $e');
      rethrow;
    }
  }

  /// Validate challenge completion using AI
  Future<Map<String, dynamic>> validateChallenge({
    required String gameId,
    required String challengeDescription,
    required PlayerGameData gameData,
    required List<GameEvent> eventLog,
  }) async {
    try {
      print('🤖 Validating challenge with AI...');

      final statsMap = {
        'asteroids_destroyed': gameData.asteroidsDestroyed,
        'shots_fired': gameData.shotsFired,
        'pickups_collected': gameData.pickupsCollected,
        'damage_taken': gameData.damageTaken,
      };

      final eventsMap = eventLog.map((e) => {
        'timestamp': e.timestamp,
        'type': e.type,
        'details': e.details,
      }).toList();

      final response = await _writeContract(
        functionName: 'validate_challenge_completion',
        args: [gameId, challengeDescription, statsMap, eventsMap],
      );

      return response['result'] as Map<String, dynamic>;
    } catch (e) {
      print('❌ Error validating challenge: $e');
      rethrow;
    }
  }

  // ============================================
  // DISPUTE SYSTEM (Optimistic Democracy)
  // ============================================

  /// Flag a suspicious score for community review
  Future<String> flagSuspiciousScore({
    required String gameId,
    required String accusedPlayer,
    required String reason,
  }) async {
    try {
      print('🚩 Flagging suspicious score...');

      final response = await _writeContract(
        functionName: 'flag_suspicious_score',
        args: [gameId, accusedPlayer, reason],
      );

      final disputeId = response['result'] as String;
      print('✅ Dispute created: $disputeId');

      return disputeId;
    } catch (e) {
      print('❌ Error flagging score: $e');
      rethrow;
    }
  }

  /// Vote on a dispute (community governance)
  Future<bool> voteOnDispute({
    required String disputeId,
    required bool isFair, // true = fair, false = cheated
  }) async {
    try {
      final vote = isFair ? 'fair' : 'cheated';

      final response = await _writeContract(
        functionName: 'vote_on_dispute',
        args: [disputeId, vote],
      );

      return response['result'] as bool;
    } catch (e) {
      print('❌ Error voting: $e');
      return false;
    }
  }

  // ============================================
  // LEADERBOARD & STATS
  // ============================================

  /// Get weekly leaderboard
  Future<List<Map<String, dynamic>>> getWeeklyLeaderboard() async {
    try {
      final response = await _readContract(
        functionName: 'get_weekly_leaderboard',
        args: [],
      );

      return List<Map<String, dynamic>>.from(response['result']);
    } catch (e) {
      print('❌ Error getting leaderboard: $e');
      return [];
    }
  }

  /// Get player profile with total XP
  Future<Map<String, dynamic>?> getPlayerProfile(String playerAddress) async {
    try {
      final response = await _readContract(
        functionName: 'get_player_profile',
        args: [playerAddress],
      );

      final profile = response['result'] as Map<String, dynamic>;

      if (profile['exists'] == false) {
        return null;
      }

      return profile;
    } catch (e) {
      print('❌ Error getting profile: $e');
      return null;
    }
  }

  /// Get complete game results with AI evaluations
  Future<Map<String, dynamic>> getGameResults(String gameId) async {
    try {
      final response = await _readContract(
        functionName: 'get_game_results',
        args: [gameId],
      );

      return response['result'] as Map<String, dynamic>;
    } catch (e) {
      print('❌ Error getting game results: $e');
      rethrow;
    }
  }

  // ============================================
  // RPC HELPERS
  // ============================================

  /// Write to contract (costs gas, modifies state)
  Future<Map<String, dynamic>> _writeContract({
    required String functionName,
    required List<dynamic> args,
  }) async {
    final payload = {
      'jsonrpc': '2.0',
      'method': 'gen_writeContract',
      'params': {
        'address': contractAddress,
        'function_name': functionName,
        'args': args,
      },
      'id': DateTime.now().millisecondsSinceEpoch,
    };

    print('📤 Sending transaction: $functionName');

    final response = await http.post(
      Uri.parse(rpcUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception('RPC call failed: ${response.statusCode}');
    }

    final data = jsonDecode(response.body);

    if (data['error'] != null) {
      throw Exception('Contract error: ${data['error']}');
    }

    // Get transaction hash
    final txHash = data['result']['hash'];
    print('📝 Transaction hash: $txHash');

    // Wait for finalization
    final receipt = await _waitForTransaction(txHash);

    return receipt;
  }

  /// Read from contract (free, doesn't modify state)
  Future<Map<String, dynamic>> _readContract({
    required String functionName,
    required List<dynamic> args,
  }) async {
    final payload = {
      'jsonrpc': '2.0',
      'method': 'gen_call',
      'params': {
        'address': contractAddress,
        'function_name': functionName,
        'args': args,
      },
      'id': DateTime.now().millisecondsSinceEpoch,
    };

    final response = await http.post(
      Uri.parse(rpcUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw Exception('RPC call failed: ${response.statusCode}');
    }

    final data = jsonDecode(response.body);

    if (data['error'] != null) {
      throw Exception('Contract error: ${data['error']}');
    }

    return data;
  }

  /// Wait for transaction to be finalized
  Future<Map<String, dynamic>> _waitForTransaction(
      String txHash, {
        Duration timeout = const Duration(seconds: 60),
      }) async {
    print('⏳ Waiting for transaction finalization...');

    final startTime = DateTime.now();

    while (DateTime.now().difference(startTime) < timeout) {
      final payload = {
        'jsonrpc': '2.0',
        'method': 'gen_getTransactionReceipt',
        'params': {'hash': txHash},
        'id': DateTime.now().millisecondsSinceEpoch,
      };

      final response = await http.post(
        Uri.parse(rpcUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      final data = jsonDecode(response.body);

      if (data['result'] != null &&
          data['result']['status'] == 'FINALIZED') {
        print('✅ Transaction finalized!');
        return data['result'];
      }

      // Wait before retrying
      await Future.delayed(const Duration(seconds: 2));
    }

    throw Exception('Transaction timeout');
  }

  /// Get account balance
  Future<double> getBalance() async {
    try {
      final address = await getPlayerAddress();

      final payload = {
        'jsonrpc': '2.0',
        'method': 'balance',
        'params': {'address': address},
        'id': DateTime.now().millisecondsSinceEpoch,
      };

      final response = await http.post(
        Uri.parse(rpcUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      final data = jsonDecode(response.body);
      return (data['result'] as num).toDouble();
    } catch (e) {
      print('❌ Error getting balance: $e');
      return 0.0;
    }
  }
}