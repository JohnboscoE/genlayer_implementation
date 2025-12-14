// services/ai_evaluation_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;

class AIEvaluationService {

  static const String apiEndpoint = 'https://devconnect-25-studio.genlayer.com/api';


  static Future<AIPerformanceReport> evaluatePerformance({
    required PlayerGameData gameData,
    required String playerName,
  }) async {
    final prompt = _buildEvaluationPrompt(gameData, playerName);

    try {
      final response = await _callAI(prompt);
      return _parsePerformanceReport(response);
    } catch (e) {
      print('AI Evaluation Error: $e');
      return _getFallbackReport(gameData);
    }
  }

  // Natural language challenge validation
  static Future<ChallengeValidation> validateChallenge({
    required String challengeDescription,
    required PlayerGameData gameData,
    required List<GameEvent> eventLog,
  }) async {
    final prompt = _buildValidationPrompt(
      challengeDescription,
      gameData,
      eventLog,
    );

    try {
      final response = await _callAI(prompt);
      return _parseValidation(response);
    } catch (e) {
      print('Challenge Validation Error: $e');
      return ChallengeValidation(
        isValid: false,
        confidence: 0.0,
        reasoning: 'Validation failed: $e',
      );
    }
  }

  // Detect suspicious gameplay patterns
  static Future<CheatDetectionReport> detectCheating({
    required PlayerGameData gameData,
    required List<GameEvent> eventLog,
  }) async {
    final prompt = _buildCheatDetectionPrompt(gameData, eventLog);

    try {
      final response = await _callAI(prompt);
      return _parseCheatReport(response);
    } catch (e) {
      print('Cheat Detection Error: $e');
      return CheatDetectionReport(
        isSuspicious: false,
        confidence: 0.0,
        reasoning: 'Analysis failed',
        flags: [],
      );
    }
  }

  // Generate mid-game challenges
  static Future<List<MidGameChallenge>> generateChallenges({
    required PlayerGameData currentGameData,
    required String difficulty,
  }) async {
    final prompt = '''
Generate 3 unique mid-game challenges for a space shooter game.
Current player stats:
- Score: ${currentGameData.score}
- Accuracy: ${(currentGameData.accuracy * 100).toStringAsFixed(1)}%
- Survival time: ${currentGameData.survivalTime.inSeconds}s
- Asteroids destroyed: ${currentGameData.asteroidsDestroyed}

Difficulty: $difficulty

Challenges should be:
1. Achievable within 30-60 seconds
2. Clearly measurable
3. Appropriate for current skill level
4. Fun and engaging

Return as JSON array:
[
  {
    "title": "Speed Demon",
    "description": "Destroy 10 asteroids in 30 seconds",
    "timeLimit": 30,
    "xpReward": 50,
    "trackingMetric": "asteroidsDestroyed",
    "targetValue": 10
  }
]
''';

    try {
      final response = await _callAI(prompt);
      return _parseChallenges(response);
    } catch (e) {
      print('Challenge Generation Error: $e');
      return _getDefaultChallenges();
    }
  }

