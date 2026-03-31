import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;
import '../models/file_item.dart';
import '../theme/app_theme.dart';

enum _ViewMode { edit, preview, split }

class MarkdownEditorScreen extends StatefulWidget {
  final FileItem file;
  final bool isNew;

  const MarkdownEditorScreen({
    super.key,
    required this.file,
    this.isNew = false,
  });

  @override
  State<MarkdownEditorScreen> createState() => _MarkdownEditorScreenState();
}

class _MarkdownEditorScreenState extends State<MarkdownEditorScreen>
    with SingleTickerProviderStateMixin {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  _ViewMode _viewMode = _ViewMode.edit;
  bool _hasChanges = false;
  bool _isSaving = false;
  late TabController _tabController;

  // 撤销/重做历史
  final List<String> _history = [];
  int _historyIndex = -1;
  bool _isHistoryChange = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _controller = TextEditingController();
    _tabController = TabController(length: 2, vsync: this);

    if (widget.isNew) {
      _controller.text = '# 新建文档\n\n在这里开始写作...\n';
    } else {
      _loadFile();
    }

    _controller.addListener(_onTextChanged);
    _pushHistory(_controller.text);
  }

  void _loadFile() {
    try {
      final content = File(widget.file.path).readAsStringSync();
      _controller.text = content;
      _pushHistory(content);
    } catch (e) {
      _controller.text = '';
    }
  }

  void _onTextChanged() {
    if (_isHistoryChange) return;
    setState(() => _hasChanges = true);

    // 防抖历史记录（每输入一定量字符记录一次）
    if (_controller.text != (_history.isNotEmpty ? _history[_historyIndex] : '')) {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) _pushHistory(_controller.text);
      });
    }
  }

  void _pushHistory(String text) {
    if (_historyIndex < _history.length - 1) {
      _history.removeRange(_historyIndex + 1, _history.length);
    }
    _history.add(text);
    _historyIndex = _history.length - 1;

    // 最多保存50条历史
    if (_history.length > 50) {
      _history.removeAt(0);
      _historyIndex--;
    }
  }

  void _undo() {
    if (_historyIndex > 0) {
      _historyIndex--;
      _isHistoryChange = true;
      _controller.text = _history[_historyIndex];
      _controller.selection = TextSelection.collapsed(
          offset: _controller.text.length);
      _isHistoryChange = false;
      setState(() {});
    }
  }

  void _redo() {
    if (_historyIndex < _history.length - 1) {
      _historyIndex++;
      _isHistoryChange = true;
      _controller.text = _history[_historyIndex];
      _controller.selection = TextSelection.collapsed(
          offset: _controller.text.length);
      _isHistoryChange = false;
      setState(() {});
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final file = File(widget.file.path);
      await file.parent.create(recursive: true);
      await file.writeAsString(_controller.text);
      setState(() => _hasChanges = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_outline_rounded,
                    color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text('已保存'),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('保存失败: $e'),
            backgroundColor: AppColors.accent,
          ),
        );
      }
    }
    setState(() => _isSaving = false);
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('保存更改？'),
        content: const Text('文档有未保存的更改，是否保存？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('不保存', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _save();
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
            onPressed: () async {
              if (await _onWillPop()) {
                if (context.mounted) Navigator.of(context).pop();
              }
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    widget.file.nameWithoutExtension,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (_hasChanges)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              Text(
                '${_controller.text.split('\n').length} 行 · '
                '${_wordCount(_controller.text)} 字',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          actions: [
            // 撤销/重做
            if (_viewMode == _ViewMode.edit) ...[
              IconButton(
                icon: const Icon(Icons.undo_rounded, size: 20),
                onPressed: _historyIndex > 0 ? _undo : null,
                color: _historyIndex > 0
                    ? AppColors.textPrimary
                    : AppColors.textTertiary,
              ),
              IconButton(
                icon: const Icon(Icons.redo_rounded, size: 20),
                onPressed: _historyIndex < _history.length - 1 ? _redo : null,
                color: _historyIndex < _history.length - 1
                    ? AppColors.textPrimary
                    : AppColors.textTertiary,
              ),
            ],
            // 视图切换
            _ViewModeButton(
              currentMode: _viewMode,
              onChanged: (mode) => setState(() => _viewMode = mode),
            ),
            // 保存
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _hasChanges && !_isSaving ? _save : null,
                style: TextButton.styleFrom(
                  backgroundColor: _hasChanges
                      ? AppColors.primary
                      : AppColors.surfaceVariant,
                  foregroundColor: _hasChanges
                      ? Colors.white
                      : AppColors.textTertiary,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('保存', style: TextStyle(fontSize: 14)),
              ),
            ),
          ],
        ),

        body: Column(
          children: [
            const Divider(height: 1),
            // 格式化工具栏（仅在编辑模式显示）
            if (_viewMode != _ViewMode.preview)
              _FormatToolbar(
                controller: _controller,
                focusNode: _focusNode,
              ),
            const Divider(height: 1),
            // 主体内容区
            Expanded(
              child: _buildBody(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_viewMode) {
      case _ViewMode.edit:
        return _buildEditor();
      case _ViewMode.preview:
        return _buildPreview();
      case _ViewMode.split:
        return Row(
          children: [
            Expanded(child: _buildEditor()),
            const VerticalDivider(width: 1),
            Expanded(child: _buildPreview()),
          ],
        );
    }
  }

  Widget _buildEditor() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        maxLines: null,
        expands: true,
        style: const TextStyle(
          fontSize: 15,
          height: 1.7,
          color: AppColors.textPrimary,
          fontFamily: 'monospace',
        ),
        decoration: const InputDecoration(
          border: InputBorder.none,
          filled: false,
          hintText: '开始写作...',
        ),
        keyboardType: TextInputType.multiline,
        textAlignVertical: TextAlignVertical.top,
      ),
    );
  }

  Widget _buildPreview() {
    return Container(
      color: const Color(0xFFFAFBFF),
      child: Markdown(
        data: _controller.text,
        padding: const EdgeInsets.all(20),
        extensionSet: md.ExtensionSet(
          md.ExtensionSet.gitHubFlavored.blockSyntaxes,
          [
            md.EmojiSyntax(),
            ...md.ExtensionSet.gitHubFlavored.inlineSyntaxes,
          ],
        ),
        styleSheet: MarkdownStyleSheet(
          h1: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            height: 1.4,
          ),
          h2: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            height: 1.4,
          ),
          h3: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            height: 1.4,
          ),
          p: const TextStyle(
            fontSize: 15,
            height: 1.8,
            color: AppColors.textPrimary,
          ),
          code: TextStyle(
            fontSize: 13,
            fontFamily: 'monospace',
            backgroundColor: AppColors.surfaceVariant,
            color: AppColors.primary,
          ),
          codeblockDecoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(10),
          ),
          blockquoteDecoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: AppColors.primary, width: 3),
            ),
          ),
          blockquote: const TextStyle(
            fontSize: 15,
            color: AppColors.textSecondary,
            fontStyle: FontStyle.italic,
            height: 1.7,
          ),
          listBullet: const TextStyle(
            color: AppColors.primary,
            fontSize: 15,
          ),
          a: const TextStyle(
            color: AppColors.primaryLight,
            decoration: TextDecoration.underline,
          ),
          strong: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          em: const TextStyle(
            fontStyle: FontStyle.italic,
            color: AppColors.textPrimary,
          ),
          h1Padding: const EdgeInsets.only(bottom: 8, top: 16),
          h2Padding: const EdgeInsets.only(bottom: 6, top: 14),
          h3Padding: const EdgeInsets.only(bottom: 4, top: 12),
          pPadding: const EdgeInsets.only(bottom: 8),
          blockquotePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ),
    );
  }

  int _wordCount(String text) {
    // 计算中文字符数 + 英文单词数
    final chinese = RegExp(r'[\u4e00-\u9fff]').allMatches(text).length;
    final english = text
        .replaceAll(RegExp(r'[\u4e00-\u9fff]'), ' ')
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .length;
    return chinese + english;
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _focusNode.dispose();
    _tabController.dispose();
    super.dispose();
  }
}

