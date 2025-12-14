import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/animation.dart';
import 'package:genlayer_shooter/components/explosion.dart';
import 'package:genlayer_shooter/my_game.dart';

class Asteroid extends SpriteComponent with HasGameReference<MyGame> {
  final Random _random = Random();
  static const double _maxSize = 90;
  final Vector2 _originalVelocity = Vector2.zero();
  late Vector2 _velocity;
  late double _spinSpeed;
  final double _maxHealth = 3;
  late double _health;
  bool _isknockedback = false ;

  Asteroid({required super.position, double size = _maxSize})
    : super(size: Vector2.all(size), anchor: Anchor.center, priority: -1) {
    _velocity = _generateVelocity();
    _originalVelocity.setFrom(_velocity);
    _spinSpeed = _random.nextDouble() * 1.5 - 0.75;
    _health = size / _maxSize * _maxHealth ;

    add(CircleHitbox());
  }

  @override
  Future<void> onLoad() async {
    final int imageNum = _random.nextInt(3) + 1;
    sprite = await game.loadSprite("obstacle$imageNum.png");

    return super.onLoad();
  }

  @override
  void update(double dt) {
    position += _velocity * dt;
    _handleScreenBounds();

    angle += _spinSpeed * dt;

    super.update(dt);
  }

  Vector2 _generateVelocity() {
    final double forceFactor = _maxSize / size.x;
    return Vector2(
          _random.nextDouble() * 120 - 60,
          100 + _random.nextDouble() * 50,
        ) *
        forceFactor;
  }

  void _handleScreenBounds() {
    if (position.y > game.size.y + size.y / 2) {
      removeFromParent();
    }
    final double screenwidth = game.size.x;
    if (position.y < -size.x / 2) {
      position.x = screenwidth + size.x / 2;
    } else if (position.x > screenwidth + size.x / 2) {
      position.x = -size.x / 2;
    }
  }

  void takeDamage(){
    _health--;

    if (_health <=0 ){
      game.incrementScore(2);
      removeFromParent();
      _createExplosion();
      _splitAsteroid();
    }
    else{
      game.incrementScore(1);
      _flashwhite();
      _applyknockback();
    }
  }

  void _flashwhite(){
    final ColorEffect flashEffect = ColorEffect(
       const Color.fromRGBO(255, 255, 255, 1.0) ,
        EffectController(
          duration: 0.1,
          alternate: true,
          curve: Curves.easeInOut
        )
    );
    add (flashEffect);
  }

  void _applyknockback(){
    if (_isknockedback) return;

    _isknockedback = true;

    _velocity.setZero();
    final MoveByEffect knockbackEffect = MoveByEffect(
      Vector2(0, -20),
      EffectController(
        duration: 0.1,
      ),
      onComplete:  _restoreVelocity,
        );
    add (knockbackEffect);
  }

  void _restoreVelocity(){
    _velocity.setFrom(_originalVelocity);

    _isknockedback= false;
  }

  void _createExplosion(){
    final Explosion explosion = Explosion(
        position: position.clone(),
        explosionSize: size.x,
        explosionType: ExplosionType.dust);
    game.add(explosion);
  }



  void _splitAsteroid() {
    if (size.x <= _maxSize / 3) return;

    for (int i = 0; i < 3; i++) {
      final Asteroid fragment = Asteroid(
        position: position.clone(),
        size: size.x - _maxSize / 3,
      );
      game.add(fragment);
    }
  }


}
