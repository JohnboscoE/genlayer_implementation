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
import 'services/genlayer_service.dart';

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

  // Multiplayer properties
  bool isMultiplayer = false;
  String? roomId;
  String? playerId;
  String? playerName;
  final RoomManager _roomManager = RoomManager();

  // Wallet properties
  GenLayerService? genLayerService;
  String? walletAddress;
  bool isWalletConnected = false;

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

    // Show wallet button overlay
    overlays.add('WalletButton');

    return super.onLoad();
  }

  // ============================================
  // WALLET CONNECTION
  // ============================================


  String _generatePrivateKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return '0x${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  /// Connect wallet with auto-generated key
  Future<void> connectWallet() async {
    try {
      print('🔐 Generating new wallet...');

      // Generate random private key
      final privateKey = _generatePrivateKey();

      // Initialize GenLayer service
      genLayerService = GenLayerService(
        privateKey: privateKey,
      );

      // Set your deployed contract address here
      // TODO: Replace with your actual contract address after deployment
      genLayerService!.contractAddress = '0x86Cd41bD20FE44a1f2b8FF41DffdDdb26F1B77Df';

      // Test connection
      final connected = await genLayerService!.testConnection();

      if (connected) {
        // Get wallet address
        walletAddress = await genLayerService!.getPlayerAddress();
        isWalletConnected = true;

        print('✅ Wallet connected: $walletAddress');

        // Update overlay to show connected state
        overlays.remove('WalletButton');
        overlays.add('WalletButton');
      } else {
        print('❌ Failed to connect to GenLayer');
        print('💡 Make sure GenLayer Studio is running: genlayer up');
      }
    } catch (e) {
      print('❌ Wallet connection error: $e');
      print('💡 Check if GenLayer Studio is running at localhost:9151');
    }
  }

  // ============================================
  // GAME SETUP
  // ============================================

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

  void _createStars() {
    for (int i = 0; i < 50; i++) {
      add(Star()..priority = -10);
    }
  }

  // ============================================
  // GAME LOGIC
  // ============================================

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

  void playerDied() {
    print('🟢 playerDied called');
    print('🟢 Current overlays: ${overlays.activeOverlays}');

    // Stop spawning asteroids and pickups
    _asteroidSpawner.timer.stop();
    _pickupSpawner.timer.stop();

    print('🟢 Engine paused');

    if (!isMultiplayer) {
      overlays.add('GameOver');
      print('🟢 GameOver overlay added');
    } else {
      // For multiplayer, trigger the overlay
      overlays.add('GameOver');
    }

    print('🟢 Overlays after add: ${overlays.activeOverlays}');
  }

  void restartGame() {
    print('🟡 restartGame called');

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