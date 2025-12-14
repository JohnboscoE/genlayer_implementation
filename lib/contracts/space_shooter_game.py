# contracts/space_shooter_game.py
# GenLayer Intelligent Contract for Space Shooter Game with AI Evaluation

from genlayer import *

class SpaceShooterGame(gl.Contract):
    """
    Intelligent Contract for managing Space Shooter multiplayer games
    with AI-powered performance evaluation and XP distribution
    """

    # Storage
    game_sessions: dict  # game_id -> GameSession
    player_stats: dict   # player_address -> PlayerProfile
    weekly_leaderboard: dict  # week_number -> list of scores
    disputes: dict       # dispute_id -> DisputeRecord

    def __init__(self):
        self.game_sessions = {}
        self.player_stats = {}
        self.weekly_leaderboard = {}
        self.disputes = {}

    # ============================================
    # GAME SESSION MANAGEMENT
    # ============================================

    def create_game_session(self, room_name: str, max_players: int = 20) -> str:
        """Create a new multiplayer game session"""
        game_id = f"game_{len(self.game_sessions)}"

        self.game_sessions[game_id] = {
            'id': game_id,
            'room_name': room_name,
            'host': gl.msg_sender,
            'players': [],
            'max_players': max_players,
            'status': 'waiting',  # waiting, playing, finished
            'start_time': 0,
            'end_time': 0,
            'results': {}
        }

        return game_id

    def join_game_session(self, game_id: str, player_name: str) -> bool:
        """Join an existing game session"""
        if game_id not in self.game_sessions:
            return False

        session = self.game_sessions[game_id]

        if session['status'] != 'waiting':
            return False

        if len(session['players']) >= session['max_players']:
            return False

        player_data = {
            'address': gl.msg_sender,
            'name': player_name,
            'score': 0,
            'is_alive': True
        }

        session['players'].append(player_data)
        return True

    def start_game(self, game_id: str) -> bool:
        """Start the game (host only)"""
        if game_id not in self.game_sessions:
            return False

        session = self.game_sessions[game_id]

        if gl.msg_sender != session['host']:
            return False

        if session['status'] != 'waiting':
            return False

        session['status'] = 'playing'
        session['start_time'] = gl.block.number
        return True

    # ============================================
    # AI PERFORMANCE EVALUATION
    # ============================================

    def submit_game_results(
        self,
        game_id: str,
        player_stats: dict  # {shots_fired, accuracy, survival_time, etc.}
    ) -> dict:
        """
        Submit game results and get AI evaluation
        Uses GenLayer's AI consensus to evaluate performance
        """
        if game_id not in self.game_sessions:
            return {'success': False, 'error': 'Game not found'}

        session = self.game_sessions[game_id]

        # Non-deterministic AI evaluation block
        def evaluate_performance():
            prompt = f"""
Evaluate this space shooter player's performance:

Statistics:
- Final Score: {player_stats['score']}
- Shots Fired: {player_stats['shots_fired']}
- Accuracy: {player_stats['accuracy']}%
- Survival Time: {player_stats['survival_time']}s
- Asteroids Destroyed: {player_stats['asteroids_destroyed']}
- Pickups Collected: {player_stats['pickups_collected']}
- Damage Taken: {player_stats['damage_taken']}
- Close Calls: {player_stats['close_calls']}

Rate the player on these metrics (0-100):
1. Aggression: How offensive was their playstyle?
2. Defense: How well did they avoid damage?
3. Efficiency: Resource management and accuracy
4. Creativity: Unique strategies and adaptability
5. Clutch Factor: Performance under pressure

Also determine:
- Overall playstyle category: "Aggressive", "Defensive", "Balanced", "Strategic", or "Chaotic"
- Bonus XP (0-100): Reward for exceptional play

Return ONLY a valid JSON object with this exact structure:
{{
  "aggression": 75,
  "defense": 60,
  "efficiency": 80,
  "creativity": 45,
  "clutch_factor": 90,
  "style_category": "Aggressive",
  "bonus_xp": 65,
  "assessment": "2-3 sentence performance summary"
}}
"""

            # Use GenLayer's AI prompt execution
            ai_response = gl.exec_prompt(prompt)

            # Parse JSON response (GenLayer AI returns structured data)
            import json
            return json.loads(ai_response)

        # Use equivalence principle for AI consensus
        # Multiple validators will run this and reach consensus
        ai_eval = gl.eq_principle_llm_call(evaluate_performance)

        # Calculate total XP
        base_xp = player_stats['score']
        style_bonus = ai_eval['bonus_xp']
        rank_bonus = self._calculate_rank_bonus(game_id, gl.msg_sender)
        total_xp = base_xp + style_bonus + rank_bonus

        # Store results
        session['results'][gl.msg_sender] = {
            'stats': player_stats,
            'ai_evaluation': ai_eval,
            'xp_earned': total_xp,
            'timestamp': gl.block.number
        }

        # Update player profile
        self._update_player_profile(gl.msg_sender, player_stats, total_xp)

        return {
            'success': True,
            'ai_evaluation': ai_eval,
            'xp_earned': total_xp
        }

    # ============================================
    # CHALLENGE VALIDATION
    # ============================================

    def validate_challenge_completion(
        self,
        game_id: str,
        challenge_description: str,
        player_stats: dict,
        event_log: list
    ) -> dict:
        """
        Use AI to validate if player completed a natural language challenge
        """

        def check_challenge():
            prompt = f"""
Validate if the player completed this challenge:

CHALLENGE: "{challenge_description}"

Player Performance:
{json.dumps(player_stats, indent=2)}

Recent Game Events (last 50):
{json.dumps(event_log[:50], indent=2)}

Did the player genuinely complete this challenge?
Consider the challenge description and verify against the actual data.

Return ONLY a valid JSON object:
{{
  "completed": true/false,
  "confidence": 0.95,
  "reasoning": "Detailed explanation",
  "suspicious_activity": false
}}
"""

            ai_response = gl.exec_prompt(prompt)
            import json
            return json.loads(ai_response)

        # AI consensus on challenge completion
        validation = gl.eq_principle_llm_call(check_challenge)

        # Award bonus XP if completed
        if validation['completed'] and validation['confidence'] > 0.8:
            bonus_xp = 100  # Challenge completion bonus
            self._award_bonus_xp(gl.msg_sender, bonus_xp)

            return {
                'success': True,
                'completed': True,
                'bonus_xp': bonus_xp,
                'validation': validation
            }

        return {
            'success': True,
            'completed': False,
            'validation': validation
        }

    # ============================================
    # CHEAT DETECTION
    # ============================================

    def flag_suspicious_score(self, game_id: str, accused_player: str, reason: str) -> str:
        """
        Flag a suspicious score for community review
        Uses Optimistic Democracy for dispute resolution
        """

        dispute_id = f"dispute_{len(self.disputes)}"

        if game_id not in self.game_sessions:
            return "Invalid game ID"

        session = self.game_sessions[game_id]

        if accused_player not in session['results']:
            return "Player not found in game results"

        # Get accused player's stats
        accused_stats = session['results'][accused_player]

        # AI analyzes if suspicious
        def analyze_for_cheating():
            prompt = f"""
Analyze this gameplay data for signs of cheating or bot usage:

Player Stats:
- Accuracy: {accused_stats['stats']['accuracy']}%
- Actions Per Second: {accused_stats['stats'].get('actions_per_second', 0)}
- Score: {accused_stats['stats']['score']}
- Reaction Times: {accused_stats['stats'].get('reaction_times', [])}

Accuser's Reason: "{reason}"

Is this gameplay pattern suspicious?
Consider: inhuman accuracy, impossible reaction times, bot-like patterns

Return ONLY valid JSON:
{{
  "suspicious": true/false,
  "confidence": 0.85,
  "suspicion_level": "none/low/medium/high/extreme",
  "reasoning": "Detailed analysis",
  "recommendation": "allow/review/flag/ban"
}}
"""

            ai_response = gl.exec_prompt(prompt)
            import json
            return json.loads(ai_response)

        # AI consensus on cheating
        cheat_analysis = gl.eq_principle_llm_call(analyze_for_cheating)

        # Create dispute
        self.disputes[dispute_id] = {
            'id': dispute_id,
            'game_id': game_id,
            'accuser': gl.msg_sender,
            'accused': accused_player,
            'reason': reason,
            'ai_analysis': cheat_analysis,
            'votes': {},  # voter -> 'fair' or 'cheated'
            'status': 'open',  # open, resolved
            'resolution': None
        }

        # If AI has high confidence of cheating, auto-flag
        if cheat_analysis['suspicious'] and cheat_analysis['confidence'] > 0.9:
            self.disputes[dispute_id]['status'] = 'auto_flagged'

        return dispute_id

    def vote_on_dispute(self, dispute_id: str, vote: str) -> bool:
        """
        Community votes on disputed scores
        Implements Optimistic Democracy
        """
        if dispute_id not in self.disputes:
            return False

        dispute = self.disputes[dispute_id]

        if dispute['status'] != 'open':
            return False

        if vote not in ['fair', 'cheated']:
            return False

        # Record vote
        dispute['votes'][gl.msg_sender] = vote

        # Check if enough votes to resolve (e.g., 10 votes)
        if len(dispute['votes']) >= 10:
            self._resolve_dispute(dispute_id)

        return True

    def _resolve_dispute(self, dispute_id: str):
        """Resolve dispute based on majority vote"""
        dispute = self.disputes[dispute_id]

        fair_votes = sum(1 for v in dispute['votes'].values() if v == 'fair')
        cheat_votes = len(dispute['votes']) - fair_votes

        # Majority wins
        if cheat_votes > fair_votes:
            # Invalidate score
            game_session = self.game_sessions[dispute['game_id']]
            accused = dispute['accused']

            if accused in game_session['results']:
                game_session['results'][accused]['invalidated'] = True
                game_session['results'][accused]['xp_earned'] = 0

            dispute['resolution'] = 'cheated'
        else:
            dispute['resolution'] = 'fair'

        dispute['status'] = 'resolved'

        # Reward voters who voted with majority (incentivize honest voting)
        majority_vote = dispute['resolution']
        for voter, vote in dispute['votes'].items():
            if vote == majority_vote:
                self._award_bonus_xp(voter, 25)  # Reward for correct vote

    # ============================================
    # LEADERBOARD & STATS
    # ============================================

    def get_weekly_leaderboard(self) -> list:
        """Get current week's top players"""
        week_number = gl.block.number // 50400  # ~1 week in blocks

        if week_number not in self.weekly_leaderboard:
            return []

        return self.weekly_leaderboard[week_number]

    def get_player_profile(self, player: str) -> dict:
        """Get player's overall stats and XP"""
        if player not in self.player_stats:
            return {'exists': False}

        return self.player_stats[player]

    def get_game_results(self, game_id: str) -> dict:
        """Get complete game results with AI evaluations"""
        if game_id not in self.game_sessions:
            return {'error': 'Game not found'}

        session = self.game_sessions[game_id]

        # Sort players by score
        sorted_results = sorted(
            session['results'].items(),
            key=lambda x: x[1]['stats']['score'],
            reverse=True
        )

        return {
            'game_id': game_id,
            'room_name': session['room_name'],
            'status': session['status'],
            'results': sorted_results
        }

    # ============================================
    # INTERNAL HELPERS
    # ============================================

    def _calculate_rank_bonus(self, game_id: str, player: str) -> int:
        """Calculate XP bonus based on rank"""
        session = self.game_sessions[game_id]

        # Get all scores
        scores = [(p, r['stats']['score']) for p, r in session['results'].items()]
        scores.sort(key=lambda x: x[1], reverse=True)

        # Find player rank
        rank = next((i + 1 for i, (p, _) in enumerate(scores) if p == player), 0)

        # Rank bonuses
        if rank == 1:
            return 200
        elif rank == 2:
            return 150
        elif rank == 3:
            return 100
        elif rank <= 5:
            return 50
        else:
            return 25

    def _update_player_profile(self, player: str, game_stats: dict, xp_earned: int):
        """Update player's cumulative stats"""
        if player not in self.player_stats:
            self.player_stats[player] = {
                'address': player,
                'total_xp': 0,
                'games_played': 0,
                'total_score': 0,
                'best_score': 0,
                'avg_accuracy': 0,
                'total_asteroids': 0
            }

        profile = self.player_stats[player]
        profile['total_xp'] += xp_earned
        profile['games_played'] += 1
        profile['total_score'] += game_stats['score']
        profile['best_score'] = max(profile['best_score'], game_stats['score'])
        profile['total_asteroids'] += game_stats.get('asteroids_destroyed', 0)

        # Update weekly leaderboard
        week_number = gl.block.number // 50400
        if week_number not in self.weekly_leaderboard:
            self.weekly_leaderboard[week_number] = []

        self.weekly_leaderboard[week_number].append({
            'player': player,
            'xp': xp_earned,
            'score': game_stats['score']
        })

    def _award_bonus_xp(self, player: str, amount: int):
        """Award bonus XP to player"""
        if player in self.player_stats:
            self.player_stats[player]['total_xp'] += amount