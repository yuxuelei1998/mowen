import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:xml/xml.dart';
import 'package:flutter/foundation.dart';

/// 解析 .docx 和 .pptx 文件内容（均为 ZIP 格式）
class FileParserService {
  // ─── Word (.docx) ──────────────────────────────────────────────────────────

  /// 解析 .docx 文件，返回结构化段落列表
  static Future<List<DocxParagraph>> parseDocx(String filePath) async {
    return compute(_parseDocxIsolate, filePath);
  }

  static List<DocxParagraph> _parseDocxIsolate(String filePath) {
    try {
      final bytes = File(filePath).readAsBytesSync();
      final archive = ZipDecoder().decodeBytes(bytes);

      // 找到 word/document.xml
      final docXml = archive.findFile('word/document.xml');
      if (docXml == null) return [];

      final xmlContent = utf8.decode(docXml.content as List<int>);
      final document = XmlDocument.parse(xmlContent);

      final paragraphs = <DocxParagraph>[];

      // 找所有段落 <w:p>
      final paras = document.findAllElements('w:p');
      for (final para in paras) {
        final style = _getParaStyle(para);
        final runs = <DocxRun>[];

        for (final run in para.findAllElements('w:r')) {
          final text = run.findAllElements('w:t').map((e) => e.innerText).join();
          if (text.isEmpty) continue;

          final isBold = run.findAllElements('w:b').isNotEmpty;
          final isItalic = run.findAllElements('w:i').isNotEmpty;
          final isUnderline = run.findAllElements('w:u').isNotEmpty;

          String? fontSizeStr;
          final szEl = run.findAllElements('w:sz').firstOrNull;
          if (szEl != null) {
            fontSizeStr = szEl.getAttribute('w:val');
          }

          runs.add(DocxRun(
            text: text,
            bold: isBold,
            italic: isItalic,
            underline: isUnderline,
            fontSize: fontSizeStr != null
                ? (double.tryParse(fontSizeStr) ?? 24) / 2
                : null,
          ));
        }

        if (runs.isNotEmpty || style != null) {
          paragraphs.add(DocxParagraph(runs: runs, style: style ?? 'Normal'));
        }
      }

      return paragraphs;
    } catch (e) {
      return [
        DocxParagraph(
          runs: [DocxRun(text: '无法解析文件: $e')],
          style: 'Normal',
        )
      ];
    }
  }

  static String? _getParaStyle(XmlElement para) {
    final pPr = para.findElements('w:pPr').firstOrNull;
    if (pPr == null) return null;
    final pStyle = pPr.findElements('w:pStyle').firstOrNull;
    return pStyle?.getAttribute('w:val');
  }

  // ─── PPT (.pptx) ───────────────────────────────────────────────────────────

  /// 解析 .pptx 文件，返回幻灯片列表
  static Future<List<PptxSlide>> parsePptx(String filePath) async {
    return compute(_parsePptxIsolate, filePath);
  }

  static List<PptxSlide> _parsePptxIsolate(String filePath) {
    try {
      final bytes = File(filePath).readAsBytesSync();
      final archive = ZipDecoder().decodeBytes(bytes);

      // 找所有幻灯片 XML (ppt/slides/slideN.xml)
      final slideFiles = archive.files
          .where((f) =>
              f.name.startsWith('ppt/slides/slide') &&
              f.name.endsWith('.xml') &&
              !f.name.contains('slideLayout') &&
              !f.name.contains('slideMaster'))
          .toList();

      // 按编号排序
      slideFiles.sort((a, b) {
        final numA = _slideNumber(a.name);
        final numB = _slideNumber(b.name);
        return numA.compareTo(numB);
      });

      final slides = <PptxSlide>[];

      for (int i = 0; i < slideFiles.length; i++) {
        final xmlContent = utf8.decode(slideFiles[i].content as List<int>);
        final document = XmlDocument.parse(xmlContent);

        final textBoxes = <PptxTextBox>[];

        // 找所有文本框 <p:sp>
        for (final sp in document.findAllElements('p:sp')) {
          final texts = <String>[];
          bool isTitle = false;

          // 检查是否为标题占位符
          final ph = sp.findAllElements('p:ph').firstOrNull;
          if (ph != null) {
            final type = ph.getAttribute('type');
            isTitle = type == 'title' || type == 'ctrTitle';
          }

          // 提取文本段落
          for (final para in sp.findAllElements('a:p')) {
            final paraText = para
                .findAllElements('a:r')
                .map((r) => r.findAllElements('a:t').map((t) => t.innerText).join())
                .join();
            if (paraText.isNotEmpty) {
              texts.add(paraText);
            }
          }

          if (texts.isNotEmpty) {
            textBoxes.add(PptxTextBox(
              texts: texts,
              isTitle: isTitle,
            ));
          }
        }

        // 提取幻灯片备注
        String? notes;
        final notesFile = archive.findFile(
            'ppt/notesSlides/notesSlide${i + 1}.xml');
        if (notesFile != null) {
          try {
            final notesXml = utf8.decode(notesFile.content as List<int>);
            final notesDoc = XmlDocument.parse(notesXml);
            final noteText = notesDoc
                .findAllElements('a:t')
                .map((t) => t.innerText)
                .join(' ')
                .trim();
            if (noteText.isNotEmpty) notes = noteText;
          } catch (_) {}
        }

        slides.add(PptxSlide(
          index: i + 1,
          textBoxes: textBoxes,
          notes: notes,
        ));
      }

      return slides;
    } catch (e) {
      return [
        PptxSlide(
          index: 1,
          textBoxes: [
            PptxTextBox(texts: ['无法解析文件: $e'], isTitle: true)
          ],
        )
      ];
    }
  }

  static int _slideNumber(String name) {
    final match = RegExp(r'slide(\d+)\.xml').firstMatch(name);
    return match != null ? int.tryParse(match.group(1)!) ?? 0 : 0;
  }
}

// ─── 数据模型 ─────────────────────────────────────────────────────────────────

class DocxRun {
  final String text;
  final bool bold;
  final bool italic;
  final bool underline;
  final double? fontSize;

  const DocxRun({
    required this.text,
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.fontSize,
  });
}

class DocxParagraph {
  final List<DocxRun> runs;
  final String style;

  const DocxParagraph({required this.runs, required this.style});

  String get plainText => runs.map((r) => r.text).join();

  bool get isHeading => style.toLowerCase().startsWith('heading') ||
      style.toLowerCase().startsWith('标题');

  int get headingLevel {
    final match = RegExp(r'\d').firstMatch(style);
    return match != null ? int.parse(match.group(0)!) : 1;
  }
}

class PptxTextBox {
  final List<String> texts;
  final bool isTitle;

  const PptxTextBox({required this.texts, this.isTitle = false});

  String get plainText => texts.join('\n');
}

class PptxSlide {
  final int index;
  final List<PptxTextBox> textBoxes;
  final String? notes;

  const PptxSlide({
    required this.index,
    required this.textBoxes,
    this.notes,
  });

  String? get title {
    final titleBox = textBoxes.where((b) => b.isTitle).firstOrNull;
    return titleBox?.texts.firstOrNull;
  }

  List<PptxTextBox> get contentBoxes =>
      textBoxes.where((b) => !b.isTitle).toList();
}
