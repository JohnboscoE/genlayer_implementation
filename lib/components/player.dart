import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/services.dart';
import 'package:genlayer_shooter/components/laser.dart';
import 'package:genlayer_shooter/components/pickup.dart';
import 'package:genlayer_shooter/components/shield.dart';
import 'package:genlayer_shooter/my_game.dart';

import 'asteroids.dart';
import 'bomb.dart';
import 'explosion.dart';

class Player extends SpriteAnimationComponent
    with HasGameReference<MyGame>, KeyboardHandler, CollisionCallbacks {
  bool _isShooting = false;
  final double _fireCooldown = 0.2;
  double _elapsedFireTime = 0.0;
  final Vector2 _keyboardMovement = Vector2.zero();
  bool _isDestroyed = false;
  final Random _random = Random();
  late Timer _explosionTimer;
  late Timer _laserPowerupTimer;
  Shield? activeShield;

  Player() {
    _explosionTimer = Timer(
      0.1,
      onTick: _createRandomExplosion,
      repeat: true,
      autoStart: false,
    );

    _laserPowerupTimer = Timer(
      10.0,
      autoStart: false,
    );
  }


  @override
  FutureOr<void> onLoad() async {
    animation = await _loadAnimation();
    size = Vector2(100, 150);

    add(RectangleHitbox.relative(Vector2(0.6, 0.9),
      parentSize: size,
      anchor: Anchor.center,
    ));

    return super.onLoad();
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_isDestroyed){
      _explosionTimer.update(dt);
      return;
    }

    if (_laserPowerupTimer.isRunning()) {
      _laserPowerupTimer.update(dt);
    }

    final Vector2 movement = game.joystick.relativeDelta + _keyboardMovement;

    position += movement.normalized() * 260 * dt;

    _handleScreenBounds();

    _elapsedFireTime += dt;

    if (_isShooting && _elapsedFireTime >= _fireCooldown) {
      _fireLaser();
      _elapsedFireTime = 0.0;
    }
  }

  Future<SpriteAnimation> _loadAnimation() async {
    return SpriteAnimation.spriteList(
      [
        await game.loadSprite('genlayer_shooter.png'),
        //await game.loadSprite('player_${_color}_on1.png'),
      ],
      stepTime: 0.1,
      loop: true,
    );
  }

  void _handleScreenBounds() {
    final double screenwidth = game.size.x;
    final double screenHeight = game.size.y;

    position.y = clampDouble(position.y, size.y / 2, screenHeight - size.y / 2);
    if (position.x < 0) {
      position.x = screenwidth;
    } else if (position.x > screenwidth) {
      position.x = 0;
    }
  }

  void startShooting() {
    _isShooting = true;
  }

  void stopShooting() {
    _isShooting = false;
  }

  void _fireLaser() {
    game.add(
      Laser(position: position.clone() + Vector2(0, -size.y / 2)),
    );

    if (_laserPowerupTimer.isRunning()) {
      game.add(
        Laser(
          position: position.clone() + Vector2(0, -size.y / 2),
          angle: 15 * degrees2Radians,
        ),
      );
      game.add(
        Laser(
          position: position.clone() + Vector2(0, -size.y / 2),
          angle: -15 * degrees2Radians,
        ),
      );
    }
  }

  void _handleDestruction() async {
    animation = SpriteAnimation.spriteList([
      await game.loadSprite('genlayer_shooter.png'),
    ], stepTime: double.infinity);

    add(
      ColorEffect(
        const Color.fromRGBO(255, 255, 255, 1.0),
        EffectController(duration: 0.0),
      ),
    );

    add(
      OpacityEffect.fadeOut(
        EffectController(duration: 3.0),
        onComplete: () => _explosionTimer.stop(),
      ),
    );

    add(MoveEffect.by(Vector2(0, 200), EffectController(duration: 3.0)));

    add(RemoveEffect(delay: 4.0,
        onComplete: game.playerDied
    ));

    _isDestroyed = true;

    _explosionTimer.start();
  }

  void _createRandomExplosion() {
    final Vector2 explosionPosition = Vector2(
      position.x - size.x / 2 + _random.nextDouble() * size.x,
      position.y - size.y / 2 + _random.nextDouble() * size.y,
    );

    final ExplosionType explosionType =
    _random.nextBool() ? ExplosionType.smoke : ExplosionType.fire;

    final Explosion explosion = Explosion(
      position: explosionPosition,
      explosionSize: size.x * 0.7,
      explosionType: explosionType,
    );

    game.add(explosion);
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);

    if (_isDestroyed) return;

    if (other is Asteroid) {
      if (activeShield == null) {
        _handleDestruction();
      }
    }
    else if (other is Pickup) {
      other.removeFromParent();

      switch(other.pickupType){
        case PickupType.laser:
          _laserPowerupTimer.start();
          break;
        case PickupType.shield:
          if (activeShield != null) {
            remove(activeShield!);
          }
          activeShield = Shield();
          add(activeShield!);
          break;
        case PickupType.bomb:
          game.add(Bomb(position: position.clone()));
          break;
      }
    }
  }

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    _keyboardMovement.x = 0;
    _keyboardMovement.x += keysPressed.contains(LogicalKeyboardKey.arrowLeft)
        ? -1
        : 0;
    _keyboardMovement.x += keysPressed.contains(LogicalKeyboardKey.arrowRight)
        ? 1
        : 0;

    _keyboardMovement.y = 0;
    _keyboardMovement.y += keysPressed.contains(LogicalKeyboardKey.arrowUp)
        ? -1
        : 0;

    _keyboardMovement.y += keysPressed.contains(LogicalKeyboardKey.arrowDown)
        ? 1
        : 0;
    return true;
  }
}