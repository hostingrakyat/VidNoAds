import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_compress/video_compress.dart';

import '../l10n.dart';
import '../widgets/credits_bar.dart';

enum _Quality { low, medium, high }

extension on _Quality {
  VideoQuality get native => switch (this) {
        _Quality.low => VideoQuality.LowQuality,
        _Quality.medium => VideoQuality.MediumQuality,
        _Quality.high => VideoQuality.HighestQuality,
      };
}

class HomeScreen extends StatefulWidget {
  final String lang;
  const HomeScreen({super.key, required this.lang});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _inputPath;
  int _originalSize = 0;
  _Quality _quality = _Quality.medium;
  bool _busy = false;
  double _progress = 0;
  MediaInfo? _result;
  String? _error;

  String _tr(String key) => L10n.t(widget.lang, key);

  @override
  void dispose() {
    VideoCompress.dispose();
    super.dispose();
  }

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
    final res = await FilePicker.platform.pickFiles(type: FileType.video);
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

    final sub = VideoCompress.compressProgress$.subscribe((p) {
      if (mounted) setState(() => _progress = p);
    });

    try {
      final info = await VideoCompress.compressVideo(
        input,
        quality: _quality.native,
        deleteOrigin: false,
        includeAudio: true,
      );
      if (!mounted) return;
      if (info == null || info.path == null) {
        setState(() => _error = _tr('errorTitle'));
      } else {
        setState(() => _result = info);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      sub.unsubscribe();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    final path = _result?.path;
    if (path == null) return;
    await Share.shareXFiles([XFile(path)], text: 'Compressed with Vid No Ads');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_tr('appTitle'))),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _videoCard(),
                  const SizedBox(height: 20),
                  Text(_tr('quality'),
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  _qualitySelector(),
                  const SizedBox(height: 24),
                  if (_busy)
                    _progressBlock()
                  else if (_result != null)
                    _resultBlock()
                  else if (_error != null)
                    _errorBlock()
                  else
                    FilledButton.icon(
                      onPressed: _inputPath == null ? null : _compress,
                      icon: const Icon(Icons.compress),
                      label: Text(_tr('compress')),
                    ),
                ],
              ),
            ),
          ),
          CreditsBar(lang: widget.lang),
        ],
      ),
    );
  }

  Widget _videoCard() {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: cs.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              _inputPath == null
                  ? Icons.video_library_outlined
                  : Icons.check_circle_outline,
              size: 56,
              color: cs.primary,
            ),
            const SizedBox(height: 12),
            Text(
              _inputPath == null
                  ? _tr('noVideoHint')
                  : '${_inputPath!.split('/').last}\n${_fmtSize(_originalSize)}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.folder_open),
              label: Text(
                  _inputPath == null ? _tr('pickVideo') : _tr('changeVideo')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _qualitySelector() {
    return SegmentedButton<_Quality>(
      segments: [
        ButtonSegment(value: _Quality.low, label: Text(_tr('low'))),
        ButtonSegment(value: _Quality.medium, label: Text(_tr('medium'))),
        ButtonSegment(value: _Quality.high, label: Text(_tr('high'))),
      ],
      selected: {_quality},
      onSelectionChanged: _busy
          ? null
          : (s) => setState(() => _quality = s.first),
    );
  }

  Widget _progressBlock() {
    final pct = (_progress).clamp(0, 100).toStringAsFixed(0);
    return Column(
      children: [
        Text('${_tr('compressing')} $pct%'),
        const SizedBox(height: 12),
        LinearProgressIndicator(
          value: _progress > 0 ? _progress / 100 : null,
        ),
      ],
    );
  }

  Widget _resultBlock() {
    final newSize = _result!.filesize ?? 0;
    final reduction = _originalSize > 0
        ? (100 - (newSize / _originalSize * 100)).clamp(0, 100)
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
                Text(_tr('doneTitle'),
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                _sizeRow(_tr('original'), _fmtSize(_originalSize)),
                _sizeRow(_tr('compressed'), _fmtSize(newSize)),
                const Divider(),
                _sizeRow(
                  _tr('saved'),
                  '${reduction.toStringAsFixed(0)}%',
                  highlight: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _share,
          icon: const Icon(Icons.ios_share),
          label: Text(_tr('share')),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => setState(() {
            _result = null;
            _inputPath = null;
          }),
          child: Text(_tr('changeVideo')),
        ),
      ],
    );
  }

  Widget _errorBlock() {
    return Column(
      children: [
        Icon(Icons.error_outline,
            color: Theme.of(context).colorScheme.error, size: 48),
        const SizedBox(height: 8),
        Text(_tr('errorTitle'),
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(_error ?? '', textAlign: TextAlign.center),
        const SizedBox(height: 16),
        FilledButton(onPressed: _compress, child: Text(_tr('tryAgain'))),
      ],
    );
  }

  Widget _sizeRow(String label, String value, {bool highlight = false}) {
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
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
