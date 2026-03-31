import 'package:flutter/material.dart';
import '../models/file_item.dart';
import '../services/file_parser_service.dart';
import '../theme/app_theme.dart';

class WordViewerScreen extends StatefulWidget {
  final FileItem file;

  const WordViewerScreen({super.key, required this.file});

  @override
  State<WordViewerScreen> createState() => _WordViewerScreenState();
}

class _WordViewerScreenState extends State<WordViewerScreen> {
  List<DocxParagraph>? _paragraphs;
  bool _isLoading = true;
  String? _error;
  double _fontSize = 15.0;
  bool _showOutline = false;

  @override
  void initState() {
    super.initState();
    _loadFile();
  }

  Future<void> _loadFile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final paragraphs = await FileParserService.parseDocx(widget.file.path);
      setState(() {
        _paragraphs = paragraphs;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<DocxParagraph> get _headings =>
      _paragraphs?.where((p) => p.isHeading).toList() ?? [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.file.nameWithoutExtension,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Word 文档 · ${widget.file.displaySize}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textTertiary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          // 字体大小
          IconButton(
            icon: const Icon(Icons.text_fields_rounded, size: 20),
            onPressed: _showFontSizeSheet,
          ),
          // 大纲
          if (_headings.isNotEmpty)
            IconButton(
              icon: Icon(
                Icons.format_list_bulleted_rounded,
                size: 20,
                color: _showOutline ? AppColors.primary : null,
              ),
              onPressed: () => setState(() => _showOutline = !_showOutline),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.wordColor),
                  SizedBox(height: 16),
                  Text('正在解析文档...', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: AppColors.accent, size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          '文档解析失败',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        OutlinedButton(
                          onPressed: _loadFile,
                          child: const Text('重试'),
                        ),
                      ],
                    ),
                  ),
                )
              : Row(
                  children: [
                    // 大纲侧边栏
                    if (_showOutline)
                      _OutlinePanel(
                        headings: _headings,
                        onTap: (_) {}, // TODO: 跳转到对应位置
                      ),
                    // 主体内容
                    Expanded(
                      child: _buildContent(),
                    ),
                  ],
                ),
    );
  }

  Widget _buildContent() {
    final paragraphs = _paragraphs ?? [];

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: 1,
      itemBuilder: (_, __) => _DocPage(
        paragraphs: paragraphs,
        fontSize: _fontSize,
      ),
    );
  }

  void _showFontSizeSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                '字体大小',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Text('A', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Slider(
                      value: _fontSize,
                      min: 12,
                      max: 22,
                      divisions: 10,
                      activeColor: AppColors.wordColor,
                      onChanged: (v) {
                        setSheetState(() {});
                        setState(() => _fontSize = v);
                      },
                    ),
                  ),
                  const Text('A', style: TextStyle(fontSize: 22)),
                ],
              ),
              Text(
                '${_fontSize.toInt()}px',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── 文档页面渲染 ─────────────────────────────────────────────────────────────

class _DocPage extends StatelessWidget {
  final List<DocxParagraph> paragraphs;
  final double fontSize;

  const _DocPage({required this.paragraphs, required this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: paragraphs.map((p) => _buildParagraph(p)).toList(),
        ),
      ),
    );
  }

  Widget _buildParagraph(DocxParagraph para) {
    if (para.runs.isEmpty && !para.isHeading) {
      return const SizedBox(height: 8);
    }

    final style = _styleForPara(para);

    return Padding(
      padding: _paddingForPara(para),
      child: RichText(
        text: TextSpan(
          children: para.runs.map((run) => _buildRun(run, style)).toList(),
          style: style,
        ),
      ),
    );
  }

  TextSpan _buildRun(DocxRun run, TextStyle baseStyle) {
    return TextSpan(
      text: run.text,
      style: baseStyle.copyWith(
        fontWeight: run.bold ? FontWeight.w700 : null,
        fontStyle: run.italic ? FontStyle.italic : null,
        decoration: run.underline ? TextDecoration.underline : null,
        fontSize: run.fontSize ?? baseStyle.fontSize,
      ),
    );
  }

  TextStyle _styleForPara(DocxParagraph para) {
    if (para.isHeading) {
      final level = para.headingLevel;
      final sizes = [26.0, 22.0, 18.0, 16.0, 14.0, 13.0];
      final size = level <= sizes.length ? sizes[level - 1] : fontSize;
      return TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        height: 1.4,
      );
    }
    return TextStyle(
      fontSize: fontSize,
      color: AppColors.textPrimary,
      height: 1.7,
    );
  }

  EdgeInsets _paddingForPara(DocxParagraph para) {
    if (para.isHeading) {
      return EdgeInsets.only(
        top: para.headingLevel == 1 ? 20 : 14,
        bottom: 6,
      );
    }
    return const EdgeInsets.only(bottom: 6);
  }
}

// ─── 大纲面板 ────────────────────────────────────────────────────────────────

class _OutlinePanel extends StatelessWidget {
  final List<DocxParagraph> headings;
  final ValueChanged<DocxParagraph> onTap;

  const _OutlinePanel({required this.headings, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: AppColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              '文档大纲',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: headings.length,
              itemBuilder: (_, i) {
                final h = headings[i];
                final indent = (h.headingLevel - 1) * 12.0;
                return InkWell(
                  onTap: () => onTap(h),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        16 + indent, 8, 16, 8),
                    child: Text(
                      h.plainText,
                      style: TextStyle(
                        fontSize: 13 - (h.headingLevel - 1) * 0.5,
                        fontWeight: h.headingLevel == 1
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
