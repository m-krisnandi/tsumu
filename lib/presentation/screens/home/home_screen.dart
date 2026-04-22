import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:package_info_plus/package_info_plus.dart';
import '../../../core/utils/app_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/import_export_service.dart';
import '../../../core/services/anki_import_service.dart';
import '../../../core/services/notification_service.dart' show NotificationService, ReminderResult;
import '../../../data/models/models.dart';
import '../add_card/add_card_screen.dart';
import '../study/study_screen.dart';
import '../manage/manage_cards_screen.dart';
import '../../widgets/deck_card_widget.dart';
import '../../widgets/create_deck_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _reminderEnabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadDecks();
    });
    _loadReminderState();
  }

  Future<void> _loadReminderState() async {
    final enabled = await NotificationService().isEnabled;
    if (mounted) setState(() => _reminderEnabled = enabled);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final decks = provider.decks;
    final isDark = provider.isDarkTheme;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      appBar: AppBar(
        backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset('assets/Tsumu.png', width: 32, height: 32),
            ),
            const SizedBox(width: 10),
            const Text('Tsumu'),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: isDark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
            ),
            onPressed: () => provider.toggleTheme(),
          ),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert_rounded,
              color: isDark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
            ),
            color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
            onSelected: (val) {
              switch (val) {
                case 'backup':
                  _backupData(context);
                case 'restore':
                  _restoreData(context);
                case 'reminder':
                  _toggleReminder();
                case 'about':
                  _showAbout(context);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'backup',
                child: Row(
                  children: [
                    Icon(Icons.backup_rounded, size: 18, color: isDark ? AppTheme.darkText : AppTheme.lightText),
                    const SizedBox(width: 8),
                    const Text('Backup Data'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'restore',
                child: Row(
                  children: [
                    Icon(Icons.restore_rounded, size: 18, color: isDark ? AppTheme.darkText : AppTheme.lightText),
                    const SizedBox(width: 8),
                    const Text('Restore Data'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'reminder',
                child: Row(
                  children: [
                    Icon(
                      _reminderEnabled ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
                      size: 18,
                      color: _reminderEnabled ? AppTheme.primary : (isDark ? AppTheme.darkText : AppTheme.lightText),
                    ),
                    const SizedBox(width: 8),
                    Text(_reminderEnabled ? 'Reminder On' : 'Reminder Off'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'about',
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: isDark ? AppTheme.darkText : AppTheme.lightText),
                    const SizedBox(width: 8),
                    const Text('About'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: provider.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary))
          : decks.isEmpty
              ? _buildEmptyState(context, isDark)
              : _buildDeckList(context, decks, isDark),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateDeckDialog(context),
        icon: const Icon(Icons.add_rounded),
        label:
            const Text('New Deck', style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.layers_rounded,
                color: AppTheme.primary, size: 56),
          ),
          const SizedBox(height: 24),
          Text(
            'No decks yet',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isDark ? AppTheme.darkText : AppTheme.lightText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first deck and start learning!',
            style: TextStyle(
              color: isDark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => _showCreateDeckDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create New Deck'),
          ),
        ],
      ),
    );
  }

  Widget _buildDeckList(BuildContext context, List<Deck> decks, bool isDark) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      proxyDecorator: (child, _, animation) {
        return AnimatedBuilder(
          animation: animation,
          builder: (_, __) => Material(
            color: Colors.transparent,
            elevation: 4,
            borderRadius: BorderRadius.circular(16),
            child: child,
          ),
        );
      },
      onReorder: (oldIndex, newIndex) {
        context.read<AppProvider>().reorderDecks(oldIndex, newIndex);
      },
      itemCount: decks.length,
      itemBuilder: (ctx, i) => DeckCardWidget(
        key: ValueKey(decks[i].id),
        deck: decks[i],
        isDark: isDark,
        onTap: () => _openStudy(ctx, decks[i]),
        onManageCards: () => _openManageCards(ctx, decks[i]),
        onAddCard: () => _openAddCard(ctx, decks[i]),
        onImportExport: () => _showImportExportSheet(ctx, decks[i]),
        onRename: () => _editDeck(ctx, decks[i]),
        onDelete: () => _confirmDelete(ctx, decks[i]),
        onReset: () => _confirmReset(ctx, decks[i]),
      ),
    );
  }

  // ── Navigation ──

  void _openStudy(BuildContext context, Deck deck) {
    Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => StudyScreen(deck: deck)),
    ).then((result) {
      if (!mounted) return;
      this.context.read<AppProvider>().loadDecks();
      if (result == 'import') {
        _showImportSheet(this.context, deck);
      }
    });
  }

  void _openManageCards(BuildContext context, Deck deck) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ManageCardsScreen(
          deck: deck,
          onImportExport: () => _showImportExportSheet(context, deck),
        ),
      ),
    ).then((_) {
      if (mounted) this.context.read<AppProvider>().loadDecks();
    });
  }

  void _openAddCard(BuildContext context, Deck deck) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddCardScreen(deck: deck)),
    ).then((_) {
      if (mounted) this.context.read<AppProvider>().loadDecks();
    });
  }

  Future<void> _showCreateDeckDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (_) => const CreateDeckDialog(),
    );
    if (mounted) this.context.read<AppProvider>().loadDecks();
  }

  // ── Import / Export ──

  Future<void> _importCsv(BuildContext context, Deck deck) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: true,
      );
      if (result == null || result.files.single.bytes == null) return;
      final cards =
          ImportExportService.parseCsvBytes(deck.id!, result.files.single.bytes!);
      if (!context.mounted) return;
      if (cards.isEmpty) {
        _showSnack(context, 'No valid cards found in CSV file');
        return;
      }
      final provider = context.read<AppProvider>();
      await provider.cardRepo.insertCards(cards);
      await provider.loadDecks();
      if (context.mounted) _showSnack(context, '${cards.length} cards imported!');
    } catch (e) {
      if (context.mounted) _showSnack(context, 'Error: Invalid CSV format');
    }
  }

  Future<void> _importExcel(BuildContext context, Deck deck) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
        withData: true,
      );
      if (result == null || result.files.single.bytes == null) return;
      final cards = ImportExportService.parseExcelBytes(
          deck.id!, result.files.single.bytes!);
      if (!context.mounted) return;
      if (cards.isEmpty) {
        _showSnack(context, 'No valid cards found in Excel file');
        return;
      }
      final provider = context.read<AppProvider>();
      await provider.cardRepo.insertCards(cards);
      await provider.loadDecks();
      if (context.mounted) {
        _showSnack(context, '${cards.length} cards imported!');
      }
    } catch (e) {
      if (context.mounted) _showSnack(context, 'Error: Invalid Excel format');
    }
  }

  Future<void> _exportCsv(BuildContext context, Deck deck) async {
    try {
      final provider = context.read<AppProvider>();
      final cards = await provider.cardRepo.getCardsByDeck(deck.id!);
      if (!context.mounted) return;
      if (cards.isEmpty) {
        _showSnack(context, 'No cards to export');
        return;
      }
      final path = await ImportExportService.exportToCsv(deck, cards);
      if (path != null && context.mounted) _showSnack(context, 'CSV exported!');
    } catch (e) {
      if (context.mounted) _showSnack(context, 'Export failed');
    }
  }

  Future<void> _exportExcel(BuildContext context, Deck deck) async {
    try {
      final provider = context.read<AppProvider>();
      final cards = await provider.cardRepo.getCardsByDeck(deck.id!);
      if (!context.mounted) return;
      if (cards.isEmpty) {
        _showSnack(context, 'No cards to export');
        return;
      }
      final path = await ImportExportService.exportToExcel(deck, cards);
      if (path != null && context.mounted) _showSnack(context, 'Excel exported!');
    } catch (e) {
      if (context.mounted) _showSnack(context, 'Export failed');
    }
  }

  Future<void> _importAnki(BuildContext context, Deck deck) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: false,
      );
      if (result == null) return;
      final file = result.files.single;
      final filePath = file.path;
      if (filePath == null) {
        if (context.mounted) _showSnack(context, 'Could not access file');
        return;
      }
      if (!file.name.toLowerCase().endsWith('.apkg')) {
        if (context.mounted) _showSnack(context, 'Please select an .apkg file');
        return;
      }
      if (!context.mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      );
      final cards = await AnkiImportService.parseApkgFile(deck.id!, filePath);
      if (!context.mounted) return;
      Navigator.pop(context);
      if (cards.isEmpty) {
        _showSnack(context, 'No valid cards found in Anki file');
        return;
      }
      final provider = context.read<AppProvider>();
      await provider.cardRepo.insertCards(cards);
      await provider.loadDecks();
      if (context.mounted) _showSnack(context, '${cards.length} cards imported from Anki!');
    } catch (e) {
      if (context.mounted) _showSnack(context, 'Error importing Anki file');
    }
  }

  // ── Templates ──

  Future<void> _downloadCsvTemplate(BuildContext context) async {
    try {
      final path = await ImportExportService.downloadCsvTemplate();
      if (!context.mounted) return;
      if (path != null) {
        _showSnack(context, 'CSV template saved!');
      }
    } catch (e) {
      if (context.mounted) _showSnack(context, 'Failed to save CSV template');
    }
  }

  Future<void> _downloadExcelTemplate(BuildContext context) async {
    try {
      final path = await ImportExportService.downloadExcelTemplate();
      if (!context.mounted) return;
      if (path != null) {
        _showSnack(context, 'Excel template saved!');
      }
    } catch (e) {
      if (context.mounted) _showSnack(context, 'Failed to save Excel template');
    }
  }

  // ── Edit Deck ──

  Future<void> _editDeck(BuildContext context, Deck deck) async {
    final result = await showDialog<Deck>(
      context: context,
      builder: (_) => _EditDeckDialog(deck: deck),
    );
    if (result != null && context.mounted) {
      await context.read<AppProvider>().updateDeck(result);
    }
  }

  // ── Destructive actions ──

  Future<void> _confirmDelete(BuildContext context, Deck deck) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Deck'),
        content: Text('Delete "${deck.name}"? All cards will be removed.'),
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
      await context.read<AppProvider>().deleteDeck(deck.id!);
    }
  }

  Future<void> _confirmReset(BuildContext context, Deck deck) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reset Progress'),
        content: Text(
          'Reset all study progress for "${deck.name}"? '
          'Cards will not be deleted, but all SRS data will be cleared.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Reset', style: TextStyle(color: AppTheme.warning)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AppProvider>().resetDeckProgress(deck.id!);
      if (context.mounted) _showSnack(context, 'Progress reset for "${deck.name}"');
    }
  }

  // ── Import / Export Sheet ──

  void _showImportExportSheet(BuildContext context, Deck deck) {
    final isDark = context.read<AppProvider>().isDarkTheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppTheme.darkCard : AppTheme.lightCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollController) => SafeArea(
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Import / Export',
                style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold,
                  color: isDark ? AppTheme.darkText : AppTheme.lightText,
                ),
              ),
              const SizedBox(height: 16),
              _sheetSectionLabel('Import', isDark),
              _sheetOption(ctx, Icons.upload_file_rounded, 'CSV', () {
                Navigator.pop(ctx);
                _importCsv(context, deck);
              }, isDark),
              _sheetOption(ctx, Icons.table_chart_rounded, 'Excel', () {
                Navigator.pop(ctx);
                _importExcel(context, deck);
              }, isDark),
              _sheetOption(ctx, Icons.school_rounded, 'Anki (.apkg)', () {
                Navigator.pop(ctx);
                _importAnki(context, deck);
              }, isDark),
              const SizedBox(height: 8),
              _sheetSectionLabel('Export', isDark),
              _sheetOption(ctx, Icons.file_download_outlined, 'CSV', () {
                Navigator.pop(ctx);
                _exportCsv(context, deck);
              }, isDark),
              _sheetOption(ctx, Icons.file_download_outlined, 'Excel', () {
                Navigator.pop(ctx);
                _exportExcel(context, deck);
              }, isDark),
              const SizedBox(height: 8),
              _sheetSectionLabel('Templates', isDark),
              _sheetOption(ctx, Icons.description_outlined, 'CSV Template', () {
                Navigator.pop(ctx);
                _downloadCsvTemplate(context);
              }, isDark),
              _sheetOption(ctx, Icons.description_outlined, 'Excel Template', () {
                Navigator.pop(ctx);
                _downloadExcelTemplate(context);
              }, isDark),
            ],
          ),
        ),
      ),
    );
  }

  void _showImportSheet(BuildContext context, Deck deck) {
    _showImportExportSheet(context, deck);
  }

  Widget _sheetSectionLabel(String label, bool isDark) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, bottom: 4),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _sheetOption(BuildContext context, IconData icon, String label, VoidCallback onTap, bool isDark) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: AppTheme.primary, size: 20),
      title: Text(label, style: TextStyle(color: isDark ? AppTheme.darkText : AppTheme.lightText)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: onTap,
    );
  }

  // ── Backup / Restore ──

  Future<void> _backupData(BuildContext context) async {
    try {
      final provider = context.read<AppProvider>();
      final dbHelper = provider.dbHelper;
      final dbPath = await dbHelper.getDbPath();
      await dbHelper.close();
      final bytes = await File(dbPath).readAsBytes();
      await dbHelper.reopen();

      final now = DateTime.now();
      final fileName = 'flashcard_backup_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.db';

      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Backup',
        fileName: fileName,
        bytes: bytes,
      );
      if (path != null && context.mounted) {
        _showSnack(context, 'Backup saved!');
      }
    } catch (e) {
      if (context.mounted) _showSnack(context, 'Backup failed');
    }
  }

  Future<void> _restoreData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Restore Data'),
        content: const Text(
          'This will replace ALL current data with the backup. '
          'Any existing decks, cards, and progress will be lost.\n\n'
          'Are you sure?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore', style: TextStyle(color: AppTheme.warning)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: false,
      );
      if (result == null || result.files.single.path == null) return;
      final filePath = result.files.single.path!;
      if (!context.mounted) return;
      final provider = context.read<AppProvider>();
      await provider.restoreDatabase(filePath);
      if (context.mounted) _showSnack(context, 'Data restored!');
    } catch (e) {
      final msg = e.toString().contains('Not a valid')
          ? 'Not a valid database file'
          : 'Restore failed';
      if (context.mounted) _showSnack(context, msg);
    }
  }

  Future<void> _showAbout(BuildContext context) async {
    final info = await PackageInfo.fromPlatform();
    if (!context.mounted) return;
    final isDark = context.read<AppProvider>().isDarkTheme;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.auto_stories_rounded, color: AppTheme.primary, size: 24),
            ),
            const SizedBox(width: 12),
            Text('Tsumu', style: TextStyle(color: isDark ? AppTheme.darkText : AppTheme.lightText)),
          ],
        ),
        content: Text(
          'Version ${info.version} (${info.buildNumber})',
          style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // ── Reminder ──

  Future<void> _toggleReminder() async {
    final ns = NotificationService();
    final hour = await ns.reminderHour;
    final minute = await ns.reminderMinute;
    if (!mounted) return;

    final result = await showDialog<_ReminderResult>(
      context: context,
      builder: (ctx) => _ReminderDialog(
        initialTime: TimeOfDay(hour: hour, minute: minute),
        isEnabled: _reminderEnabled,
      ),
    );
    if (result == null) return;

    if (result.turnOff) {
      await ns.disableReminder();
      if (mounted) {
        setState(() => _reminderEnabled = false);
        _showSnack(context, 'Daily reminder disabled');
      }
    } else {
      final status = await ns.enableReminder(hour: result.time!.hour, minute: result.time!.minute);
      if (!mounted) return;
      switch (status) {
        case ReminderResult.enabled:
          setState(() => _reminderEnabled = true);
          final label = result.time!.format(context);
          _showSnack(context, 'Daily reminder set for $label');
        case ReminderResult.needsAlarmPermission:
          setState(() => _reminderEnabled = true);
          _showSnack(context, 'Reminder set');
        case ReminderResult.failed:
          _showSnack(context, 'Failed to set reminder');
      }
    }
  }

  // ── Helpers ──

  void _showSnack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: AppTheme.primary,
      ),
    );
  }
}

