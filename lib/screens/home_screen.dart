import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:path_provider/path_provider.dart';
import '../services/recent_files_service.dart';
import '../models/file_item.dart';
import '../theme/app_theme.dart';
import '../widgets/file_card.dart';
import 'markdown_editor_screen.dart';
import 'word_viewer_screen.dart';
import 'ppt_viewer_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedFilter = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RecentFilesService>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: AppColors.primaryGradient,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.edit_note_rounded,
                              color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('墨文',
                                style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.5)),
                            Text('阅读 · 编辑 · 创作',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textTertiary,
                                    letterSpacing: 1)),
                          ],
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => _showSearch(context),
                          icon: const Icon(Icons.search_rounded),
                          style: IconButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.textPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildQuickActions(context),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('最近打开',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(label: '全部', selected: _selectedFilter == 0,
                              onSelected: () => setState(() => _selectedFilter = 0)),
                          const SizedBox(width: 8),
                          _FilterChip(label: 'Markdown', selected: _selectedFilter == 1,
                              color: AppColors.markdownColor,
                              onSelected: () => setState(() => _selectedFilter = 1)),
                          const SizedBox(width: 8),
                          _FilterChip(label: 'Word', selected: _selectedFilter == 2,
                              color: AppColors.wordColor,
                              onSelected: () => setState(() => _selectedFilter = 2)),
                          const SizedBox(width: 8),
                          _FilterChip(label: 'PPT', selected: _selectedFilter == 3,
                              color: AppColors.pptColor,
                              onSelected: () => setState(() => _selectedFilter = 3)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Consumer<RecentFilesService>(
              builder: (context, service, _) {
                final files = _filteredFiles(service);
                if (service.isLoading) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                    ),
                  );
                }
                if (files.isEmpty) {
                  return SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.folder_open_rounded,
                      title: '暂无文件',
                      subtitle: '点击下方按钮打开文件，\n或点击右下角新建 Markdown 文档',
                      action: ElevatedButton.icon(
                        onPressed: () => _pickFile(context),
                        icon: const Icon(Icons.folder_open_rounded, size: 18),
                        label: const Text('打开文件'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => FileCard(
                        file: files[index],
                        onTap: () => _openFile(context, files[index]),
                        onLongPress: () => _showFileOptions(context, files[index]),
                      ),
                      childCount: files.length,
                    ),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            heroTag: 'open',
            onPressed: () => _pickFile(context),
            backgroundColor: Colors.white,
            foregroundColor: AppColors.primary,
            elevation: 2,
            child: const Icon(Icons.folder_open_rounded),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'new',
            onPressed: () => _createNewMarkdown(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('新建文档'),
            elevation: 4,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        _QuickActionCard(icon: Icons.code_rounded, label: 'Markdown',
            color: AppColors.markdownColor,
            onTap: () => _pickFileByType(context, DocFileType.markdown)),
        const SizedBox(width: 12),
        _QuickActionCard(icon: Icons.description_rounded, label: 'Word',
            color: AppColors.wordColor,
            onTap: () => _pickFileByType(context, DocFileType.word)),
        const SizedBox(width: 12),
        _QuickActionCard(icon: Icons.slideshow_rounded, label: 'PPT',
            color: AppColors.pptColor,
            onTap: () => _pickFileByType(context, DocFileType.ppt)),
      ],
    );
  }

  List<FileItem> _filteredFiles(RecentFilesService service) {
    switch (_selectedFilter) {
      case 1: return service.markdownFiles;
      case 2: return service.wordFiles;
      case 3: return service.pptFiles;
      default: return service.recentFiles;
    }
  }

  Future<void> _pickFile(BuildContext context) async {
    final result = await fp.FilePicker.platform.pickFiles(
      type: fp.FileType.custom,
      allowedExtensions: ['md', 'markdown', 'docx', 'doc', 'pptx', 'ppt'],
    );
    if (result != null && result.files.single.path != null) {
      final file = RecentFilesService.fileFromPath(result.files.single.path!);
      if (context.mounted) _openFile(context, file);
    }
  }

  Future<void> _pickFileByType(BuildContext context, DocFileType targetType) async {
    List<String> exts;
    switch (targetType) {
      case DocFileType.markdown: exts = ['md', 'markdown']; break;
      case DocFileType.word:     exts = ['docx', 'doc'];    break;
      case DocFileType.ppt:      exts = ['pptx', 'ppt'];    break;
      default: exts = ['md', 'markdown', 'docx', 'doc', 'pptx', 'ppt'];
    }
    final result = await fp.FilePicker.platform.pickFiles(
      type: fp.FileType.custom,
      allowedExtensions: exts,
    );
    if (result != null && result.files.single.path != null) {
      final file = RecentFilesService.fileFromPath(result.files.single.path!);
      if (context.mounted) _openFile(context, file);
    }
  }

  Future<void> _createNewMarkdown(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => _NewFileDialog(),
    );
    if (name == null || name.isEmpty) return;
    final dir = await getApplicationDocumentsDirectory();
    final path = '${dir.path}/$name.md';
    final file = RecentFilesService.fileFromPath(path);
    if (context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => MarkdownEditorScreen(file: file, isNew: true)),
      );
      if (context.mounted) context.read<RecentFilesService>().load();
    }
  }

  void _openFile(BuildContext context, FileItem file) async {
    context.read<RecentFilesService>().addFile(file);
    Widget screen;
    switch (file.type) {
      case DocFileType.markdown: screen = MarkdownEditorScreen(file: file); break;
      case DocFileType.word:     screen = WordViewerScreen(file: file);     break;
      case DocFileType.ppt:      screen = PptViewerScreen(file: file);      break;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('不支持的文件类型')));
        return;
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  void _showFileOptions(BuildContext context, FileItem file) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FileOptionsSheet(
        file: file,
        onOpen: () { Navigator.pop(context); _openFile(context, file); },
        onRemove: () {
          Navigator.pop(context);
          context.read<RecentFilesService>().removeFile(file.path);
        },
      ),
    );
  }

  void _showSearch(BuildContext context) {
    showSearch(
      context: context,
      delegate: _FileSearchDelegate(
        files: context.read<RecentFilesService>().recentFiles,
        onFileTap: (file) => _openFile(context, file),
      ),
    );
  }
}

