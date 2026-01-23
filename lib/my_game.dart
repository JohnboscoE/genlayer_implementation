import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/flame.dart';
import 'package:flame/game.dart';
import 'package:genlayer_shooter/components/asteroids.dart';
import 'package:genlayer_shooter/components/player.dart';
import 'components/audio_manager.dart';
import 'components/bomb.dart';
import 'components/explosion.dart';
import 'components/laser.dart';
import 'components/pickup.dart';
import 'components/shoot_button.dart';
import 'components/star.dart';
import 'services/room_manager.dart';

class MyGame extends FlameGame with HasKeyboardHandlerComponents , HasCollisionDetection{
  late Player player;
  late JoystickComponent joystick;
  late SpawnComponent _asteroidSpawner;
  late SpawnComponent _pickupSpawner;
  final Random _random = Random();
  late ShootButton _shootButton;
  int _score = 0;
  late TextComponent _scoreDisplay;
  late final AudioManager audioManager;

  bool isMultiplayer = false;
  String? roomId;
  String? playerId;
  String? playerName;
  final RoomManager _roomManager = RoomManager();

  MyGame();

  @override
  FutureOr<void> onLoad() async {
    await Flame.device.fullScreen();
    await Flame.device.setPortrait();

    audioManager = AudioManager();
    await add(audioManager);
    audioManager.playMusic();

    _createStars();
    //debugMode = true;

    // Auto-start for multiplayer
    if (isMultiplayer) {
      startGame();
    }

    return super.onLoad();
  }

  void startGame() async{
    await _createJoystick();
    await _createPlayer();
    _createShootButton();
    _createAsteroidSppawner();
    _createPickupSppawner();
    _createScoreDisplay();
  }

  Future<void> _createPlayer() async {
    player = Player()
      ..anchor = Anchor.center
      ..position = Vector2(size.x / 2, size.y * 0.8);
    add(player);
  }

  Future <void> _createJoystick() async {
    joystick = JoystickComponent(
      knob: SpriteComponent(sprite: await loadSprite("joystick_background.png"),
        size: Vector2.all(250),
      ),
      background: SpriteComponent(
        sprite:  await loadSprite("joystick_knob.png"),
        size: Vector2.all(100),
      ),
      anchor: Anchor.bottomLeft,
      position: Vector2(20, size.y -20),
      priority: 10,
    );
    add(joystick);
  }

  void _createShootButton(){
    _shootButton = ShootButton()
      ..anchor = Anchor.bottomRight
      .. position = Vector2(size.x -20, size.y -20)
      ..priority = 10;
    add(_shootButton);
  }

  void _createAsteroidSppawner(){
    _asteroidSpawner = SpawnComponent.periodRange(
      factory: (index) => Asteroid(position: _generateSpawnPosition()),
      minPeriod: 0.75, maxPeriod: 4,
      selfPositioning: true,
    );
    add(_asteroidSpawner);
  }

  void _createPickupSppawner(){
    _pickupSpawner = SpawnComponent.periodRange(
      factory: (index) => Pickup(
        position: _generateSpawnPosition(),
        pickupType:
        PickupType.values[_random.nextInt(PickupType.values.length)],
      ),      minPeriod: 3, maxPeriod: 10,
      selfPositioning: true,
    );
    add(_pickupSpawner);
  }

  Vector2 _generateSpawnPosition(){
    return Vector2(10 + _random.nextDouble()* (size.x -10 * 2),
      100,);
  }

