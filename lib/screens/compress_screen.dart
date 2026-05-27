import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../compress/compressor.dart';
import '../l10n.dart';
import '../widgets/credits_bar.dart';

class CompressScreen extends StatefulWidget {
  final CompressType type;
  const CompressScreen({super.key, required this.type});

  @override
  State<CompressScreen> createState() => _CompressScreenState();
}

class _CompressScreenState extends State<CompressScreen> {
  String? _inputPath;
  int _originalSize = 0;
  CompressLevel _level = CompressLevel.medium;
  bool _busy = false;
  double _progress = 0;
  CompressResult? _result;
  String? _error;

  String _t(String lang, String key) => L10n.t(lang, key);

  String get _typeTitleKey => switch (widget.type) {
        CompressType.video => 'video',
        CompressType.image => 'image',
        CompressType.pdf => 'pdf',
      };

  IconData get _typeIcon => switch (widget.type) {
        CompressType.video => Icons.movie_outlined,
        CompressType.image => Icons.image_outlined,
        CompressType.pdf => Icons.picture_as_pdf_outlined,
      };

  Color get _accent => switch (widget.type) {
        CompressType.video => const Color(0xFF3949AB),
        CompressType.image => const Color(0xFF2E7D32),
        CompressType.pdf => const Color(0xFFC62828),
      };

  String _fmtSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    var size = bytes.toDouble();
    var i = 0;
    while (size >= 1024 && i < units.length - 1) {
      size /= 1024;
      i++;
    }
    return '${size.toStringAsFixed(size < 10 && i > 0 ? 1 : 0)} ${units[i]}';
  }

  Future<void> _pick() async {
    final res = await switch (widget.type) {
      CompressType.video =>
        FilePicker.platform.pickFiles(type: FileType.video),
      CompressType.image =>
        FilePicker.platform.pickFiles(type: FileType.image),
      CompressType.pdf => FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['pdf'],
        ),
    };
    final path = res?.files.single.path;
    if (path == null) return;
    setState(() {
      _inputPath = path;
      _originalSize = File(path).lengthSync();
      _result = null;
      _error = null;
      _progress = 0;
    });
  }

  Future<void> _compress() async {
    final input = _inputPath;
    if (input == null || _busy) return;
    setState(() {
      _busy = true;
      _progress = 0;
      _error = null;
      _result = null;
    });
    try {
      final result = await Compressor.run(
        type: widget.type,
        inputPath: input,
        level: _level,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    final path = _result?.outputPath;
    if (path == null) return;
    await Share.shareXFiles(
      [XFile(path)],
      text: 'Compressed with Compress No Ads',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLang,
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(title: Text(_t(lang, _typeTitleKey))),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _fileCard(lang),
                      const SizedBox(height: 20),
                      Text(_t(lang, 'quality'),
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      _levelSelector(lang),
                      const SizedBox(height: 24),
                      if (_busy)
                        _progressBlock(lang)
                      else if (_result != null)
                        _resultBlock(lang)
                      else if (_error != null)
                        _errorBlock(lang)
                      else
                        FilledButton.icon(
                          onPressed: _inputPath == null ? null : _compress,
                          icon: const Icon(Icons.compress),
                          label: Text(_t(lang, 'compress')),
                        ),
                    ],
                  ),
                ),
              ),
              CreditsBar(lang: lang),
            ],
          ),
        );
      },
    );
  }

  Widget _fileCard(String lang) {
    final cs = Theme.of(context).colorScheme;
    final hasFile = _inputPath != null;
    return Card(
      elevation: 0,
      color: cs.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: _accent.withOpacity(0.14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                hasFile ? Icons.check_circle_outline : _typeIcon,
                size: 34,
                color: _accent,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              hasFile
                  ? '${_inputPath!.split('/').last}\n${_fmtSize(_originalSize)}'
                  : _t(lang, 'noFileHint'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.folder_open),
              label: Text(
                  hasFile ? _t(lang, 'changeFile') : _t(lang, 'pickFile')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _levelSelector(String lang) {
    return SegmentedButton<CompressLevel>(
      segments: [
        ButtonSegment(value: CompressLevel.low, label: Text(_t(lang, 'low'))),
        ButtonSegment(
            value: CompressLevel.medium, label: Text(_t(lang, 'medium'))),
        ButtonSegment(
            value: CompressLevel.high, label: Text(_t(lang, 'high'))),
      ],
      selected: {_level},
      onSelectionChanged:
          _busy ? null : (s) => setState(() => _level = s.first),
    );
  }

  Widget _progressBlock(String lang) {
    final determinate = widget.type == CompressType.video && _progress > 0;
    final pct = (_progress * 100).clamp(0, 100).toStringAsFixed(0);
    return Column(
      children: [
        Text(determinate
            ? '${_t(lang, 'compressing')} $pct%'
            : _t(lang, 'compressing')),
        const SizedBox(height: 12),
        LinearProgressIndicator(value: determinate ? _progress : null),
      ],
    );
  }

  Widget _resultBlock(String lang) {
    final res = _result!;
    final reduction = res.originalSize > 0
        ? (100 - (res.compressedSize / res.originalSize * 100)).clamp(0, 100)
        : 0.0;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: cs.primaryContainer,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(_t(lang, 'doneTitle'),
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                _row(_t(lang, 'original'), _fmtSize(res.originalSize)),
                _row(_t(lang, 'compressed'), _fmtSize(res.compressedSize)),
                const Divider(),
                _row(_t(lang, 'saved'),
                    '${reduction.toStringAsFixed(0)}%',
                    highlight: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _share,
          icon: const Icon(Icons.ios_share),
          label: Text(_t(lang, 'share')),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => setState(() {
            _result = null;
            _inputPath = null;
          }),
          child: Text(_t(lang, 'changeFile')),
        ),
      ],
    );
  }

  Widget _errorBlock(String lang) {
    return Column(
      children: [
        Icon(Icons.error_outline,
            color: Theme.of(context).colorScheme.error, size: 48),
        const SizedBox(height: 8),
        Text(_t(lang, 'errorTitle'),
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(_error ?? '', textAlign: TextAlign.center),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: _compress, child: Text(_t(lang, 'tryAgain'))),
      ],
    );
  }

  Widget _row(String label, String value, {bool highlight = false}) {
    final style = highlight
        ? Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyLarge;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)],
      ),
    );
  }
}
