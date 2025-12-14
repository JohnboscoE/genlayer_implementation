import 'package:flutter/material.dart';
import 'package:genlayer_shooter/components/my_profile_link.dart';
import 'package:genlayer_shooter/screens/simple_lobby_screen.dart';
import '../my_game.dart';
import 'dart:math';

class TitleOverlay extends StatefulWidget {
  final MyGame game;

  const TitleOverlay({super.key, required this.game});

  @override
  State<TitleOverlay> createState() => _TitleOverlayState();
}

class _TitleOverlayState extends State<TitleOverlay> {
  double _opacity = 0.0;
  final TextEditingController _roomCodeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 100), () {
      setState(() {
        _opacity = 1.0;
      });
    });
  }

  @override
  void dispose() {
    _roomCodeController.dispose();
    super.dispose();
  }

  void _showRoomCodeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A3A),
        title: const Text(
          'Enter Room Code',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: _roomCodeController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'XXXXXXXX',
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
            filled: true,
            fillColor: Colors.white.withOpacity(0.1),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
          textCapitalization: TextCapitalization.characters,
          maxLength: 8,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final code = _roomCodeController.text.toUpperCase();
              Navigator.pop(context);
              // TODO: Join room with code
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Joining room: $code')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
            ),
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }

  String _generatePlayerId() {
    return 'player_${DateTime.now().millisecondsSinceEpoch}';
  }

  String _generatePlayerName() {
    return 'Player${Random().nextInt(9999)}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      onEnd: () {
        if (_opacity == 0.0) {
          widget.game.overlays.remove('Title');
        }
      },
      opacity: _opacity,
      duration: const Duration(milliseconds: 600),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final screenHeight = constraints.maxHeight;
          final isMobile = screenWidth < 600;
          final isTablet = screenWidth >= 600 && screenWidth < 1100;

          double imageWidth = isMobile
              ? screenWidth * 0.7
              : isTablet
              ? screenWidth * 0.5
              : screenWidth * 0.35;

          double titleFontSize = isMobile ? 16 : isTablet ? 20 : 24;
          double buttonWidth = isMobile ? 160 : 220;

          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF000000), Color(0xFF0A0A2A)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: screenHeight * 0.05),
                    // Game Logo
                    SizedBox(
                      width: imageWidth,
                      child: Image.asset('assets/images/cosmic_havoc.png'),
                    ),

                    const SizedBox(height: 30),

                    // Arrows + Center Title
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () {},
                          child: Transform.flip(
                            flipX: true,
                            child: SizedBox(
                              width: isMobile ? 25 : 35,
                              child: Image.asset('assets/images/arrow_button.png'),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          child: SizedBox(
                            width: isMobile ? 90 : 120,
                            child: Image.asset(
                              'assets/images/genlayer_shooter.png',
                              gaplessPlayback: true,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {},
                          child: SizedBox(
                            width: isMobile ? 25 : 35,
                            child: Image.asset('assets/images/arrow_button.png'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    // Single Player Button
                    GestureDetector(
                      onTap: () {
                        widget.game.audioManager.playMusic();
                        widget.game.startGame();
                        setState(() {
                          _opacity = 0.0;
                        });
                      },
                      child: SizedBox(
                        width: buttonWidth,
                        child: Image.asset('assets/images/start_button.png'),
                      ),
                    ),

                    const SizedBox(height: 15),

                    // Multiplayer Button
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SimpleLobbyScreen(
                              playerId: _generatePlayerId(),
                              playerName: _generatePlayerName(),
                            ),
                          ),
                        );
                      },
                      child: Container(
                        width: buttonWidth,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6B46C1), Color(0xFF9333EA)],
                          ),
                          borderRadius: BorderRadius.circular(50),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF9333EA).withOpacity(0.5),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Text(
                          'MULTIPLAYER',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isMobile ? 18 : 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 1.5,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Join with Code Button
                    GestureDetector(
                      onTap: _showRoomCodeDialog,
                      child: Container(
                        width: buttonWidth,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          border: Border.all(color: Colors.white, width: 2),
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: Text(
                          'JOIN WITH CODE',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isMobile ? 14 : 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 1.2,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Built by text
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 30),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Built By ',
                            style: TextStyle(
                              fontSize: titleFontSize,
                              color: Colors.white,
                              decoration: TextDecoration.none,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          MyProfileLink(),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Sound control icon
                    IconButton(
                      onPressed: () {
                        setState(() {
                          // toggle sound
                        });
                      },
                      icon: Icon(
                        widget.game.audioManager.soundsEnabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        color: widget.game.audioManager.soundsEnabled
                            ? Colors.white
                            : Colors.grey,
                        size: isMobile ? 28 : 34,
                      ),
                    ),

                    SizedBox(height: screenHeight * 0.05),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}