  void _createScoreDisplay() {
    _score = 0;

    _scoreDisplay = TextComponent(
      text: '0',
      anchor: Anchor.topCenter,
      position: Vector2(size.x / 2, 20),
      priority: 10,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 48,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(
              color: Colors.black,
              offset: Offset(2, 2),
              blurRadius: 2,
            ),
          ],
        ),
      ),
    );

    add(_scoreDisplay);
  }

  void incrementScore(int amount) {
    _score += amount;
    _scoreDisplay.text = _score.toString();

    final ScaleEffect popEffect = ScaleEffect.to(
      Vector2.all(1.2),
      EffectController(
        duration: 0.05,
        alternate: true,
        curve: Curves.easeInOut,
      ),
    );

    _scoreDisplay.add(popEffect);

    // Update multiplayer score
    if (isMultiplayer && roomId != null && playerId != null) {
      _roomManager.updatePlayerScore(
        roomId: roomId!,
        playerId: playerId!,
        score: _score,
      );
    }
  }

  void _createStars() {
    for (int i = 0; i < 50; i++) {
      add(Star()..priority = -10);
    }
  }

  void playerDied() {
    print('🟢 playerDied called'); // DEBUG
    print('🟢 Current overlays: ${overlays.activeOverlays}'); // DEBUG

    // Stop spawning asteroids and pickups
    _asteroidSpawner.timer.stop();
    _pickupSpawner.timer.stop();

    //pauseEngine(); // Pause the game
    print('🟢 Engine paused'); // DEBUG

    if (!isMultiplayer) {
      overlays.add('GameOver');
      print('🟢 GameOver overlay added'); // DEBUG
    } else {
      // For multiplayer, just trigger the overlay to notify the screen
      overlays.add('GameOver');
    }

    print('🟢 Overlays after add: ${overlays.activeOverlays}'); // DEBUG
  }

  void restartGame() {
    print('🟡 restartGame called'); // DEBUG

    // Remove the overlay
    overlays.remove('GameOver');

    // Reset score
    _score = 0;
    _scoreDisplay.text = '0';

    // Remove all game objects
    children.whereType<Asteroid>().toList().forEach((asteroid) {
      asteroid.removeFromParent();
    });

    children.whereType<Laser>().toList().forEach((laser) {
      laser.removeFromParent();
    });

    children.whereType<Pickup>().toList().forEach((pickup) {
      pickup.removeFromParent();
    });

    children.whereType<Bomb>().toList().forEach((bomb) {
      bomb.removeFromParent();
    });

    children.whereType<Explosion>().toList().forEach((explosion) {
      explosion.removeFromParent();
    });

    // Remove old player
    children.whereType<Player>().toList().forEach((p) {
      p.removeFromParent();
    });

    // Create and add a new player
    player = Player()
      ..anchor = Anchor.center
      ..position = Vector2(size.x / 2, size.y * 0.8);
    add(player);

    // Restart spawners
    _asteroidSpawner.timer.start();
    _pickupSpawner.timer.start();

    // Resume the game engine
    resumeEngine();

    print('🟡 Game restarted');
  }

  void quitGame() {
    print('🟡 quitGame called');

    overlays.remove('GameOver');

    _score = 0;
    _scoreDisplay.text = '0';

    // Remove all game objects
    children.whereType<Asteroid>().toList().forEach((asteroid) {
      asteroid.removeFromParent();
    });

    children.whereType<Laser>().toList().forEach((laser) {
      laser.removeFromParent();
    });

    children.whereType<Pickup>().toList().forEach((pickup) {
      pickup.removeFromParent();
    });

    children.whereType<Bomb>().toList().forEach((bomb) {
      bomb.removeFromParent();
    });

    children.whereType<Explosion>().toList().forEach((explosion) {
      explosion.removeFromParent();
    });

    children.whereType<Player>().toList().forEach((p) {
      p.removeFromParent();
    });

    children.whereType<JoystickComponent>().toList().forEach((j) {
      j.removeFromParent();
    });

    children.whereType<ShootButton>().toList().forEach((b) {
      b.removeFromParent();
    });

    children.whereType<TextComponent>().toList().forEach((t) {
      t.removeFromParent();
    });

    // Stop spawners
    _asteroidSpawner.timer.stop();
    _pickupSpawner.timer.stop();

    children.whereType<SpawnComponent>().toList().forEach((s) {
      s.removeFromParent();
    });

    resumeEngine();
    overlays.add('Title');

    print('🟡 Back to title screen');
  }

}