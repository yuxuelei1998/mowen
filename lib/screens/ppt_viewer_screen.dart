import 'package:flutter/material.dart';
import '../models/file_item.dart';
import '../services/file_parser_service.dart';
import '../theme/app_theme.dart';

class PptViewerScreen extends StatefulWidget {
  final FileItem file;

  const PptViewerScreen({super.key, required this.file});

  @override
  State<PptViewerScreen> createState() => _PptViewerScreenState();
}

class _PptViewerScreenState extends State<PptViewerScreen> {
  List<PptxSlide>? _slides;
  bool _isLoading = true;
  String? _error;
  int _currentSlide = 0;
  late PageController _pageController;
  bool _showThumbnails = true;
  bool _showNotes = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _loadFile();
  }

  Future<void> _loadFile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final slides = await FileParserService.parsePptx(widget.file.path);
      setState(() {
        _slides = slides;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _goToSlide(int index) {
    setState(() => _currentSlide = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final slides = _slides ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFF1A1B2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1B2E),
        foregroundColor: Colors.white,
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
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            if (slides.isNotEmpty)
              Text(
                '第 ${_currentSlide + 1} 页 / 共 ${slides.length} 页',
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white54,
                  fontWeight: FontWeight.w400,
                ),
              ),
          ],
        ),
        actions: [
          // 缩略图切换
          IconButton(
            icon: Icon(
              Icons.view_sidebar_rounded,
              size: 20,
              color: _showThumbnails ? AppColors.pptColor : Colors.white54,
            ),
            onPressed: () => setState(() => _showThumbnails = !_showThumbnails),
          ),
          // 备注切换
          if (slides.isNotEmpty &&
              slides[_currentSlide].notes != null)
            IconButton(
              icon: Icon(
                Icons.speaker_notes_rounded,
                size: 20,
                color: _showNotes ? AppColors.pptColor : Colors.white54,
              ),
              onPressed: () => setState(() => _showNotes = !_showNotes),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.pptColor),
                  SizedBox(height: 16),
                  Text('正在解析演示文稿...',
                      style: TextStyle(color: Colors.white54)),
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
                          '解析失败',
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          style: const TextStyle(
                              fontSize: 13, color: Colors.white54),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        OutlinedButton(
                          onPressed: _loadFile,
                          style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white),
                          child: const Text('重试'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          // 左侧缩略图
                          if (_showThumbnails)
                            _ThumbnailPanel(
                              slides: slides,
                              currentIndex: _currentSlide,
                              onTap: _goToSlide,
                            ),
                          // 主要幻灯片区域
                          Expanded(
                            child: Column(
                              children: [
                                Expanded(
                                  child: PageView.builder(
                                    controller: _pageController,
                                    itemCount: slides.length,
                                    onPageChanged: (i) =>
                                        setState(() => _currentSlide = i),
                                    itemBuilder: (_, i) => _SlideView(
                                      slide: slides[i],
                                      isActive: i == _currentSlide,
                                    ),
                                  ),
                                ),
                                // 备注栏
                                if (_showNotes &&
                                    slides[_currentSlide].notes != null)
                                  _NotesPanel(
                                      notes: slides[_currentSlide].notes!),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 底部导航条
                    _BottomNav(
                      current: _currentSlide,
                      total: slides.length,
                      onPrev: _currentSlide > 0
                          ? () => _goToSlide(_currentSlide - 1)
                          : null,
                      onNext: _currentSlide < slides.length - 1
                          ? () => _goToSlide(_currentSlide + 1)
                          : null,
                    ),
                  ],
                ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}

// ─── 幻灯片渲染 ───────────────────────────────────────────────────────────────

class _SlideView extends StatelessWidget {
  final PptxSlide slide;
  final bool isActive;

  const _SlideView({required this.slide, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: isActive
                    ? AppColors.pptColor.withOpacity(0.3)
                    : Colors.black.withOpacity(0.3),
                blurRadius: isActive ? 24 : 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                // 背景装饰
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    width: 120,
                    height: 8,
                    color: AppColors.pptColor,
                  ),
                ),
                // 幻灯片内容
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 标题
                      if (slide.title != null)
                        Text(
                          slide.title!,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (slide.title != null &&
                          slide.contentBoxes.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.symmetric(vertical: 12),
                          height: 2,
                          width: 48,
                          decoration: BoxDecoration(
                            color: AppColors.pptColor,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      // 内容
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: slide.contentBoxes.map((box) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: box.texts.map((line) {
                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            margin: const EdgeInsets.only(
                                                top: 8, right: 8),
                                            width: 4,
                                            height: 4,
                                            decoration: BoxDecoration(
                                              color: AppColors.pptColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              line,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: AppColors.textPrimary,
                                                height: 1.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      // 页码
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Text(
                          '${slide.index}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── 缩略图面板 ───────────────────────────────────────────────────────────────

class _ThumbnailPanel extends StatelessWidget {
  final List<PptxSlide> slides;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _ThumbnailPanel({
    required this.slides,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      color: const Color(0xFF13141F),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: slides.length,
        itemBuilder: (_, i) {
          final isSelected = i == currentIndex;
          return GestureDetector(
            onTap: () => onTap(i),
            child: Container(
              margin:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.pptColor.withOpacity(0.2)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected
                      ? AppColors.pptColor
                      : Colors.white12,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  // 幻灯片预览（简化版）
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (slides[i].title != null)
                            Text(
                              slides[i].title!,
                              style: const TextStyle(
                                fontSize: 5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ...slides[i]
                              .contentBoxes
                              .take(3)
                              .expand((b) => b.texts.take(2))
                              .map((t) => Padding(
                                    padding: const EdgeInsets.only(top: 1),
                                    child: Text(
                                      t,
                                      style: const TextStyle(
                                        fontSize: 4,
                                        color: AppColors.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  )),
                        ],
                      ),
                    ),
                  ),
                  // 页码
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 10,
                        color: isSelected
                            ? AppColors.pptColor
                            : Colors.white38,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── 备注面板 ────────────────────────────────────────────────────────────────

class _NotesPanel extends StatelessWidget {
  final String notes;

  const _NotesPanel({required this.notes});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 100,
      decoration: const BoxDecoration(
        color: Color(0xFF252638),
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '演讲备注',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white38,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: SingleChildScrollView(
              child: Text(
                notes,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white70,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 底部导航 ────────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int current;
  final int total;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  const _BottomNav({
    required this.current,
    required this.total,
    this.onPrev,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      color: const Color(0xFF13141F),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrev,
            icon: const Icon(Icons.arrow_back_ios_rounded, size: 18),
            color: onPrev != null ? Colors.white : Colors.white24,
          ),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6),
                activeTrackColor: AppColors.pptColor,
                inactiveTrackColor: Colors.white12,
                thumbColor: AppColors.pptColor,
                overlayShape: SliderComponentShape.noOverlay,
              ),
              child: Slider(
                value: current.toDouble(),
                min: 0,
                max: (total - 1).toDouble(),
                divisions: total > 1 ? total - 1 : 1,
                onChanged: total > 1
                    ? (v) {
                        // 用context拿到父state并调用_goToSlide
                      }
                    : null,
              ),
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
            color: onNext != null ? Colors.white : Colors.white24,
          ),
        ],
      ),
    );
  }
}