  // Build evaluation prompt
  static String _buildEvaluationPrompt(PlayerGameData data, String name) {
    return '''
You are an expert game analyst evaluating a player's performance in a space shooter game.

Player: $name
Final Score: ${data.score}

Statistics:
- Survival Time: ${data.survivalTime.inMinutes} minutes ${data.survivalTime.inSeconds % 60} seconds
- Shots Fired: ${data.shotsFired}
- Shots Hit: ${data.shotsHit}
- Accuracy: ${(data.accuracy * 100).toStringAsFixed(1)}%
- Asteroids Destroyed: ${data.asteroidsDestroyed}
- Pickups Collected: ${data.pickupsCollected}
- Shields Used: ${data.shieldsUsed}
- Damage Taken: ${data.damageTaken}
- Close Calls: ${data.closeCalls} (near-death moments survived)

Playstyle Indicators:
- Avg Distance from Asteroids: ${data.avgDistanceFromDanger.toStringAsFixed(1)}
- Movement Variance: ${data.movementVariance.toStringAsFixed(2)} (higher = more erratic)
- Risk-Taking Score: ${data.riskTakingScore.toStringAsFixed(1)}/10

Analyze this player's performance and rate them on:
1. AGGRESSION (0-100): How offensive/aggressive was their playstyle?
2. DEFENSE (0-100): How well did they avoid damage and use defensive tactics?
3. EFFICIENCY (0-100): Score per shot, resource management
4. CREATIVITY (0-100): Unique movement patterns, unconventional strategies
5. CLUTCH_FACTOR (0-100): Performance under pressure, comeback potential

Also provide:
- Overall assessment (2-3 sentences)
- Standout moments (if any notable patterns)
- Style category: "Aggressive", "Defensive", "Balanced", "Strategic", or "Chaotic"
- Bonus XP (0-100) for exceptional play

Return ONLY valid JSON:
{
  "aggression": 75,
  "defense": 60,
  "efficiency": 80,
  "creativity": 45,
  "clutchFactor": 90,
  "assessment": "...",
  "standoutMoments": ["...", "..."],
  "styleCategory": "Aggressive",
  "bonusXP": 65
}
''';
  }

  // Build validation prompt
  static String _buildValidationPrompt(
      String challenge,
      PlayerGameData data,
      List<GameEvent> events,
      ) {
    final eventSummary = events.take(50).map((e) =>
    '${e.timestamp.toStringAsFixed(1)}s: ${e.type} ${e.details}'
    ).join('\n');

    return '''
Validate if a player completed this challenge:

CHALLENGE: "$challenge"

Player Stats:
- Shots fired: ${data.shotsFired}
- Asteroids destroyed: ${data.asteroidsDestroyed}
- Movement distance: ${data.totalDistanceMoved}
- Pickups collected: ${data.pickupsCollected}
- Shields used: ${data.shieldsUsed}

Recent Events (last 50):
$eventSummary

Based on the challenge description and the data, did the player genuinely complete this challenge?

Return ONLY valid JSON:
{
  "completed": true/false,
  "confidence": 0.95,
  "reasoning": "Detailed explanation of why/why not",
  "suspiciousActivity": false,
  "notes": "Any additional observations"
}
''';
  }

  // Build cheat detection prompt
  static String _buildCheatDetectionPrompt(
      PlayerGameData data,
      List<GameEvent> events,
      ) {
    // Calculate statistical anomalies
    final avgReactionTime = data.reactionTimes.isEmpty
        ? 0
        : data.reactionTimes.reduce((a, b) => a + b) / data.reactionTimes.length;

    return '''
Analyze this gameplay data for signs of cheating or bot usage:

Performance Metrics:
- Accuracy: ${(data.accuracy * 100).toStringAsFixed(1)}%
- Avg Reaction Time: ${(avgReactionTime * 1000).toStringAsFixed(0)}ms
- Actions Per Second: ${data.actionsPerSecond.toStringAsFixed(1)}
- Score Per Minute: ${(data.score / data.survivalTime.inMinutes).toStringAsFixed(0)}

Statistical Analysis:
- Reaction time variance: ${_calculateVariance(data.reactionTimes).toStringAsFixed(3)}
- Movement pattern entropy: ${data.movementEntropy.toStringAsFixed(2)}
- Impossible shots: ${data.impossibleShots}
- Perfect sequences: ${data.perfectSequences}

Red Flags:
${data.accuracy > 0.95 ? '⚠️ Accuracy above 95%' : ''}
${avgReactionTime < 0.1 ? '⚠️ Reaction time below 100ms' : ''}
${data.actionsPerSecond > 20 ? '⚠️ Actions per second > 20' : ''}
${data.impossibleShots > 0 ? '⚠️ Impossible shot angles detected' : ''}

Is this gameplay pattern:
1. Humanly possible?
2. Consistent with skilled human play?
3. Showing signs of automation/scripting?

Return ONLY valid JSON:
{
  "suspicious": true/false,
  "confidence": 0.85,
  "suspicionLevel": "none/low/medium/high/extreme",
  "reasoning": "Detailed analysis",
  "redFlags": ["flag1", "flag2"],
  "recommendation": "allow/review/flag/ban"
}
''';
  }

