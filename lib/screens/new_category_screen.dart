import 'package:emoji_picker_flutter/emoji_picker_flutter.dart' as ep;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../state/today_state.dart';
import '../theme/app_theme.dart';

const _maxName = 10;

/// Ignores the emoji style mark and skin tones, so variants count as the same.
String _plain(String e) =>
    e.replaceAll(RegExp('[\u{FE0F}\u{1F3FB}-\u{1F3FF}]', unicode: true), '');

class NewCategoryScreen extends StatefulWidget {
  const NewCategoryScreen({super.key, required this.slotIndex});
  final int slotIndex;

  @override
  State<NewCategoryScreen> createState() => _NewCategoryScreenState();
}

class _NewCategoryScreenState extends State<NewCategoryScreen> {
  final _name = TextEditingController();
  String? _emoji;
  String? _emojiMessage;
  bool _saving = false;

  // Built once, so typing doesn't rebuild the whole emoji grid.
  late final Widget _picker = ep.EmojiPicker(
    onEmojiSelected: (_, e) => _pick(e.emoji),
    config: const ep.Config(
      height: null,
      emojiViewConfig: ep.EmojiViewConfig(
        columns: 7,
        emojiSizeMax: 28,
        backgroundColor: AppColors.card,
      ),
      categoryViewConfig: ep.CategoryViewConfig(
        initCategory: ep.Category.SMILEYS,
        recentTabBehavior: ep.RecentTabBehavior.NONE,
        backgroundColor: AppColors.card,
        indicatorColor: AppColors.accent,
        iconColorSelected: AppColors.accent,
      ),
      bottomActionBarConfig: ep.BottomActionBarConfig(enabled: false),
    ),
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _pick(String emoji) {
    // Kept for deleted categories.
    if (_plain(emoji) == customEmoji || _plain(emoji) == '❔') {
      setState(() => _emojiMessage = 'That one is reserved');
      return;
    }
    final owner = context
        .read<TodayState>()
        .categories
        .where((c) => _plain(c.emoji) == _plain(emoji))
        .firstOrNull;
    setState(() {
      if (owner == null) {
        _emoji = emoji;
        _emojiMessage = null;
      } else {
        // The earlier pick, if any, stays selected.
        _emojiMessage = 'Already used by ${owner.name}';
      }
    });
  }

  Future<void> _add() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await context.read<TodayState>().addCategory(
          name: _name.text.trim(), emoji: _emoji!, slotIndex: widget.slotIndex);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _emojiMessage = 'Could not save. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    final taken = context.watch<TodayState>().categories.any(
            (c) => c.name.toLowerCase() == name.toLowerCase());
    // While saving, the new name is already in the list: don't flag it.
    final duplicate = taken && !_saving;
    final reserved = name.toLowerCase() == customName.toLowerCase();
    final ready = name.isNotEmpty &&
        _emoji != null &&
        !taken &&
        !reserved &&
        !_saving;

    return Scaffold(
      backgroundColor: AppColors.background,
      // The keyboard covers the picker instead of squeezing the layout.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, color: AppColors.text),
                ),
                const SizedBox(width: 8),
                Text('New category', style: AppTheme.serif(26)),
              ]),
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: AppColors.card,
                    shape: ContinuousRectangleBorder(
                      borderRadius: BorderRadius.circular(54),
                      side: const BorderSide(
                          color: AppColors.border, width: 1.5),
                    ),
                  ),
                  child: Text(_emoji ?? '?',
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(fontSize: 36, height: 1.0)),
                ),
              ),
              const SizedBox(height: 4),
              Text(name.isEmpty ? 'Name' : name,
                  textAlign: TextAlign.center,
                  style: AppTheme.serif(20,
                      color: name.isEmpty
                          ? AppColors.textMuted
                          : AppColors.text)),
              const SizedBox(height: 8),
              TextField(
                controller: _name,
                maxLength: _maxName,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Name',
                  errorText: reserved
                      ? '"$customName" is reserved'
                      : (duplicate ? 'You already have "$name"' : null),
                  border: const OutlineInputBorder(),
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(_emojiMessage ?? 'Pick an emoji',
                    style: TextStyle(
                        fontSize: 14,
                        color: _emojiMessage == null
                            ? AppColors.textMuted
                            : AppColors.danger)),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Listener(
                  onPointerDown: (_) => FocusScope.of(context).unfocus(),
                  child: _picker,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: ready ? _add : null,
                  style: FilledButton.styleFrom(
                    disabledBackgroundColor: AppColors.disabledBg,
                    disabledForegroundColor: AppColors.disabledText,
                  ),
                  child: const Text('Add',
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
