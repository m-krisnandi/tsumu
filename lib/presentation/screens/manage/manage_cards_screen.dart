import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/app_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';
import '../add_card/add_card_screen.dart';

enum _SortOption { newest, oldest, alphabetical, favoritesFirst }

class ManageCardsScreen extends StatefulWidget {
  final Deck deck;
  final VoidCallback? onImportExport;
  const ManageCardsScreen({super.key, required this.deck, this.onImportExport});

  @override
  State<ManageCardsScreen> createState() => _ManageCardsScreenState();
}

class _ManageCardsScreenState extends State<ManageCardsScreen> {
  List<FlashCard> _allCards = [];
  List<FlashCard> _filtered = [];
  final _searchCtrl = TextEditingController();
  bool _isLoading = true;
  _SortOption _sortOption = _SortOption.newest;

  bool _selectMode = false;
  final Set<int> _selected = {};

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_applyFilter);
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final cards = await context.read<AppProvider>().cardRepo.getCardsByDeck(widget.deck.id!);
    if (mounted) {
      setState(() {
        _allCards = cards;
        _applyFilter();
        _isLoading = false;
      });
    }
  }

  void _applyFilter() {
    final query = _searchCtrl.text.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filtered = List.from(_allCards);
      } else {
        _filtered = _allCards.where((c) =>
          c.frontText.toLowerCase().contains(query) ||
          c.backText.toLowerCase().contains(query)
        ).toList();
      }
      switch (_sortOption) {
        case _SortOption.newest:
          _filtered.sort((a, b) => b.id!.compareTo(a.id!));
        case _SortOption.oldest:
          _filtered.sort((a, b) => a.id!.compareTo(b.id!));
        case _SortOption.alphabetical:
          _filtered.sort((a, b) => a.frontText.toLowerCase().compareTo(b.frontText.toLowerCase()));
        case _SortOption.favoritesFirst:
          _filtered.sort((a, b) {
            if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
            return b.id!.compareTo(a.id!);
          });
      }
    });
  }

  void _editCard(FlashCard card) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddCardScreen(deck: widget.deck, existingCard: card),
      ),
    ).then((_) => _load());
  }

  void _enterSelectMode(FlashCard card) {
    setState(() {
      _selectMode = true;
      _selected.add(card.id!);
    });
  }

  void _toggleSelection(FlashCard card) {
    setState(() {
      if (_selected.contains(card.id!)) {
        _selected.remove(card.id!);
        if (_selected.isEmpty) _selectMode = false;
      } else {
        _selected.add(card.id!);
      }
    });
  }

  void _selectAll() {
    setState(() {
      if (_selected.length == _filtered.length) {
        _selected.clear();
        _selectMode = false;
      } else {
        _selected.addAll(_filtered.map((c) => c.id!));
      }
    });
  }

  void _exitSelectMode() {
    setState(() {
      _selectMode = false;
      _selected.clear();
    });
  }

  Future<void> _deleteSelected() async {
    if (_selected.isEmpty) return;
    final count = _selected.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Cards'),
        content: Text('Delete $count selected card${count > 1 ? 's' : ''}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final deletedCards = _allCards.where((c) => _selected.contains(c.id)).toList();
      await context.read<AppProvider>().cardRepo.deleteCards(_selected.toList());
      _exitSelectMode();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$count card${count > 1 ? 's' : ''} deleted'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          backgroundColor: AppTheme.primary,
          action: SnackBarAction(
            label: 'Undo',
            textColor: Colors.white,
            onPressed: () async {
              await context.read<AppProvider>().cardRepo.insertCards(deletedCards);
              _load();
            },
          ),
        ),
      );
    }
  }

  PopupMenuEntry<_SortOption> _sortItem(_SortOption value, String label) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          if (_sortOption == value)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.check_rounded, size: 16, color: AppTheme.primary),
            ),
          Text(label),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppProvider>().isDarkTheme;
    final bg = isDark ? AppTheme.darkBg : AppTheme.lightBg;

    return Scaffold(
      backgroundColor: bg,
      appBar: _selectMode ? _buildSelectAppBar(bg, isDark) : _buildNormalAppBar(bg),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search cards...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () => _searchCtrl.clear(),
                      )
                    : null,
                filled: true,
                fillColor: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.primary),
                ),
              ),
              style: TextStyle(color: isDark ? AppTheme.darkText : AppTheme.lightText),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  _selectMode
                      ? '${_selected.length} selected'
                      : _searchCtrl.text.isEmpty
                          ? '${_allCards.length} cards'
                          : '${_filtered.length} of ${_allCards.length} cards',
                  style: TextStyle(
                    fontSize: 13,
                    color: _selectMode
                        ? AppTheme.primary
                        : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                    fontWeight: _selectMode ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                const Spacer(),
                if (!_selectMode)
                  PopupMenuButton<_SortOption>(
                    icon: Icon(Icons.sort_rounded, size: 20,
                      color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                    onSelected: (v) {
                      setState(() => _sortOption = v);
                      _applyFilter();
                    },
                    itemBuilder: (_) => [
                      _sortItem(_SortOption.newest, 'Newest first'),
                      _sortItem(_SortOption.oldest, 'Oldest first'),
                      _sortItem(_SortOption.alphabetical, 'A-Z'),
                      _sortItem(_SortOption.favoritesFirst, 'Favorites first'),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
                : _filtered.isEmpty
                    ? _buildEmpty(isDark)
                    : _buildList(isDark),
          ),
        ],
      ),
    );
  }

  AppBar _buildNormalAppBar(Color bg) {
    return AppBar(
      backgroundColor: bg,
      title: Text(widget.deck.name),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        if (widget.onImportExport != null)
          IconButton(
            icon: const Icon(Icons.swap_vert_rounded),
            tooltip: 'Import / Export',
            onPressed: () {
              widget.onImportExport!();
            },
          ),
        IconButton(
          icon: const Icon(Icons.add_rounded),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AddCardScreen(deck: widget.deck)),
            ).then((_) => _load());
          },
        ),
      ],
    );
  }

  AppBar _buildSelectAppBar(Color bg, bool isDark) {
    return AppBar(
      backgroundColor: bg,
      leading: IconButton(
        icon: const Icon(Icons.close_rounded),
        onPressed: _exitSelectMode,
      ),
      title: Text('${_selected.length} selected'),
      actions: [
        TextButton(
          onPressed: _selectAll,
          child: Text(
            _selected.length == _filtered.length ? 'Deselect All' : 'Select All',
            style: const TextStyle(color: AppTheme.primary),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.delete_rounded, color: AppTheme.danger),
          onPressed: _selected.isNotEmpty ? _deleteSelected : null,
        ),
      ],
    );
  }

  Widget _buildEmpty(bool isDark) {
    final isSearching = _searchCtrl.text.isNotEmpty;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSearching ? Icons.search_off_rounded : Icons.style_outlined,
            size: 48,
            color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            isSearching ? 'No cards found' : 'No cards yet',
            style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
          ),
          if (!isSearching && widget.onImportExport != null) ...[
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: ElevatedButton.icon(
                onPressed: widget.onImportExport,
                icon: const Icon(Icons.swap_vert_rounded),
                label: const Text('Import / Export'),
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildList(bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      itemCount: _filtered.length,
      itemBuilder: (_, i) {
        final card = _filtered[i];
        final isSelected = _selected.contains(card.id);

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _selectMode
              ? _buildSelectableCard(card, isSelected, isDark)
              : Dismissible(
                  key: ValueKey(card.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.delete_rounded, color: AppTheme.danger),
                  ),
                  onDismissed: (_) async {
                    await context.read<AppProvider>().cardRepo.deleteCard(card.id!);
                    _load();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('"${card.frontText}" deleted'),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        backgroundColor: AppTheme.primary,
                        action: SnackBarAction(
                          label: 'Undo',
                          textColor: Colors.white,
                          onPressed: () async {
                            await context.read<AppProvider>().cardRepo.insertCard(card);
                            _load();
                          },
                        ),
                      ),
                    );
                  },
                  child: _buildCardTile(card, isDark, isSelected),
                ),
        );
      },
    );
  }

  Widget _buildSelectableCard(FlashCard card, bool isSelected, bool isDark) {
    return GestureDetector(
      onTap: () => _toggleSelection(card),
      child: _buildCardTile(card, isDark, isSelected),
    );
  }

  Widget _buildCardTile(FlashCard card, bool isDark, bool isSelected) {
    return Material(
      color: isSelected
          ? AppTheme.primary.withValues(alpha: 0.08)
          : (isDark ? AppTheme.darkCard : AppTheme.lightCard),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: _selectMode ? () => _toggleSelection(card) : () => _editCard(card),
        onLongPress: _selectMode ? null : () => _enterSelectMode(card),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppTheme.primary.withValues(alpha: 0.4)
                  : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
            ),
          ),
          child: Row(
            children: [
              if (_selectMode)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Icon(
                    isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
                    color: isSelected
                        ? AppTheme.primary
                        : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                    size: 22,
                  ),
                )
              else if (card.isFavorite)
                const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: Icon(Icons.favorite_rounded, color: AppTheme.danger, size: 16),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.frontText,
                      style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? AppTheme.darkText : AppTheme.lightText),
                      maxLines: 2,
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
              if (!_selectMode)
                Icon(Icons.edit_rounded, size: 16, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
