# v0.1.0
# { "Depends": "py-genlayer:latest" }

from genlayer import *
import json
import typing


class SpaceShooterGame(gl.Contract):
    """
    Intelligent Contract for Space Shooter multiplayer game
    with AI-powered performance evaluation
    """

    # Store as JSON strings to avoid complex type requirements
    game_sessions_json: str
    player_stats_json: str
    disputes_json: str

    def __init__(self):
        """Initialize the Space Shooter game contract"""
        self.game_sessions_json = json.dumps({})
        self.player_stats_json = json.dumps({})
        self.disputes_json = json.dumps({})

    def _get_sessions(self) -> dict:
        return json.loads(self.game_sessions_json)

    def _save_sessions(self, sessions: dict):
        self.game_sessions_json = json.dumps(sessions)

    def _get_stats(self) -> dict:
        return json.loads(self.player_stats_json)

    def _save_stats(self, stats: dict):
        self.player_stats_json = json.dumps(stats)

    def _get_disputes(self) -> dict:
        return json.loads(self.disputes_json)

    def _save_disputes(self, disputes: dict):
        self.disputes_json = json.dumps(disputes)

    @gl.public.write
    def create_game_session(self, room_name: str, max_players: int) -> str:
        """Create a new multiplayer game session"""
        sessions = self._get_sessions()
        game_id = f"game_{len(sessions)}"

        sessions[game_id] = {
            'id': game_id,
            'room_name': room_name,
            'host': gl.msg_sender,
            'players': [],
            'max_players': max_players,
            'status': 'waiting',
            'results': {}
        }

        self._save_sessions(sessions)
        return game_id

    @gl.public.write
    def join_game_session(self, game_id: str, player_name: str) -> bool:
        """Join an existing game session"""
        sessions = self._get_sessions()

        if game_id not in sessions:
            return False

        session = sessions[game_id]

        if session['status'] != 'waiting':
            return False

        if len(session['players']) >= session['max_players']:
            return False

        session['players'].append({
            'address': gl.msg_sender,
            'name': player_name,
            'score': 0
        })

        self._save_sessions(sessions)
        return True

    @gl.public.write
    def start_game(self, game_id: str) -> bool:
        """Start the game (host only)"""
        sessions = self._get_sessions()

        if game_id not in sessions:
            return False

        session = sessions[game_id]

        if gl.msg_sender != session['host']:
            return False

        session['status'] = 'playing'
        self._save_sessions(sessions)
        return True

    @gl.public.write
    def submit_game_results(self, game_id: str, player_stats: dict) -> dict:
        """Submit game results and get AI evaluation"""

        sessions = self._get_sessions()

        if game_id not in sessions:
            return {'success': False, 'error': 'Game not found'}

        score = player_stats.get('score', 0)
        accuracy = player_stats.get('accuracy', 0)
        survival_time = player_stats.get('survival_time', 0)
        asteroids = player_stats.get('asteroids_destroyed', 0)
        damage = player_stats.get('damage_taken', 0)

        def evaluate_performance() -> typing.Any:
            """AI evaluates player performance"""

            prompt = f"""Evaluate this space shooter player's performance:

Statistics:
- Final Score: {score}
- Accuracy: {accuracy}%
- Survival Time: {survival_time} seconds
- Asteroids Destroyed: {asteroids}
- Damage Taken: {damage}

Rate the player on these metrics (0-100):
1. Aggression: How offensive was their playstyle?
2. Defense: How well did they avoid damage?
3. Efficiency: Resource management and accuracy
4. Creativity: Unique strategies and adaptability
5. Clutch Factor: Performance under pressure

Also determine:
- Overall playstyle category: "Aggressive", "Defensive", "Balanced", "Strategic", or "Chaotic"
- Bonus XP (0-100): Reward for exceptional play
- Brief assessment (2-3 sentences)

Respond with the following JSON format:
{{
    "aggression": 75,
    "defense": 60,
    "efficiency": 80,
    "creativity": 45,
    "clutch_factor": 90,
    "style_category": "Aggressive",
    "bonus_xp": 65,
    "assessment": "Strong offensive play with high accuracy"
}}

It is mandatory that you respond only using the JSON format above,
nothing else. Don't include any other words or characters,
your output must be only JSON without any formatting prefix or suffix.
This result should be perfectly parsable by a JSON parser without errors.
"""

            result = gl.nondet.exec_prompt(prompt).replace("```json", "").replace("```", "")
            return json.loads(result)

        # Use equivalence principle for AI consensus
        ai_eval = gl.eq_principle.strict_eq(evaluate_performance)

        # Calculate total XP
        base_xp = score
        style_bonus = ai_eval.get('bonus_xp', 0)
        total_xp = base_xp + style_bonus

        # Store results
        sessions[game_id]['results'][gl.msg_sender] = {
            'stats': player_stats,
            'ai_evaluation': ai_eval,
            'xp_earned': total_xp
        }
        self._save_sessions(sessions)

        # Update player profile
        stats = self._get_stats()
        if gl.msg_sender not in stats:
            stats[gl.msg_sender] = {
                'total_xp': 0,
                'games_played': 0,
                'best_score': 0
            }

        profile = stats[gl.msg_sender]
        profile['total_xp'] = profile['total_xp'] + total_xp
        profile['games_played'] = profile['games_played'] + 1
        profile['best_score'] = max(profile['best_score'], score)
        self._save_stats(stats)

        return {
            'success': True,
            'ai_evaluation': ai_eval,
            'xp_earned': total_xp
        }

    @gl.public.write
    def validate_challenge(self, challenge_desc: str, stats: dict) -> dict:
        """Validate challenge completion using AI"""

        stats_json = json.dumps(stats)

        def ai_validate_challenge() -> typing.Any:
            """AI validates if challenge was completed"""

            prompt = f"""Validate if the player completed this challenge:

CHALLENGE: "{challenge_desc}"

Player Statistics:
{stats_json}

Did the player genuinely complete this challenge based on the data?

Respond with the following JSON format:
{{
    "completed": true,
    "confidence": 0.95,
    "reasoning": "Detailed explanation of why the challenge was or wasn't completed"
}}

It is mandatory that you respond only using the JSON format above,
nothing else. Don't include any other words or characters,
your output must be only JSON without any formatting prefix or suffix.
This result should be perfectly parsable by a JSON parser without errors.
"""

            result = gl.nondet.exec_prompt(prompt).replace("```json", "").replace("```", "")
            return json.loads(result)

        validation = gl.eq_principle.strict_eq(ai_validate_challenge)

        # Award bonus if completed
        bonus_xp = 0
        if validation.get('completed', False) and validation.get('confidence', 0) > 0.8:
            bonus_xp = 100
            player_stats = self._get_stats()
            if gl.msg_sender in player_stats:
                player_stats[gl.msg_sender]['total_xp'] = player_stats[gl.msg_sender]['total_xp'] + bonus_xp
                self._save_stats(player_stats)

        return {
            'success': True,
            'completed': validation.get('completed', False),
            'bonus_xp': bonus_xp,
            'validation': validation
        }

    @gl.public.write
    def flag_suspicious_score(self, game_id: str, accused: str, reason: str) -> str:
        """Flag a suspicious score for community review"""

        disputes = self._get_disputes()
        sessions = self._get_sessions()

        dispute_id = f"dispute_{len(disputes)}"

        if game_id not in sessions:
            return "Invalid game"

        session = sessions[game_id]
        if accused not in session['results']:
            return "Player not found"

        accused_stats = session['results'][accused]['stats']
        accused_accuracy = accused_stats.get('accuracy', 0)
        accused_score = accused_stats.get('score', 0)

        def ai_analyze_cheating() -> typing.Any:
            """AI analyzes gameplay for cheating"""

            prompt = f"""Analyze this gameplay data for signs of cheating or bot usage:

Player Statistics:
- Accuracy: {accused_accuracy}%
- Score: {accused_score}

Accuser's Reason: "{reason}"

Is this gameplay pattern suspicious? Consider inhuman accuracy, impossible reaction times, bot-like patterns.

Respond with the following JSON format:
{{
    "suspicious": false,
    "confidence": 0.65,
    "suspicion_level": "low",
    "reasoning": "Detailed analysis of the gameplay",
    "recommendation": "allow"
}}

It is mandatory that you respond only using the JSON format above,
nothing else. Don't include any other words or characters,
your output must be only JSON without any formatting prefix or suffix.
This result should be perfectly parsable by a JSON parser without errors.
"""

            result = gl.nondet.exec_prompt(prompt).replace("```json", "").replace("```", "")
            return json.loads(result)

        cheat_analysis = gl.eq_principle.strict_eq(ai_analyze_cheating)

        disputes[dispute_id] = {
            'game_id': game_id,
            'accuser': gl.msg_sender,
            'accused': accused,
            'reason': reason,
            'analysis': cheat_analysis,
            'votes': {},
            'status': 'open'
        }

        self._save_disputes(disputes)
        return dispute_id

    @gl.public.write
    def vote_on_dispute(self, dispute_id: str, vote: str) -> bool:
        """Vote on dispute (fair/cheated)"""
        disputes = self._get_disputes()

        if dispute_id not in disputes:
            return False

        dispute = disputes[dispute_id]

        if dispute['status'] != 'open':
            return False

        if vote not in ['fair', 'cheated']:
            return False

        dispute['votes'][gl.msg_sender] = vote

        # Resolve if 10+ votes
        if len(dispute['votes']) >= 10:
            fair_count = sum(1 for v in dispute['votes'].values() if v == 'fair')
            cheat_count = len(dispute['votes']) - fair_count

            if cheat_count > fair_count:
                # Invalidate score
                sessions = self._get_sessions()
                game_id = dispute['game_id']
                accused = dispute['accused']
                if accused in sessions[game_id]['results']:
                    sessions[game_id]['results'][accused]['invalidated'] = True
                self._save_sessions(sessions)

                dispute['resolution'] = 'cheated'
            else:
                dispute['resolution'] = 'fair'

            dispute['status'] = 'resolved'

            # Reward correct voters with 25 XP
            player_stats = self._get_stats()
            for voter, v in dispute['votes'].items():
                if v == dispute['resolution']:
                    if voter in player_stats:
                        player_stats[voter]['total_xp'] = player_stats[voter]['total_xp'] + 25
            self._save_stats(player_stats)

        self._save_disputes(disputes)
        return True

    @gl.public.view
    def get_player_profile(self, player: str) -> dict:
        """Get player stats and total XP"""
        stats = self._get_stats()
        if player not in stats:
            return {'exists': False}
        return stats[player]

    @gl.public.view
    def get_game_results(self, game_id: str) -> dict:
        """Get complete game results with AI evaluations"""
        sessions = self._get_sessions()
        if game_id not in sessions:
            return {'error': 'Game not found'}
        return sessions[game_id]

    @gl.public.view
    def get_dispute(self, dispute_id: str) -> dict:
        """Get dispute details"""
        disputes = self._get_disputes()
        if dispute_id not in disputes:
            return {'error': 'Dispute not found'}
        return disputes[dispute_id]