  // Call AI API (placeholder - replace with GenLayer SDK)
  static Future<String> _callAI(String prompt) async {
    // TODO: Replace with actual GenLayer Intelligent Contract call
    // For now, this is a placeholder structure

    final response = await http.post(
      Uri.parse(apiEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': 'YOUR_API_KEY', // Use GenLayer API key
        'anthropic-version': '2023-06-01',
      },
      body: jsonEncode({
        'model': 'claude-sonnet-4-20250514',
        'max_tokens': 1024,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['content'][0]['text'];
    } else {
      throw Exception('AI API call failed: ${response.statusCode}');
    }
  }


  static AIPerformanceReport _parsePerformanceReport(String response) {
    try {
      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}') + 1;
      final jsonStr = response.substring(jsonStart, jsonEnd);
      final data = jsonDecode(jsonStr);

      return AIPerformanceReport(
        aggression: data['aggression'],
        defense: data['defense'],
        efficiency: data['efficiency'],
        creativity: data['creativity'],
        clutchFactor: data['clutchFactor'],
        assessment: data['assessment'],
        standoutMoments: List<String>.from(data['standoutMoments'] ?? []),
        styleCategory: data['styleCategory'],
        bonusXP: data['bonusXP'],
      );
    } catch (e) {
      print('Parse error: $e');
      throw Exception('Failed to parse AI response');
    }
  }

  // Parse validation
  static ChallengeValidation _parseValidation(String response) {
    try {
      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}') + 1;
      final jsonStr = response.substring(jsonStart, jsonEnd);
      final data = jsonDecode(jsonStr);

      return ChallengeValidation(
        isValid: data['completed'],
        confidence: data['confidence'],
        reasoning: data['reasoning'],
        suspiciousActivity: data['suspiciousActivity'] ?? false,
        notes: data['notes'],
      );
    } catch (e) {
      throw Exception('Failed to parse validation');
    }
  }

  // Parse cheat report
  static CheatDetectionReport _parseCheatReport(String response) {
    try {
      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}') + 1;
      final jsonStr = response.substring(jsonStart, jsonEnd);
      final data = jsonDecode(jsonStr);

      return CheatDetectionReport(
        isSuspicious: data['suspicious'],
        confidence: data['confidence'],
        reasoning: data['reasoning'],
        flags: List<String>.from(data['redFlags'] ?? []),
        suspicionLevel: data['suspicionLevel'],
        recommendation: data['recommendation'],
      );
    } catch (e) {
      throw Exception('Failed to parse cheat report');
    }
  }

  // Parse challenges
  static List<MidGameChallenge> _parseChallenges(String response) {
    try {
      final jsonStart = response.indexOf('[');
      final jsonEnd = response.lastIndexOf(']') + 1;
      final jsonStr = response.substring(jsonStart, jsonEnd);
      final List<dynamic> data = jsonDecode(jsonStr);

      return data.map((item) => MidGameChallenge(
        title: item['title'],
        description: item['description'],
        timeLimit: item['timeLimit'],
        xpReward: item['xpReward'],
        trackingMetric: item['trackingMetric'],
        targetValue: item['targetValue'],
      )).toList();
    } catch (e) {
      return _getDefaultChallenges();
    }
  }

  // Fallback methods
  static AIPerformanceReport _getFallbackReport(PlayerGameData data) {
    return AIPerformanceReport(
      aggression: 50,
      defense: 50,
      efficiency: 50,
      creativity: 50,
      clutchFactor: 50,
      assessment: 'AI evaluation unavailable',
      standoutMoments: [],
      styleCategory: 'Balanced',
      bonusXP: 0,
    );
  }

  static List<MidGameChallenge> _getDefaultChallenges() {
    return [
      MidGameChallenge(
        title: 'Quick Draw',
        description: 'Destroy 10 asteroids in 30 seconds',
        timeLimit: 30,
        xpReward: 50,
        trackingMetric: 'asteroidsDestroyed',
        targetValue: 10,
      ),
      MidGameChallenge(
        title: 'Untouchable',
        description: 'Survive 60 seconds without taking damage',
        timeLimit: 60,
        xpReward: 75,
        trackingMetric: 'damageTaken',
        targetValue: 0,
      ),
      MidGameChallenge(
        title: 'Collector',
        description: 'Collect 5 pickups in 45 seconds',
        timeLimit: 45,
        xpReward: 40,
        trackingMetric: 'pickupsCollected',
        targetValue: 5,
      ),
    ];
  }

  static double _calculateVariance(List<double> values) {
    if (values.isEmpty) return 0;
    final mean = values.reduce((a, b) => a + b) / values.length;
    final squaredDiffs = values.map((v) => (v - mean) * (v - mean));
    return squaredDiffs.reduce((a, b) => a + b) / values.length;
  }
}

