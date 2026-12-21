import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../services/tanggal.dart';
import '../services/video_service.dart';

String _tanggalVideo(VideoYoutube v) {
  final t = v.tanggalDate;
  if (t == null) {
    return '';
  }
  return '${t.day} ${namaBulanMasehi[t.month - 1]} ${t.year}';
}

/// Daftar video dari channel YouTube Ansor Kunir.
class VideoPage extends StatefulWidget {
  const VideoPage({super.key});

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  List<VideoYoutube>? _daftar;
  bool _memuat = false;
  bool _gagal = false;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    final cache = await VideoService.muatCache();
    if (!mounted) return;
    if (cache.isNotEmpty) {
      setState(() => _daftar = cache);
    }
    await _segarkan();
  }

  Future<void> _segarkan() async {
    if (_memuat) return;
    setState(() {
      _memuat = true;
      _gagal = false;
    });
    final baru = await VideoService.segarkan();
    if (!mounted) return;
    setState(() {
      _memuat = false;
      if (baru != null) {
        _daftar = baru;
      } else if (_daftar == null) {
        _gagal = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Video'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _memuat ? null : _segarkan,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isi(context),
    );
  }

  Widget _isi(BuildContext context) {
    final daftar = _daftar;
    if (daftar == null) {
      if (_gagal) {
        return _pesan(
          'Video belum bisa dimuat. Periksa koneksi internet, lalu tekan '
          'tombol muat ulang.',
        );
      }
      return const Center(child: CircularProgressIndicator());
    }
    if (daftar.isEmpty) {
      return _pesan(
        'Belum ada video. Isi "channel_id" atau daftar "video" di file '
        'video.json.',
      );
    }
    return RefreshIndicator(
      onRefresh: _segarkan,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: daftar.length + (_memuat ? 1 : 0),
        itemBuilder: (context, i) {
          if (i >= daftar.length) {
            return const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _KartuVideo(video: daftar[i]);
        },
      ),
    );
  }

  Widget _pesan(String teks) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(teks, textAlign: TextAlign.center),
      ),
    );
  }
}

class _KartuVideo extends StatelessWidget {
  final VideoYoutube video;

  const _KartuVideo({required this.video});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tanggal = _tanggalVideo(video);

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => VideoPlayerPage(video: video)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    video.gambarKecil,
                    fit: BoxFit.cover,
                    errorBuilder: (context, galat, jejak) => Container(
                      color: tema.colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.ondemand_video, size: 48),
                    ),
                  ),
                  const Center(
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: Color(0xB3000000),
                      child: Icon(
                        Icons.play_arrow,
                        size: 36,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.judul,
                    style: tema.textTheme.titleSmall,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (tanggal.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(tanggal, style: tema.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Memutar satu video langsung di dalam aplikasi.
class VideoPlayerPage extends StatefulWidget {
  final VideoYoutube video;

  const VideoPlayerPage({super.key, required this.video});

  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  late final YoutubePlayerController _pengendali;

  @override
  void initState() {
    super.initState();
    _pengendali = YoutubePlayerController.fromVideoId(
      videoId: widget.video.id,
      autoPlay: true,
      params: YoutubePlayerParams(showFullscreenButton: true),
    );
  }

  @override
  void dispose() {
    _pengendali.close();
    super.dispose();
  }

  Future<void> _bukaDiYoutube() async {
    final pesan = ScaffoldMessenger.of(context);
    var berhasil = false;
    try {
      berhasil = await launchUrl(
        Uri.parse(widget.video.alamatYoutube),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      berhasil = false;
    }
    if (!berhasil) {
      pesan.showSnackBar(
        const SnackBar(content: Text('Tidak bisa membuka YouTube.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tanggal = _tanggalVideo(widget.video);

    return YoutubePlayerScaffold(
      controller: _pengendali,
      aspectRatio: 16 / 9,
      builder: (context, pemutar) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.video.judul,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: ListView(
            children: [
              pemutar,
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.video.judul, style: tema.textTheme.titleMedium),
                    if (tanggal.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(tanggal, style: tema.textTheme.bodySmall),
                    ],
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _bukaDiYoutube,
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Buka di YouTube'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Jika video tidak mau diputar di sini, pemilik video '
                      'mungkin menonaktifkan pemutaran di aplikasi lain. '
                      'Gunakan tombol di atas untuk menontonnya di YouTube.',
                      style: tema.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
