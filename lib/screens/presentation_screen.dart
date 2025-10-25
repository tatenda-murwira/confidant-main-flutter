import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../features/speech/speech_bloc.dart';
import '../widgets/animated_microphone.dart';
import '../widgets/animated_progress.dart';

class PresentationScreen extends StatefulWidget {
  final String title;
  final List<String> outlinePoints;
  final String? fullScript;

  const PresentationScreen({
    super.key,
    required this.title,
    required this.outlinePoints,
    this.fullScript,
  });

  @override
  State<PresentationScreen> createState() => _PresentationScreenState();
}

class _PresentationScreenState extends State<PresentationScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFC),
      appBar: AppBar(
        title: Text(
          widget.title,
          style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 18),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: BlocListener<SpeechBloc, SpeechState>(
          listener: (context, state) {
            if (state is SpeechError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.white),
                      const SizedBox(width: 8),
                      Expanded(child: Text(state.message)),
                    ],
                  ),
                  backgroundColor: Colors.red.shade600,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            }
          },
          child: Column(
            children: [
              BlocBuilder<SpeechBloc, SpeechState>(
                buildWhen: (previous, current) {
                  if (previous.runtimeType != current.runtimeType) {
                    return true;
                  }
                  if (previous is SpeechListening && current is SpeechListening) {
                    return previous.currentSimilarity != current.currentSimilarity ||
                        previous.currentPointIndex != current.currentPointIndex ||
                        previous.talkingPointCue != current.talkingPointCue;
                  }
                  return false;
                },
                builder: (context, state) => _buildStatusPanel(state),
              ),
              Expanded(
                child: BlocBuilder<SpeechBloc, SpeechState>(
                  buildWhen: (previous, current) {
                    final previousIndex =
                        previous is SpeechListening
                            ? previous.currentPointIndex
                            : -1;
                    final currentIndex =
                        current is SpeechListening
                            ? current.currentPointIndex
                            : -1;
                    if (previous.runtimeType != current.runtimeType) {
                      return true;
                    }
                    return previousIndex != currentIndex;
                  },
                  builder: (context, state) {
                    final isListening = state is SpeechListening;
                    final activeIndex =
                        isListening ? state.currentPointIndex : -1;
                    return _buildOutlineSection(
                      activeIndex: activeIndex,
                      isListening: isListening,
                    );
                  },
                ),
              ),
              BlocBuilder<SpeechBloc, SpeechState>(
                buildWhen:
                    (previous, current) =>
                        previous.runtimeType != current.runtimeType,
                builder:
                    (context, state) => _buildControlButtons(state, context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPanel(SpeechState state) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _getStatusGradient(state),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _getStatusColor(state).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: AnimatedMicrophone(
                  isListening: state is SpeechListening,
                  similarity:
                      state is SpeechListening ? state.currentSimilarity : 0.0,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getStatusText(state),
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getStatusSubtext(state),
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (state is SpeechListening) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Similarity Score',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      Text(
                        '${(state.currentSimilarity * 100).toStringAsFixed(1)}%',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedProgress(
                    progress: state.currentSimilarity,
                    color: Colors.white,
                    label: '',
                  ),
                ],
              ),
            ),
            if (state.talkingPointCue != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: Colors.amber.shade200,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.talkingPointCue!,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildOutlineSection({
    required int activeIndex,
    required bool isListening,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Presentation Outline',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              itemCount: widget.outlinePoints.length,
              itemBuilder: (context, index) {
                final isActive = isListening && activeIndex == index;
                final isCompleted = isListening && index < activeIndex;
                return _OutlinePointCard(
                  key: ValueKey('outline-$index-${widget.outlinePoints[index]}'),
                  index: index,
                  text: widget.outlinePoints[index],
                  isActive: isActive,
                  isCompleted: isCompleted,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButtons(SpeechState state, BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _AnimatedButton(
              onPressed: state is SpeechInitial || state is SpeechError
                  ? () => context.read<SpeechBloc>().add(
                        StartListening(
                          widget.outlinePoints,
                          widget.fullScript,
                        ),
                      )
                  : null,
              icon: Icons.play_arrow_rounded,
              label: 'Start Coaching',
              gradient: const LinearGradient(
                colors: [Color(0xFF10B981), Color(0xFF059669)],
              ),
              isEnabled: state is SpeechInitial || state is SpeechError,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _AnimatedButton(
              onPressed:
                  state is SpeechListening
                      ? () => _handleStopCoaching(context)
                      : null,
              icon: Icons.stop_rounded,
              label: 'Stop Coaching',
              gradient: const LinearGradient(
                colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
              ),
              isEnabled: state is SpeechListening,
            ),
          ),
        ],
      ),
    );
  }

  void _handleStopCoaching(BuildContext context) {
    context.read<SpeechBloc>().add(StopListening());
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(_buildStopSnackBar());
  }

  SnackBar _buildStopSnackBar() {
    return SnackBar(
      content: Row(
        children: const [
          Icon(
            Icons.stop_circle_outlined,
            color: Colors.white,
          ),
          SizedBox(width: 8),
          const Expanded(
            child: const Text(
              'Coaching stopped',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      backgroundColor: Colors.red.shade600,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Color _getStatusColor(SpeechState state) {
    return switch (state) {
      SpeechInitial() => const Color(0xFF64748B),
      SpeechLoading() => const Color(0xFFF59E0B),
      SpeechListening() => const Color(0xFF3B82F6),
      SpeechError() => const Color(0xFFEF4444),
      _ => const Color(0xFF64748B),
    };
  }

  List<Color> _getStatusGradient(SpeechState state) {
    return switch (state) {
      SpeechInitial() => [const Color(0xFF64748B), const Color(0xFF475569)],
      SpeechLoading() => [const Color(0xFFF59E0B), const Color(0xFFD97706)],
      SpeechListening() => [const Color(0xFF3B82F6), const Color(0xFF1D4ED8)],
      SpeechError() => [const Color(0xFFEF4444), const Color(0xFFDC2626)],
      _ => [const Color(0xFF64748B), const Color(0xFF475569)],
    };
  }

  String _getStatusSubtext(SpeechState state) {
    return switch (state) {
      SpeechInitial() => 'Tap "Start Coaching" to begin',
      SpeechLoading() => 'Loading AI models...',
      SpeechListening() => 'Real-time AI analysis active',
      SpeechError() => 'Please check permissions',
      _ => 'Unknown state',
    };
  }

  String _getStatusText(SpeechState state) {
    return switch (state) {
      SpeechInitial() => 'Ready to Start Coaching',
      SpeechLoading() => 'Initializing AI Coach...',
      SpeechListening() => 'AI Coach Active - Listening',
      SpeechError() => 'Error: ${state.message}',
      _ => 'Unknown State',
    };
  }
}

class _OutlinePointCard extends StatelessWidget {
  final int index;
  final String text;
  final bool isActive;
  final bool isCompleted;

  const _OutlinePointCard({
    super.key,
    required this.index,
    required this.text,
    required this.isActive,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
        isActive
            ? const Color(0xFF3B82F6)
            : isCompleted
            ? const Color(0xFF10B981)
            : const Color(0xFFE2E8F0);

    final shadowColor =
        isActive
            ? const Color(0xFF3B82F6)
            : isCompleted
            ? const Color(0xFF10B981)
            : Colors.grey;

    final gradientColors =
        isActive
            ? const [Color(0xFF3B82F6), Color(0xFF1D4ED8)]
            : isCompleted
            ? const [Color(0xFF10B981), Color(0xFF059669)]
            : const [Color(0xFFF1F5F9), Color(0xFFE2E8F0)];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: isActive ? 2 : 1),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(
              alpha: isActive || isCompleted ? 0.18 : 0.08,
            ),
            blurRadius: isActive ? 12 : 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: gradientColors),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder:
                      (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                  child: _buildLeadingContent(),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  color:
                      isActive
                          ? const Color(0xFF1E40AF)
                          : isCompleted
                          ? const Color(0xFF047857)
                          : const Color(0xFF334155),
                  height: 1.4,
                ),
              ),
            ),
            if (isActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Active',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF3B82F6),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeadingContent() {
    if (isCompleted) {
      return const Icon(
        Icons.check_rounded,
        color: Colors.white,
        size: 20,
        key: ValueKey('completed'),
      );
    }
    if (isActive) {
      return const Icon(
        Icons.mic,
        color: Colors.white,
        size: 20,
        key: ValueKey('active'),
      );
    }
    return Text(
      '${index + 1}',
      key: ValueKey('index-$index'),
      style: GoogleFonts.inter(
        color: const Color(0xFF64748B),
        fontWeight: FontWeight.w600,
        fontSize: 16,
      ),
    );
  }
}

class _AnimatedButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final LinearGradient gradient;
  final bool isEnabled;

  const _AnimatedButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    required this.gradient,
    required this.isEnabled,
  });

  @override
  State<_AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<_AnimatedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(covariant _AnimatedButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isEnabled) {
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            decoration: BoxDecoration(
              gradient: widget.isEnabled ? widget.gradient : null,
              color: widget.isEnabled ? null : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(16),
              boxShadow: widget.isEnabled
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onPressed,
                onTapDown: widget.isEnabled ? (_) => _controller.forward() : null,
                onTapUp: widget.isEnabled ? (_) => _controller.reverse() : null,
                onTapCancel: widget.isEnabled ? () => _controller.reverse() : null,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        widget.icon,
                        color:
                            widget.isEnabled
                                ? Colors.white
                                : const Color(0xFF94A3B8),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.label,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color:
                                widget.isEnabled
                                    ? Colors.white
                                    : const Color(0xFF94A3B8),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
