import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';

class DeckCardWidget extends StatelessWidget {
  final Deck deck;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onManageCards;
  final VoidCallback onAddCard;
  final VoidCallback onDelete;
  final VoidCallback onImportExport;
  final VoidCallback onRename;
  final VoidCallback? onReset;

  const DeckCardWidget({
    super.key,
    required this.deck,
    required this.isDark,
    required this.onTap,
    required this.onManageCards,
    required this.onAddCard,
    required this.onDelete,
    required this.onImportExport,
    required this.onRename,
    this.onReset,
  });

  Color _deckColor() {
    try {
      return Color(int.parse(deck.color.replaceFirst('#', 'FF'), radix: 16));
    } catch (_) {
      return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _deckColor();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
              ),
            ),
            child: Row(
              children: [
                _DeckIcon(icon: deck.icon, color: color),
                const SizedBox(width: 14),
                Expanded(
                  child: _DeckInfo(
                    name: deck.name,
                    cardCount: deck.cardCount,
                    dueCount: deck.dueCount,
                    masteredCount: deck.masteredCount,
                    isDark: isDark,
                  ),
                ),
                _DeckMenu(
                  isDark: isDark,
                  onManageCards: onManageCards,
                  onAddCard: onAddCard,
                  onImportExport: onImportExport,
                  onRename: onRename,
                  onReset: onReset,
                  onDelete: onDelete,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeckIcon extends StatelessWidget {
  final String icon;
  final Color color;

  const _DeckIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final isImage = icon.startsWith('/');
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: isImage
            ? Image.file(File(icon), width: 52, height: 52, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(child: Text('📚', style: TextStyle(fontSize: 26))))
            : Center(child: Text(icon, style: const TextStyle(fontSize: 26))),
      ),
    );
  }
}

class _DeckInfo extends StatelessWidget {
  final String name;
  final int cardCount;
  final int dueCount;
  final int masteredCount;
  final bool isDark;

  const _DeckInfo({
    required this.name,
    required this.cardCount,
    required this.dueCount,
    required this.masteredCount,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final progress = cardCount > 0 ? masteredCount / cardCount : 0.0;
    final percent = (progress * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: isDark ? AppTheme.darkText : AppTheme.lightText,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _StatChip(
              label: '$cardCount cards',
              icon: Icons.style_rounded,
              color: isDark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
            ),
            const SizedBox(width: 8),
            if (dueCount > 0)
              _StatChip(
                label: '$dueCount due',
                icon: Icons.schedule_rounded,
                color: AppTheme.warning,
              ),
          ],
        ),
        if (cardCount > 0) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                    color: progress >= 1.0 ? AppTheme.success : AppTheme.primary,
                    minHeight: 5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: progress >= 1.0
                      ? AppTheme.success
                      : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _DeckMenu extends StatelessWidget {
  final bool isDark;
  final VoidCallback onManageCards;
  final VoidCallback onAddCard;
  final VoidCallback onImportExport;
  final VoidCallback onRename;
  final VoidCallback? onReset;
  final VoidCallback onDelete;

  const _DeckMenu({
    required this.isDark,
    required this.onManageCards,
    required this.onAddCard,
    required this.onImportExport,
    required this.onRename,
    this.onReset,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: Icon(
        Icons.more_vert_rounded,
        color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
      ),
      color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
      onSelected: (val) {
        switch (val) {
          case 'manage':
            onManageCards();
          case 'add':
            onAddCard();
          case 'import_export':
            onImportExport();
          case 'rename':
            onRename();
          case 'reset':
            onReset?.call();
          case 'delete':
            onDelete();
        }
      },
      itemBuilder: (_) => [
        _menuItem('manage', Icons.edit_note_rounded, 'Manage Cards'),
        _menuItem('add', Icons.add_rounded, 'Add Card'),
        _menuItem('import_export', Icons.swap_vert_rounded, 'Import / Export'),
        _menuItem('rename', Icons.edit_rounded, 'Edit Deck'),
        const PopupMenuDivider(),
        if (onReset != null)
          _menuItem('reset', Icons.restart_alt_rounded, 'Reset Progress', AppTheme.warning),
        _menuItem('delete', Icons.delete_outline_rounded, 'Delete Deck', AppTheme.danger),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String label, [
    Color? color,
  ]) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(label, style: color != null ? TextStyle(color: color) : null),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _StatChip({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