// ─── 视图模式切换按钮 ────────────────────────────────────────────────────────

class _ViewModeButton extends StatelessWidget {
  final _ViewMode currentMode;
  final ValueChanged<_ViewMode> onChanged;

  const _ViewModeButton({
    required this.currentMode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_ViewMode>(
      icon: Icon(_modeIcon(currentMode), size: 20),
      onSelected: onChanged,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (_) => [
        _buildItem(_ViewMode.edit, Icons.edit_rounded, '编辑模式'),
        _buildItem(_ViewMode.preview, Icons.preview_rounded, '预览模式'),
        _buildItem(_ViewMode.split, Icons.view_column_rounded, '分栏模式'),
      ],
    );
  }

  PopupMenuItem<_ViewMode> _buildItem(
      _ViewMode mode, IconData icon, String label) {
    final selected = currentMode == mode;
    return PopupMenuItem(
      value: mode,
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: selected ? AppColors.primary : AppColors.textSecondary),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: selected ? AppColors.primary : AppColors.textPrimary,
              fontWeight:
                  selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          if (selected) ...[
            const Spacer(),
            const Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
          ]
        ],
      ),
    );
  }

  IconData _modeIcon(_ViewMode mode) {
    switch (mode) {
      case _ViewMode.edit:
        return Icons.edit_rounded;
      case _ViewMode.preview:
        return Icons.preview_rounded;
      case _ViewMode.split:
        return Icons.view_column_rounded;
    }
  }
}