// Data models
class PlayerGameData {
  final int score;
  final Duration survivalTime;
  final int shotsFired;
  final int shotsHit;
  final int asteroidsDestroyed;
  final int pickupsCollected;
  final int shieldsUsed;
  final int damageTaken;
  final int closeCalls;
  final double avgDistanceFromDanger;
  final double movementVariance;
  final double riskTakingScore;
  final double actionsPerSecond;
  final List<double> reactionTimes;
  final double movementEntropy;
  final int impossibleShots;
  final int perfectSequences;
  final double totalDistanceMoved;

  double get accuracy => shotsFired > 0 ? shotsHit / shotsFired : 0;

  PlayerGameData({
    required this.score,
    required this.survivalTime,
    required this.shotsFired,
    required this.shotsHit,
    required this.asteroidsDestroyed,
    required this.pickupsCollected,
    required this.shieldsUsed,
    required this.damageTaken,
    this.closeCalls = 0,
    this.avgDistanceFromDanger = 0,
    this.movementVariance = 0,
    this.riskTakingScore = 5.0,
    this.actionsPerSecond = 0,
    this.reactionTimes = const [],
    this.movementEntropy = 0,
    this.impossibleShots = 0,
    this.perfectSequences = 0,
    this.totalDistanceMoved = 0,
  });
}

class GameEvent {
  final double timestamp;
  final String type;
  final String details;

  GameEvent({
    required this.timestamp,
    required this.type,
    required this.details,
  });
}

class AIPerformanceReport {
  final int aggression;
  final int defense;
  final int efficiency;
  final int creativity;
  final int clutchFactor;
  final String assessment;
  final List<String> standoutMoments;
  final String styleCategory;
  final int bonusXP;

  AIPerformanceReport({
    required this.aggression,
    required this.defense,
    required this.efficiency,
    required this.creativity,
    required this.clutchFactor,
    required this.assessment,
    required this.standoutMoments,
    required this.styleCategory,
    required this.bonusXP,
  });
}

class ChallengeValidation {
  final bool isValid;
  final double confidence;
  final String reasoning;
  final bool suspiciousActivity;
  final String? notes;

  ChallengeValidation({
    required this.isValid,
    required this.confidence,
    required this.reasoning,
    this.suspiciousActivity = false,
    this.notes,
  });
}

class CheatDetectionReport {
  final bool isSuspicious;
  final double confidence;
  final String reasoning;
  final List<String> flags;
  final String? suspicionLevel;
  final String? recommendation;

  CheatDetectionReport({
    required this.isSuspicious,
    required this.confidence,
    required this.reasoning,
    required this.flags,
    this.suspicionLevel,
    this.recommendation,
  });
}

class MidGameChallenge {
  final String title;
  final String description;
  final int timeLimit;
  final int xpReward;
  final String trackingMetric;
  final num targetValue;

  MidGameChallenge({
    required this.title,
    required this.description,
    required this.timeLimit,
    required this.xpReward,
    required this.trackingMetric,
    required this.targetValue,
  });
}