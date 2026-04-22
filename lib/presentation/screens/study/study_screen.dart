import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/app_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/tts_service.dart';
import '../../../data/models/models.dart';
import '../../widgets/card_face_widget.dart';
import '../add_card/add_card_screen.dart';

class StudyScreen extends StatefulWidget {
  final Deck deck;
  final bool studyAll;
  const StudyScreen({super.key, required this.deck, this.studyAll = false});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen>
    with TickerProviderStateMixin {
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  List<FlashCard> _cards = [];
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isLoading = true;
  bool _sessionComplete = false;
  bool _isDeckEmpty = false;
  bool _isShuffled = false;
  int _studiedCount = 0;
  int _favoriteCount = 0;

  final Set<int> _sessionFavorites = {};

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutCubic),
    );
    _loadCards();
  }

  @override
  void dispose() {
    _flipController.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _loadCards() async {
    setState(() => _isLoading = true);
    final provider = context.read<AppProvider>();
    final allCards = await provider.cardRepo.getCardsByDeck(widget.deck.id!);
    final deckEmpty = allCards.isEmpty;
    final cards = widget.studyAll
        ? allCards
        : await provider.cardRepo.getDueCardsByDeck(widget.deck.id!);
    if (mounted) {
      setState(() {
        _cards = cards;
        _isDeckEmpty = deckEmpty;
        _isLoading = false;
      });
    }
  }

  void _flipCard() {
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() => _isFlipped = !_isFlipped);
  }

  Future<void> _toggleFavorite() async {
    if (_cards.isEmpty) return;
    final card = _cards[_currentIndex];
    final cardId = card.id!;

    await context.read<AppProvider>().cardRepo.toggleFavorite(cardId);

    final nowFav = !card.isFavorite;
    setState(() {
      _cards[_currentIndex] = card.copyWith(isFavorite: nowFav);
      if (nowFav) {
        _sessionFavorites.add(cardId);
      } else {
        _sessionFavorites.remove(cardId);
      }
    });
  }

  Future<void> _previous() async {
    if (_currentIndex <= 0) return;
    if (_isFlipped) await _flipController.reverse();
    if (mounted) setState(() { _currentIndex--; _isFlipped = false; });
  }

  Future<void> _next() async {
    final card = _cards[_currentIndex];
    final provider = context.read<AppProvider>();

    final rating = card.isFavorite ? SrsRating.hard : SrsRating.easy;
    await provider.srsRepo.applyRating(card.id!, widget.deck.id!, rating);

    _studiedCount++;
    if (card.isFavorite) _favoriteCount++;

    if (_isFlipped) {
      await _flipController.reverse();
    }

    if (_currentIndex >= _cards.length - 1) {
      if (mounted) setState(() => _sessionComplete = true);
    } else {
      if (mounted) {
        setState(() {
          _currentIndex++;
          _isFlipped = false;
        });
      }
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Leave Study?'),
        content: Text('You have studied $_studiedCount card${_studiedCount > 1 ? 's' : ''}. Progress will be saved, but your session position will reset.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave')),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  void _toggleShuffle() {
    setState(() {
      _isShuffled = !_isShuffled;
      if (_isShuffled) {
        _cards.shuffle();
      } else {
        _cards.sort((a, b) => a.id!.compareTo(b.id!));
      }
      _currentIndex = 0;
      _isFlipped = false;
    });
    _flipController.reset();
  }

  Future<void> _studyAgain() async {
    _flipController.reset();
    setState(() {
      _currentIndex = 0;
      _sessionComplete = false;
      _isFlipped = false;
      _studiedCount = 0;
      _favoriteCount = 0;
      _sessionFavorites.clear();
    });
    await _loadCards();
  }

  Future<void> _studyAll() async {
    _flipController.reset();
    setState(() {
      _currentIndex = 0;
      _sessionComplete = false;
      _isFlipped = false;
      _studiedCount = 0;
      _favoriteCount = 0;
      _sessionFavorites.clear();
    });
    final provider = context.read<AppProvider>();
    final cards = await provider.cardRepo.getCardsByDeck(widget.deck.id!);
    if (mounted) {
      setState(() {
        _cards = cards;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppProvider>().isDarkTheme;
    final bg = isDark ? AppTheme.darkBg : AppTheme.lightBg;

    return PopScope(
      canPop: _studiedCount == 0 || _sessionComplete,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          title: Text(widget.deck.name),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () {
              if (_studiedCount > 0 && !_sessionComplete) {
                _confirmLeave();
              } else {
                Navigator.pop(context);
              }
            },
          ),
          actions: [
            if (_cards.isNotEmpty && !_sessionComplete)
              IconButton(
                icon: Icon(
                  Icons.shuffle_rounded,
                  color: _isShuffled ? AppTheme.primary : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                ),
                onPressed: _toggleShuffle,
                tooltip: _isShuffled ? 'Unshuffle' : 'Shuffle',
              ),
          ],
        ),
        body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : _sessionComplete
              ? _buildSessionComplete(isDark)
              : _buildStudyView(isDark),
      ),
    );
  }

  Widget _buildStudyView(bool isDark) {
    if (_cards.isEmpty && _isDeckEmpty) {
      return _EmptyDeckView(
        isDark: isDark,
        onAddCard: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => AddCardScreen(deck: widget.deck)),
          );
        },
        onImport: () {
          Navigator.pop(context, 'import');
        },
        onBack: () => Navigator.pop(context),
      );
    }

    if (_cards.isEmpty) {
      return _EmptyStudyView(
        isDark: isDark,
        onBack: () => Navigator.pop(context),
        onStudyAll: _studyAll,
      );
    }

    final total = _cards.length;
    final current = _currentIndex + 1;
    final progress = current / total;
    final card = _cards[_currentIndex];

    return Column(
      children: [
        _ProgressHeader(current: current, total: total, studied: _studiedCount, progress: progress, isDark: isDark),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: GestureDetector(
              onTap: _flipCard,
              onHorizontalDragEnd: (details) {
                if (details.primaryVelocity == null) return;
                if (details.primaryVelocity! < -200) {
                  _next();
                } else if (details.primaryVelocity! > 200) {
                  _previous();
                }
              },
              child: AnimatedBuilder(
                animation: _flipAnimation,
                builder: (_, __) {
                  final angle = _flipAnimation.value * pi;
                  final isFrontVisible = angle < pi / 2;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle),
                    child: isFrontVisible
                        ? CardFaceWidget(isDark: isDark, isFront: true, text: card.frontText)
                        : Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()..rotateY(pi),
                            child: CardFaceWidget(isDark: isDark, isFront: false, text: card.backText),
                          ),
                  );
                },
              ),
            ),
          ),
        ),
        _ActionBar(
          isFavorite: card.isFavorite,
          isDark: isDark,
          canGoBack: _currentIndex > 0,
          onPrevious: _previous,
          onFavorite: _toggleFavorite,
          onNext: _next,
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSessionComplete(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppTheme.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded,
                  color: AppTheme.success, size: 64),
            ),
            const SizedBox(height: 28),
            Text(
              'Session Complete!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.darkText : AppTheme.lightText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$_studiedCount cards studied',
              style: TextStyle(
                fontSize: 16,
                color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 24),
            if (_favoriteCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.favorite_rounded, color: AppTheme.danger, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '$_favoriteCount saved to favorites',
                      style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _studyAgain,
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Study Due Cards'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _studyAll,
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text('Study All Cards'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: AppTheme.primary),
                foregroundColor: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.home_rounded),
              label: const Text('Back to Home'),
              style: TextButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ──

class _ProgressHeader extends StatelessWidget {
  final int current;
  final int total;
  final int studied;
  final double progress;
  final bool isDark;

  const _ProgressHeader({
    required this.current,
    required this.total,
    required this.studied,
    required this.progress,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final remaining = total - current;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$studied studied · $remaining remaining',
                style: TextStyle(
                  color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
              color: AppTheme.primary,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  final bool isFavorite;
  final bool isDark;
  final bool canGoBack;
  final VoidCallback onPrevious;
  final VoidCallback onFavorite;
  final VoidCallback onNext;

  const _ActionBar({
    required this.isFavorite,
    required this.isDark,
    required this.canGoBack,
    required this.onPrevious,
    required this.onFavorite,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          GestureDetector(
            onTap: canGoBack ? onPrevious : null,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: canGoBack
                      ? (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary).withValues(alpha: 0.3)
                      : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                ),
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                color: canGoBack
                    ? (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)
                    : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ActionButton(
              icon: isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              label: isFavorite ? 'Saved' : 'Save',
              color: isFavorite ? AppTheme.danger : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
              filled: isFavorite,
              onTap: onFavorite,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: onNext,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: filled ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _EmptyDeckView extends StatelessWidget {
  final bool isDark;
  final VoidCallback onAddCard;
  final VoidCallback onImport;
  final VoidCallback onBack;

  const _EmptyDeckView({required this.isDark, required this.onAddCard, required this.onImport, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.layers_outlined, color: AppTheme.primary.withValues(alpha: 0.4), size: 56),
            ),
            const SizedBox(height: 24),
            Text(
              'No cards yet',
              style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.darkText : AppTheme.lightText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add cards manually or import from a file',
              style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: onAddCard,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Card'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onImport,
              icon: const Icon(Icons.download_rounded),
              label: const Text('Import'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: AppTheme.primary),
                foregroundColor: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.home_rounded),
              label: const Text('Back to Home'),
              style: TextButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyStudyView extends StatelessWidget {
  final bool isDark;
  final VoidCallback onBack;
  final VoidCallback onStudyAll;

  const _EmptyStudyView({required this.isDark, required this.onBack, required this.onStudyAll});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppTheme.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.emoji_events_rounded, color: AppTheme.success, size: 56),
            ),
            const SizedBox(height: 24),
            Text(
              'All caught up!',
              style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.darkText : AppTheme.lightText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You\'ve reviewed all due cards for today.\nCome back tomorrow for more!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: onStudyAll,
              icon: const Icon(Icons.menu_book_rounded),
              label: const Text('Practice All Cards'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.home_rounded),
              label: const Text('Back to Home'),
              style: TextButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
            ),
          ],
        ),
      ),
    );
  }
}