// ─── 格式化工具栏 ──────────────────────────────────────────────────────────────

class _FormatToolbar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;

  const _FormatToolbar({
    required this.controller,
    required this.focusNode,
  });

  void _insertFormat(String prefix, String suffix, {String? placeholder}) {
    final text = controller.text;
    final sel = controller.selection;

    if (!sel.isValid) return;

    final selectedText = sel.textInside(text);
    final replacement = selectedText.isEmpty
        ? (placeholder ?? '文字')
        : selectedText;
    final newText = text.replaceRange(sel.start, sel.end,
        '$prefix$replacement$suffix');
    final cursorPos = sel.start + prefix.length + replacement.length;

    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: cursorPos),
    );
    focusNode.requestFocus();
  }

  void _insertLinePrefix(String prefix) {
    final text = controller.text;
    final sel = controller.selection;
    if (!sel.isValid) return;

    final lineStart = text.lastIndexOf('\n', sel.start - 1) + 1;
    final newText = text.substring(0, lineStart) +
        prefix +
        text.substring(lineStart);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(
          offset: sel.start + prefix.length),
    );
    focusNode.requestFocus();
  }

  void _insertAtCursor(String insertion) {
    final text = controller.text;
    final sel = controller.selection;
    if (!sel.isValid) return;

    final newText =
        text.substring(0, sel.start) + insertion + text.substring(sel.end);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(
          offset: sel.start + insertion.length),
    );
    focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      color: const Color(0xFFF8F9FD),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            _ToolbarBtn(
              icon: Icons.title_rounded,
              tooltip: '标题',
              onTap: () => _insertLinePrefix('# '),
            ),
            _ToolbarBtn(
              icon: Icons.format_bold_rounded,
              tooltip: '加粗',
              onTap: () => _insertFormat('**', '**', placeholder: '加粗文字'),
            ),
            _ToolbarBtn(
              icon: Icons.format_italic_rounded,
              tooltip: '斜体',
              onTap: () => _insertFormat('*', '*', placeholder: '斜体文字'),
            ),
            _ToolbarBtn(
              icon: Icons.format_strikethrough_rounded,
              tooltip: '删除线',
              onTap: () =>
                  _insertFormat('~~', '~~', placeholder: '删除文字'),
            ),
            const _ToolbarDivider(),
            _ToolbarBtn(
              icon: Icons.format_list_bulleted_rounded,
              tooltip: '无序列表',
              onTap: () => _insertLinePrefix('- '),
            ),
            _ToolbarBtn(
              icon: Icons.format_list_numbered_rounded,
              tooltip: '有序列表',
              onTap: () => _insertLinePrefix('1. '),
            ),
            _ToolbarBtn(
              icon: Icons.check_box_outline_blank_rounded,
              tooltip: '任务列表',
              onTap: () => _insertLinePrefix('- [ ] '),
            ),
            const _ToolbarDivider(),
            _ToolbarBtn(
              icon: Icons.code_rounded,
              tooltip: '行内代码',
              onTap: () => _insertFormat('`', '`', placeholder: 'code'),
            ),
            _ToolbarBtn(
              icon: Icons.integration_instructions_rounded,
              tooltip: '代码块',
              onTap: () => _insertAtCursor('```\n\n```'),
            ),
            _ToolbarBtn(
              icon: Icons.format_quote_rounded,
              tooltip: '引用',
              onTap: () => _insertLinePrefix('> '),
            ),
            const _ToolbarDivider(),
            _ToolbarBtn(
              icon: Icons.link_rounded,
              tooltip: '链接',
              onTap: () =>
                  _insertFormat('[', '](链接地址)', placeholder: '链接文字'),
            ),
            _ToolbarBtn(
              icon: Icons.horizontal_rule_rounded,
              tooltip: '分割线',
              onTap: () => _insertAtCursor('\n---\n'),
            ),
            _ToolbarBtn(
              icon: Icons.table_chart_outlined,
              tooltip: '表格',
              onTap: () => _insertAtCursor(
                '\n| 列1 | 列2 | 列3 |\n| --- | --- | --- |\n| 内容 | 内容 | 内容 |\n',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolbarBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _ToolbarBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Icon(icon, size: 20, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 20,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: AppColors.divider,
    );
  }
}