class _EditDeckDialog extends StatefulWidget {
  final Deck deck;
  const _EditDeckDialog({required this.deck});

  @override
  State<_EditDeckDialog> createState() => _EditDeckDialogState();
}

class _EditDeckDialogState extends State<_EditDeckDialog> {
  late final TextEditingController _nameCtrl;
  late String _selectedIcon;
  late String _selectedColor;

  static const _icons = [
    '📚', '🧠', '🔬', '🌍', '💻', '🎵', '📝', '🏆', '🌱', '⚡'
  ];
  static const _colors = [
    '#6366F1', '#10B981', '#F59E0B', '#EF4444',
    '#8B5CF6', '#EC4899', '#06B6D4', '#84CC16',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.deck.name);
    _selectedIcon = widget.deck.icon;
    _selectedColor = widget.deck.color;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppProvider>().isDarkTheme;

    return AlertDialog(
      backgroundColor: isDark ? AppTheme.darkCard : AppTheme.lightCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      scrollable: true,
      title: Text(
        'Edit Deck',
        style: TextStyle(
          color: isDark ? AppTheme.darkText : AppTheme.lightText,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameCtrl,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Deck Name'),
            style: TextStyle(color: isDark ? AppTheme.darkText : AppTheme.lightText),
          ),
          const SizedBox(height: 16),
          _label('Icon', isDark),
          const SizedBox(height: 8),
          _buildIconPicker(isDark),
          const SizedBox(height: 16),
          _label('Color', isDark),
          const SizedBox(height: 8),
          Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _colors.map((c) {
                Color color;
                try {
                  color = Color(int.parse(c.replaceFirst('#', 'FF'), radix: 16));
                } catch (_) {
                  color = AppTheme.primary;
                }
                final selected = _selectedColor == c;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = c),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: isDark ? AppTheme.darkText : AppTheme.lightText, width: 3)
                          : null,
                    ),
                    child: selected ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                  ),
                );
              }).toList(),
            ),
          ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
        ),
        ElevatedButton(
          onPressed: () {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context, widget.deck.copyWith(
              name: name,
              icon: _selectedIcon,
              color: _selectedColor,
            ));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null || result.files.single.path == null) return;
    final srcPath = result.files.single.path!;
    final docDir = await getApplicationDocumentsDirectory();
    final iconDir = Directory(p.join(docDir.path, 'deck_icons'));
    if (!iconDir.existsSync()) iconDir.createSync();
    final ext = p.extension(srcPath);
    final destPath = p.join(iconDir.path, '${DateTime.now().millisecondsSinceEpoch}$ext');
    await File(srcPath).copy(destPath);
    if (mounted) setState(() => _selectedIcon = destPath);
  }

  Widget _buildIconPicker(bool isDark) {
    final isCustom = _selectedIcon.startsWith('/');
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ..._icons.map((icon) {
          final selected = _selectedIcon == icon;
          return GestureDetector(
            onTap: () => setState(() => _selectedIcon = icon),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.primary.withValues(alpha: 0.2)
                    : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                borderRadius: BorderRadius.circular(10),
                border: selected ? Border.all(color: AppTheme.primary, width: 2) : null,
              ),
              child: Center(child: Text(icon, style: const TextStyle(fontSize: 22))),
            ),
          );
        }),
        GestureDetector(
          onTap: _pickImage,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isCustom
                  ? AppTheme.primary.withValues(alpha: 0.2)
                  : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
              borderRadius: BorderRadius.circular(10),
              border: isCustom ? Border.all(color: AppTheme.primary, width: 2) : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: isCustom
                  ? Image.file(File(_selectedIcon), width: 44, height: 44, fit: BoxFit.cover)
                  : Icon(Icons.add_photo_alternate_outlined, size: 22,
                      color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(String text, bool isDark) {
    return Text(
      text,
      style: TextStyle(
        color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _ReminderResult {
  final TimeOfDay? time;
  final bool turnOff;
  _ReminderResult({this.time, this.turnOff = false});
}

class _ReminderDialog extends StatefulWidget {
  final TimeOfDay initialTime;
  final bool isEnabled;
  const _ReminderDialog({required this.initialTime, required this.isEnabled});

  @override
  State<_ReminderDialog> createState() => _ReminderDialogState();
}

class _ReminderDialogState extends State<_ReminderDialog> {
  late TimeOfDay _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialTime;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppProvider>().isDarkTheme;
    final label = _selected.format(context);

    return AlertDialog(
      backgroundColor: isDark ? AppTheme.darkCard : AppTheme.lightCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Daily Reminder',
        style: TextStyle(
          color: isDark ? AppTheme.darkText : AppTheme.lightText,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Remind me every day at:',
            style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: _selected,
              );
              if (picked != null) setState(() => _selected = picked);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.access_time_rounded, color: AppTheme.primary),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (widget.isEnabled)
          TextButton(
            onPressed: () => Navigator.pop(context, _ReminderResult(turnOff: true)),
            child: const Text('Turn Off', style: TextStyle(color: AppTheme.danger)),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel', style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _ReminderResult(time: _selected)),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
