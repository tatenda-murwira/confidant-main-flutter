import 'package:flutter/material.dart';

class AnimatedMicrophone extends StatefulWidget {
  final bool isListening;
  final double similarity;
  
  const AnimatedMicrophone({
    super.key,
    required this.isListening,
    this.similarity = 0.0,
  });

  @override
  State<AnimatedMicrophone> createState() => _AnimatedMicrophoneState();
}

class _AnimatedMicrophoneState extends State<AnimatedMicrophone>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _waveAnimation;

  @override
  void initState() {
    super.initState();
    
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    
    _waveController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.3,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
    
    _waveAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _waveController,
      curve: Curves.easeOut,
    ));
  }

  @override
  void didUpdateWidget(AnimatedMicrophone oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    if (widget.isListening != oldWidget.isListening) {
      if (widget.isListening) {
        _pulseController.repeat(reverse: true);
        _waveController.repeat();
      } else {
        _pulseController.stop();
        _waveController.stop();
        _pulseController.reset();
        _waveController.reset();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseController, _waveController]),
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            if (widget.isListening) ...[
              _buildWaveRing(120, 0.1, Colors.blue.withOpacity(0.1)),
              _buildWaveRing(100, 0.3, Colors.blue.withOpacity(0.2)),
              _buildWaveRing(80, 0.6, Colors.blue.withOpacity(0.3)),
            ],
            
            Transform.scale(
              scale: widget.isListening ? _pulseAnimation.value : 1.0,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: _getMicrophoneColors(),
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _getMicrophoneColors().first.withOpacity(0.3),
                      blurRadius: 15,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  widget.isListening ? Icons.mic : Icons.mic_none,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
            
            if (widget.isListening && widget.similarity > 0)
              Positioned(
                bottom: -5,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getSimilarityColor(),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${(widget.similarity * 100).toInt()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildWaveRing(double size, double delay, Color color) {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, child) {
        final animationValue = (_waveAnimation.value + delay) % 1.0;
        return Container(
          width: size * animationValue,
          height: size * animationValue,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: color.withOpacity(1.0 - animationValue),
              width: 2,
            ),
          ),
        );
      },
    );
  }

  List<Color> _getMicrophoneColors() {
    if (!widget.isListening) {
      return [Colors.grey[400]!, Colors.grey[600]!];
    }
    
    if (widget.similarity > 0.7) {
      return [Colors.green[400]!, Colors.green[600]!];
    } else if (widget.similarity > 0.4) {
      return [Colors.orange[400]!, Colors.orange[600]!];
    } else if (widget.similarity > 0) {
      return [Colors.red[400]!, Colors.red[600]!];
    }
    
    return [Colors.blue[400]!, Colors.blue[600]!];
  }

  Color _getSimilarityColor() {
    if (widget.similarity > 0.7) return Colors.green;
    if (widget.similarity > 0.4) return Colors.orange;
    return Colors.red;
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    super.dispose();
  }
}