// ─── 辅助 Widgets ─────────────────────────────────────────────────────────────

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({required this.icon, required this.label,
      required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(fontSize: 12,
                  fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onSelected;

  const _FilterChip({required this.label, required this.selected,
      this.color, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? AppColors.primary;
    return GestureDetector(
      onTap: onSelected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? activeColor : AppColors.divider),
          boxShadow: selected ? [BoxShadow(color: activeColor.withOpacity(0.3),
              blurRadius: 8, offset: const Offset(0, 3))] : [],
        ),
        child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary)),
      ),
    );
  }
}

class _FileOptionsSheet extends StatelessWidget {
  final FileItem file;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  const _FileOptionsSheet({required this.file, required this.onOpen, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(width: 52, height: 52,
                decoration: BoxDecoration(color: file.type.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14)),
                child: Icon(file.type.icon, color: file.type.color, size: 28)),
              const SizedBox(width: 14),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(file.name, style: const TextStyle(fontSize: 15,
                      fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('${file.displaySize} · ${file.type.typeName}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ],
              )),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.open_in_new_rounded, color: AppColors.primary),
            title: const Text('打开文件'),
            onTap: onOpen,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded, color: AppColors.accent),
            title: const Text('从最近记录中移除',
                style: TextStyle(color: AppColors.accent)),
            onTap: onRemove,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ],
      ),
    );
  }
}

class _NewFileDialog extends StatefulWidget {
  @override
  State<_NewFileDialog> createState() => _NewFileDialogState();
}

class _NewFileDialogState extends State<_NewFileDialog> {
  final _controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('新建 Markdown 文档'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: '输入文件名',
            prefixIcon: Icon(Icons.description_outlined)),
        onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('取消')),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          child: const Text('创建'),
        ),
      ],
    );
  }

  @override
  void dispose() { _controller.dispose(); super.dispose(); }
}

class _FileSearchDelegate extends SearchDelegate<FileItem?> {
  final List<FileItem> files;
  final void Function(FileItem) onFileTap;

  _FileSearchDelegate({required this.files, required this.onFileTap});

  @override
  String get searchFieldLabel => '搜索文件名...';

  @override
  List<Widget> buildActions(BuildContext context) => [
    IconButton(icon: const Icon(Icons.clear_rounded), onPressed: () => query = ''),
  ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    icon: const Icon(Icons.arrow_back_rounded),
    onPressed: () => close(context, null),
  );

  @override
  Widget buildResults(BuildContext context) => _buildList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    final results = query.isEmpty
        ? files
        : files.where((f) => f.name.toLowerCase().contains(query.toLowerCase())).toList();

    if (results.isEmpty) {
      return const Center(child: Text('没有匹配的文件'));
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: results.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 70),
      itemBuilder: (_, index) => FileListTile(
        file: results[index],
        onTap: () {
          close(context, results[index]);
          onFileTap(results[index]);
        },
      ),
    );
  }
}
