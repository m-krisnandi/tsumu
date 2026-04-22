import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/app_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';

class AddCardScreen extends StatefulWidget {
  final Deck deck;
  final FlashCard? existingCard;

  const AddCardScreen({super.key, required this.deck, this.existingCard});

  @override
  State<AddCardScreen> createState() => _AddCardScreenState();
}

class _AddCardScreenState extends State<AddCardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  final _frontCtrl = TextEditingController();
  final _backCtrl = TextEditingController();
  final _bulkCtrl = TextEditingController();
  String _delimiter = '|';
  bool _autoReverse = false;
  List<FlashCard> _deckCards = [];
  bool _isLoading = false;

  bool get isEditing => widget.existingCard != null;

  bool get _hasUnsavedInput {
    if (isEditing) {
      return _frontCtrl.text.trim() != widget.existingCard!.frontText ||
          _backCtrl.text.trim() != widget.existingCard!.backText;
    }
    return _frontCtrl.text.trim().isNotEmpty || _backCtrl.text.trim().isNotEmpty;
  }

  Future<void> _confirmLeave() async {
    if (!_hasUnsavedInput) {
      Navigator.pop(context);
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Discard Changes?'),
        content: const Text('You have unsaved changes. Are you sure you want to leave?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Discard', style: TextStyle(color: AppTheme.danger))),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: isEditing ? 1 : 3, vsync: this);
    if (isEditing) {
      _frontCtrl.text = widget.existingCard!.frontText;
      _backCtrl.text = widget.existingCard!.backText;
    }
    _loadDeckCards();
    _loadDelimiterPref();
  }

  Future<void> _loadDelimiterPref() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('bulkDelimiter');
    if (saved != null && mounted) setState(() => _delimiter = saved);
  }

  Future<void> _setDelimiter(String d) async {
    setState(() => _delimiter = d);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('bulkDelimiter', d);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _frontCtrl.dispose();
    _backCtrl.dispose();
    _bulkCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDeckCards() async {
    final cards =
        await context.read<AppProvider>().cardRepo.getCardsByDeck(widget.deck.id!);
    if (mounted) setState(() => _deckCards = cards);
  }

  Future<void> _saveCard() async {
    if (!_formKey.currentState!.validate()) return;
    final front = _frontCtrl.text.trim();
    final back = _backCtrl.text.trim();

    setState(() => _isLoading = true);
    try {
      final provider = context.read<AppProvider>();
      if (isEditing) {
        final updated = widget.existingCard!.copyWith(
          frontText: front,
          backText: back,
        );
        await provider.cardRepo.updateCard(updated);
        _showSnack('Card updated successfully!');
      } else {
        await provider.cardRepo.insertCard(
          FlashCard(deckId: widget.deck.id!, frontText: front, backText: back),
        );
        if (_autoReverse) {
          await provider.cardRepo.insertCard(
            FlashCard(
                deckId: widget.deck.id!, frontText: back, backText: front),
          );
        }
        _frontCtrl.clear();
        _backCtrl.clear();
        _showSnack(_autoReverse
            ? '2 cards saved (+ reverse)!'
            : 'Card saved successfully!');
      }
      await _loadDeckCards();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _importBulk() async {
    final text = _bulkCtrl.text.trim();
    if (text.isEmpty) {
      _showSnack('Enter text to import!');
      return;
    }

    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    final cards = <FlashCard>[];

    for (final line in lines) {
      final parts = line.split(_delimiter);
      if (parts.length >= 2) {
        final front = parts[0].trim();
        final back = parts.sublist(1).join(_delimiter).trim();
        cards.add(FlashCard(
          deckId: widget.deck.id!,
          frontText: front,
          backText: back,
        ));
        if (_autoReverse) {
          cards.add(FlashCard(
            deckId: widget.deck.id!,
            frontText: back,
            backText: front,
          ));
        }
      }
    }

    if (cards.isEmpty) {
      _showSnack('No cards to import. Check the format!');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await context.read<AppProvider>().cardRepo.insertCards(cards);
      _bulkCtrl.clear();
      await _loadDeckCards();
      _showSnack('${cards.length} cards imported!');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: AppTheme.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppProvider>().isDarkTheme;
    final bg = isDark ? AppTheme.darkBg : AppTheme.lightBg;

    return PopScope(
      canPop: !_hasUnsavedInput,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          title: Text(isEditing
              ? 'Edit Card'
              : 'Add Card — ${widget.deck.name}'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: _confirmLeave,
          ),
        bottom: isEditing
            ? null
            : TabBar(
                controller: _tabController,
                indicatorColor: AppTheme.primary,
                labelColor: AppTheme.primary,
                unselectedLabelColor: isDark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
                tabs: const [
                  Tab(text: 'Single Card'),
                  Tab(text: 'Bulk Import'),
                  Tab(text: 'Card List'),
                ],
              ),
      ),
      body: isEditing
          ? _buildSingleCardForm(isDark)
          : TabBarView(
              controller: _tabController,
              children: [
                _buildSingleCardForm(isDark),
                _buildBulkImport(isDark),
                _CardListTab(
                  deckCards: _deckCards,
                  deck: widget.deck,
                  isDark: isDark,
                  onReload: _loadDeckCards,
                  onShowSnack: _showSnack,
                ),
              ],
            ),
      ),
    );
  }

  Widget _buildSingleCardForm(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionLabel('Question (Front)', isDark: isDark),
          const SizedBox(height: 8),
          TextFormField(
            controller: _frontCtrl,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Enter a question or term...',
            ),
            style:
                TextStyle(color: isDark ? AppTheme.darkText : AppTheme.lightText),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Question is required' : null,
          ),
          const SizedBox(height: 20),
          _SectionLabel('Answer (Back)', isDark: isDark),
          const SizedBox(height: 8),
          TextFormField(
            controller: _backCtrl,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Enter an answer or definition...',
            ),
            style:
                TextStyle(color: isDark ? AppTheme.darkText : AppTheme.lightText),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Answer is required' : null,
          ),
          if (!isEditing) ...[
            const SizedBox(height: 16),
            _AutoReverseToggle(
              value: _autoReverse,
              isDark: isDark,
              onChanged: (v) => setState(() => _autoReverse = v),
            ),
          ],
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _saveCard,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Icon(isEditing ? Icons.save_rounded : Icons.add_rounded),
              label: Text(isEditing ? 'Save Changes' : 'Save Card'),
              style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52)),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildBulkImport(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppTheme.primary, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Format: Question${_delimiter}Answer, one line per card.\n'
                    'Example: Capital of France${_delimiter}Paris',
                    style: const TextStyle(
                        color: AppTheme.primary, fontSize: 13, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionLabel('Delimiter', isDark: isDark),
          const SizedBox(height: 8),
          Row(
            children: ['|', ';', ',', '\t'].map((d) {
              final label = d == '\t' ? 'Tab' : d;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _delimiter == d,
                  onSelected: (_) => _setDelimiter(d),
                  selectedColor: AppTheme.primary,
                  labelStyle: TextStyle(
                    color: _delimiter == d
                        ? Colors.white
                        : (isDark
                            ? AppTheme.darkText
                            : AppTheme.lightText),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          _SectionLabel('Card Text', isDark: isDark),
          const SizedBox(height: 8),
          TextField(
            controller: _bulkCtrl,
            maxLines: 10,
            decoration: const InputDecoration(
              hintText: 'Paste cards here...\nOne line = one card',
            ),
            style: TextStyle(
              color: isDark ? AppTheme.darkText : AppTheme.lightText,
              fontFamily: 'monospace',
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          _AutoReverseToggle(
            value: _autoReverse,
            isDark: isDark,
            onChanged: (v) => setState(() => _autoReverse = v),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _importBulk,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_rounded),
              label: const Text('Import Cards'),
              style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Extracted sub-widgets ──

class _AutoReverseToggle extends StatelessWidget {
  final bool value;
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const _AutoReverseToggle({
    required this.value,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
      ),
      child: Row(
        children: [
          Icon(Icons.swap_horiz_rounded,
              color: value ? AppTheme.primary : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
              size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Auto-Reverse',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: isDark ? AppTheme.darkText : AppTheme.lightText,
                  ),
                ),
                Text(
                  'Also create Answer → Question card',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppTheme.darkTextSecondary
                        : AppTheme.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppTheme.primary,
          ),
        ],
      ),
    );
  }
}

class _CardListTab extends StatelessWidget {
  final List<FlashCard> deckCards;
  final Deck deck;
  final bool isDark;
  final VoidCallback onReload;
  final void Function(String) onShowSnack;

  const _CardListTab({
    required this.deckCards,
    required this.deck,
    required this.isDark,
    required this.onReload,
    required this.onShowSnack,
  });

  @override
  Widget build(BuildContext context) {
    if (deckCards.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.style_outlined,
                size: 48,
                color: isDark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary),
            const SizedBox(height: 12),
            Text(
              'No cards yet',
              style: TextStyle(
                color: isDark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: deckCards.length,
      itemBuilder: (_, i) => _CardListItem(
        card: deckCards[i],
        deck: deck,
        isDark: isDark,
        onReload: onReload,
        onShowSnack: onShowSnack,
      ),
    );
  }
}

class _CardListItem extends StatelessWidget {
  final FlashCard card;
  final Deck deck;
  final bool isDark;
  final VoidCallback onReload;
  final void Function(String) onShowSnack;

  const _CardListItem({
    required this.card,
    required this.deck,
    required this.isDark,
    required this.onReload,
    required this.onShowSnack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    card.frontText,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppTheme.darkText : AppTheme.lightText,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    card.backText,
                    style: TextStyle(
                      color: isDark
                          ? AppTheme.darkTextSecondary
                          : AppTheme.lightTextSecondary,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  color: AppTheme.primary,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          AddCardScreen(deck: deck, existingCard: card),
                    ),
                  ).then((_) => onReload()),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  color: AppTheme.danger,
                  onPressed: () => _confirmDelete(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Card'),
        content: const Text('Delete this card?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Delete', style: TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AppProvider>().cardRepo.deleteCard(card.id!);
      onShowSnack('Card deleted');
      onReload();
    }
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final bool isDark;
  const _SectionLabel(this.text, {required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 14,
        color: isDark ? AppTheme.darkText : AppTheme.lightText,
      ),
    );
  }
}
