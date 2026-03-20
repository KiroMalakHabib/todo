import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';

// ── Type detection ─────────────────────────────────────────────────────────────

enum AttachmentKind { image, pdf, audio, other }

AttachmentKind attachmentKindFrom(String mimetype) {
  if (mimetype.startsWith('image/')) return AttachmentKind.image;
  if (mimetype == 'application/pdf') return AttachmentKind.pdf;
  if (mimetype.startsWith('audio/')) return AttachmentKind.audio;
  return AttachmentKind.other;
}

IconData attachmentIconFor(AttachmentKind kind) => switch (kind) {
      AttachmentKind.image => Icons.image_outlined,
      AttachmentKind.pdf => Icons.picture_as_pdf_outlined,
      AttachmentKind.audio => Icons.audiotrack_outlined,
      AttachmentKind.other => Icons.insert_drive_file_outlined,
    };

// ── Entry point ────────────────────────────────────────────────────────────────

/// Fetches the signed URL and opens the appropriate viewer.
/// Returns an error string on failure, null on success.
Future<String?> openAttachment(
  BuildContext context, {
  required Dio dio,
  required String signedUrl,
  required String mimetype,
  required String filename,
}) async {
  try {
    final kind = attachmentKindFrom(mimetype);
    if (!context.mounted) return null;

    switch (kind) {
      case AttachmentKind.image:
        await _openImageViewer(context, signedUrl, filename);
      case AttachmentKind.pdf:
        await _openPdfViewer(context, dio, signedUrl, filename);
      case AttachmentKind.audio:
        await _openAudioPlayer(context, signedUrl, filename);
      case AttachmentKind.other:
        return 'Cannot preview this file type';
    }
    return null;
  } catch (e) {
    return e.toString();
  }
}

// ── Image viewer ───────────────────────────────────────────────────────────────

Future<void> _openImageViewer(
    BuildContext context, String url, String filename) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ImageViewerDialog(url: url, filename: filename),
  );
}

class _ImageViewerDialog extends StatelessWidget {
  final String url;
  final String filename;
  const _ImageViewerDialog({required this.url, required this.filename});

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              child: Image.network(
                url,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : const Center(child: CircularProgressIndicator()),
                errorBuilder: (_, __, ___) => const Icon(
                    Icons.broken_image,
                    color: Colors.white54,
                    size: 64),
              ),
            ),
          ),
          SafeArea(
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Text(
                    filename,
                    style: const TextStyle(color: Colors.white70),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── PDF viewer ─────────────────────────────────────────────────────────────────

Future<void> _openPdfViewer(
    BuildContext context, Dio dio, String url, String filename) async {
  // Download to a temp file — flutter_pdfview needs a local path
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$filename');

  if (!file.existsSync()) {
    // Use a plain Dio with no interceptors — presigned URLs already contain
    // all auth in query params; adding an Authorization header breaks the
    // S3 signature and MinIO responds 400.
    final plainDio = Dio();
    await plainDio.download(url, file.path,
        options: Options(responseType: ResponseType.bytes));
  }

  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => _PdfViewerScreen(path: file.path, filename: filename),
    ),
  );
}

class _PdfViewerScreen extends StatefulWidget {
  final String path;
  final String filename;
  const _PdfViewerScreen({required this.path, required this.filename});

  @override
  State<_PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<_PdfViewerScreen> {
  int _currentPage = 1;
  int _totalPages = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.filename, overflow: TextOverflow.ellipsis),
        actions: [
          if (_totalPages > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Text('$_currentPage / $_totalPages',
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
            ),
        ],
      ),
      body: PDFView(
        filePath: widget.path,
        enableSwipe: true,
        swipeHorizontal: true,
        autoSpacing: true,
        pageFling: true,
        onRender: (pages) =>
            setState(() => _totalPages = pages ?? 0),
        onPageChanged: (page, _) =>
            setState(() => _currentPage = (page ?? 0) + 1),
      ),
    );
  }
}

// ── Audio player ───────────────────────────────────────────────────────────────

Future<void> _openAudioPlayer(
    BuildContext context, String url, String filename) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AudioPlayerDialog(url: url, filename: filename),
  );
}

class _AudioPlayerDialog extends StatefulWidget {
  final String url;
  final String filename;
  const _AudioPlayerDialog({required this.url, required this.filename});

  @override
  State<_AudioPlayerDialog> createState() => _AudioPlayerDialogState();
}

class _AudioPlayerDialogState extends State<_AudioPlayerDialog> {
  late final AudioPlayer _player;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _init();
  }

  Future<void> _init() async {
    try {
      await _player.setUrl(widget.url);
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.toString(); });
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration? d) {
    if (d == null) return '0:00';
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(children: [
        const Icon(Icons.audiotrack),
        const SizedBox(width: 8),
        Expanded(
          child: Text(widget.filename, overflow: TextOverflow.ellipsis),
        ),
      ]),
      content: _loading
          ? const SizedBox(
              height: 80, child: Center(child: CircularProgressIndicator()))
          : _error != null
              ? Text('Error: $_error')
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  StreamBuilder<Duration>(
                    stream: _player.positionStream,
                    builder: (_, posSnap) {
                      return StreamBuilder<Duration?>(
                        stream: _player.durationStream,
                        builder: (_, durSnap) {
                          final pos = posSnap.data ?? Duration.zero;
                          final dur = durSnap.data ?? Duration.zero;
                          return Column(children: [
                            Slider(
                              value: dur.inMilliseconds == 0
                                  ? 0
                                  : (pos.inMilliseconds /
                                          dur.inMilliseconds)
                                      .clamp(0.0, 1.0),
                              onChanged: (v) => _player.seek(Duration(
                                  milliseconds:
                                      (v * dur.inMilliseconds).round())),
                            ),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(_fmt(pos),
                                    style: const TextStyle(fontSize: 12)),
                                Text(_fmt(dur),
                                    style: const TextStyle(fontSize: 12)),
                              ],
                            ),
                          ]);
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<PlayerState>(
                    stream: _player.playerStateStream,
                    builder: (_, snap) {
                      final state = snap.data;
                      final playing = state?.playing ?? false;
                      final ps = state?.processingState;
                      if (ps == ProcessingState.loading ||
                          ps == ProcessingState.buffering) {
                        return const SizedBox(
                            width: 56,
                            height: 56,
                            child: CircularProgressIndicator());
                      }
                      return IconButton(
                        iconSize: 56,
                        icon: Icon(ps == ProcessingState.completed
                            ? Icons.replay
                            : playing
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_filled),
                        onPressed: () {
                          if (ps == ProcessingState.completed) {
                            _player
                              ..seek(Duration.zero)
                              ..play();
                          } else if (playing) {
                            _player.pause();
                          } else {
                            _player.play();
                          }
                        },
                      );
                    },
                  ),
                ]),
      actions: [
        TextButton(
          onPressed: () {
            _player.stop();
            Navigator.pop(context);
          },
          child: const Text('Close'),
        ),
      ],
    );
  }
}
