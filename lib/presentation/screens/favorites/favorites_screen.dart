import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/app_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/tts_service.dart';
import '../../../data/models/models.dart';
import '../../widgets/card_face_widget.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => FavoritesScreenState();
}

class FavoritesScreenState extends State<FavoritesScreen> {
  List<FlashCard> _favorites = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void refresh() => _load();

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final cards = await context.read<AppProvider>().cardRepo.getAllFavorites();
    if (mounted) setState(() { _favorites = cards; _isLoading = false; });
  }

  Future<void> _unfavorite(int cardId) async {
    await context.read<AppProvider>().cardRepo.toggleFavorite(cardId);
    await _load();
  }

  void _openReview({int startIndex = 0}) {
    if (_favorites.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FavReviewScreen(cards: _favorites, startIndex: startIndex),
      ),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppProvider>().isDarkTheme;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      appBar: AppBar(
        backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_rounded, color: AppTheme.danger, size: 20),
            SizedBox(width: 10),
            Text('Favorites'),
          ],
        ),
        actions: [
          if (_favorites.isNotEmpty)
            TextButton.icon(
              onPressed: _openReview,
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: const Text('Review'),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _favorites.isEmpty
              ? _buildEmpty(isDark)
              : _buildList(isDark),
    );
  }

  Widget _buildEmpty(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppTheme.danger.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.favorite_border_rounded, color: AppTheme.danger.withValues(alpha: 0.4), size: 56),
          ),
          const SizedBox(height: 24),
          Text(
            'No favorites yet',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkText : AppTheme.lightText),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the heart while studying to save cards here',
            style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildList(bool isDark) {
    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        itemCount: _favorites.length,
        itemBuilder: (_, i) {
          final card = _favorites[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => _openReview(startIndex: i),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              card.frontText,
                              style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? AppTheme.darkText : AppTheme.lightText),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              card.backText,
                              style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary, fontSize: 13),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.favorite_rounded, color: AppTheme.danger),
                        onPressed: () => _unfavorite(card.id!),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Favorite Review Screen ──

class _FavReviewScreen extends StatefulWidget {
  final List<FlashCard> cards;
  final int startIndex;
  const _FavReviewScreen({required this.cards, this.startIndex = 0});

  @override
  State<_FavReviewScreen> createState() => _FavReviewScreenState();
}

class _FavReviewScreenState extends State<_FavReviewScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;
  late List<FlashCard> _cards;
  late int _index;
  bool _isFlipped = false;

  @override
  void initState() {
    super.initState();
    _cards = List.from(widget.cards);
    _index = widget.startIndex.clamp(0, _cards.length - 1);
    _flipController = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    TtsService.instance.stop();
    super.dispose();
  }

  void _flip() {
    _isFlipped ? _flipController.reverse() : _flipController.forward();
    setState(() => _isFlipped = !_isFlipped);
  }

  Future<void> _toggleFavorite() async {
    final card = _cards[_index];
    await context.read<AppProvider>().cardRepo.toggleFavorite(card.id!);

    setState(() {
      _cards.removeAt(_index);
      if (_cards.isEmpty) {
        Navigator.pop(context);
        return;
      }
      if (_index >= _cards.length) _index = _cards.length - 1;
    });

    if (_isFlipped) {
      _flipController.reset();
      _isFlipped = false;
    }
  }

  Future<void> _previous() async {
    if (_index <= 0) return;
    if (_isFlipped) await _flipController.reverse();
    if (mounted) setState(() { _index--; _isFlipped = false; });
  }

  Future<void> _next() async {
    if (_index >= _cards.length - 1) return;
    if (_isFlipped) await _flipController.reverse();
    if (mounted) setState(() { _index++; _isFlipped = false; });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppProvider>().isDarkTheme;
    final bg = isDark ? AppTheme.darkBg : AppTheme.lightBg;
    if (_cards.isEmpty) return const SizedBox.shrink();
    final card = _cards[_index];

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: Text('Favorites — ${_index + 1}/${_cards.length}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: GestureDetector(
                onTap: _flip,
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
                    final isFront = angle < pi / 2;
                    return Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.001)
                        ..rotateY(angle),
                      child: isFront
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _index > 0 ? _previous : null,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _index > 0
                            ? (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary).withValues(alpha: 0.3)
                            : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                      ),
                    ),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: _index > 0
                          ? (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)
                          : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FavActionButton(
                    icon: Icons.favorite_rounded,
                    label: 'Unsave',
                    color: AppTheme.danger,
                    filled: true,
                    onTap: _toggleFavorite,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: _index < _cards.length - 1 ? _next : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: _index < _cards.length - 1
                            ? AppTheme.primary
                            : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Next',
                            style: TextStyle(
                              color: _index < _cards.length - 1
                                  ? Colors.white
                                  : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: _index < _cards.length - 1
                                ? Colors.white
                                : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FavActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

  const _FavActionButton({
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
