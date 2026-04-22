import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../core/utils/app_provider.dart';
import '../../core/theme/app_theme.dart';

class CreateDeckDialog extends StatefulWidget {
  const CreateDeckDialog({super.key});

  @override
  State<CreateDeckDialog> createState() => _CreateDeckDialogState();
}

class _CreateDeckDialogState extends State<CreateDeckDialog> {
  final _nameCtrl = TextEditingController();
  String _selectedIcon = '📚';
  String _selectedColor = '#6366F1';

  static const _icons = [
    '📚', '🧠', '🔬', '🌍', '💻', '🎵', '📝', '🏆', '🌱', '⚡'
  ];
  static const _colors = [
    '#6366F1', '#10B981', '#F59E0B', '#EF4444',
    '#8B5CF6', '#EC4899', '#06B6D4', '#84CC16',
  ];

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
        'Create New Deck',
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
            decoration: const InputDecoration(
              labelText: 'Deck Name',
              hintText: 'e.g., English Vocabulary',
            ),
            style: TextStyle(
              color: isDark ? AppTheme.darkText : AppTheme.lightText,
            ),
          ),
          const SizedBox(height: 16),
          _label('Icon', isDark),
          const SizedBox(height: 8),
          _buildIconPicker(isDark),
          const SizedBox(height: 16),
          _label('Color', isDark),
          const SizedBox(height: 8),
          _buildColorPicker(isDark),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(
              color: isDark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Create'),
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
                border: selected
                    ? Border.all(color: AppTheme.primary, width: 2)
                    : null,
              ),
              child: Center(
                child: Text(icon, style: const TextStyle(fontSize: 22)),
              ),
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

  Widget _buildColorPicker(bool isDark) {
    return Wrap(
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
                  ? Border.all(
                      color: isDark ? AppTheme.darkText : AppTheme.lightText,
                      width: 3,
                    )
                  : null,
            ),
            child: selected
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : null,
          ),
        );
      }).toList(),
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    await context.read<AppProvider>().createDeck(name, _selectedIcon, _selectedColor);
    if (mounted) Navigator.pop(context);
  }
}
