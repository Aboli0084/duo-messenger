import 'dart:async';
import 'dart:io';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' hide MessageType;
import 'package:shared_models/shared_models.dart';
import 'package:video_player/video_player.dart';
import '../services/media_hardware_service.dart';
import '../state/duo_store.dart';
import 'call_screen.dart';

/// DUO Watch Together (سینمای دونفره هم‌زمان):
/// - Streams any direct online video URL (.mp4 / .m3u8 HLS) directly over the internet (zero server download).
/// - Synchronizes URL, Play/Pause, and Seek position live between both connected partners.
/// - Includes a floating live Voice/Video PiP call overlay + quick reactions + mini chat right beside the movie.
class WatchTogetherScreen extends StatefulWidget {
  final DuoStore store;
  const WatchTogetherScreen({super.key, required this.store});

  @override
  State<WatchTogetherScreen> createState() => _WatchTogetherScreenState();
}

class _WatchTogetherScreenState extends State<WatchTogetherScreen> {
  final TextEditingController _urlCtrl = TextEditingController();
  final TextEditingController _chatCtrl = TextEditingController();
  final MediaHardwareService _hardware = MediaHardwareService();
  final RTCVideoRenderer _pipRenderer = RTCVideoRenderer();

  VideoPlayerController? _controller;
  MediaStream? _pipStream;
  bool _pipVideoOn = false;
  bool _pipMicMuted = false;
  bool _loadingVideo = false;
  String? _videoError;
  String _loadedUrl = '';
  int _lastSyncedAtMs = 0;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_onStoreSync);
    final existing = widget.store.watchParty;
    if (existing != null && existing.url.isNotEmpty) {
      _urlCtrl.text = existing.url;
      _applyRemoteWatchState(existing);
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreSync);
    _controller?.dispose();
    _pipStream?.getTracks().forEach((t) => t.stop());
    _pipStream?.dispose();
    _pipRenderer.dispose();
    _hardware.dispose();
    _urlCtrl.dispose();
    _chatCtrl.dispose();
    super.dispose();
  }

  void _onStoreSync() {
    final wp = widget.store.watchParty;
    if (wp == null || wp.updatedAtMs <= _lastSyncedAtMs) return;
    if (wp.updatedBy == widget.store.userUid) return;
    _applyRemoteWatchState(wp);
  }

  Future<void> _applyRemoteWatchState(WatchPartyState wp) async {
    _lastSyncedAtMs = wp.updatedAtMs;
    if (wp.url != _loadedUrl) {
      _urlCtrl.text = wp.url;
      await _loadVideoUrl(wp.url, broadcast: false, autoPlay: wp.playing, startAtSec: wp.positionSec);
      return;
    }
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final curSec = ctrl.value.position.inSeconds;
    if ((curSec - wp.positionSec).abs() >= 3) {
      await ctrl.seekTo(Duration(seconds: wp.positionSec));
    }
    if (wp.playing && !ctrl.value.isPlaying) {
      await ctrl.play();
    } else if (!wp.playing && ctrl.value.isPlaying) {
      await ctrl.pause();
    }
    if (mounted) setState(() {});
  }

  Future<void> _loadVideoUrl(
    String rawUrl, {
    required bool broadcast,
    bool autoPlay = true,
    int startAtSec = 0,
  }) async {
    final url = rawUrl.trim();
    if (url.isEmpty || (!url.startsWith('http://') && !url.startsWith('https://'))) {
      setState(() => _videoError = widget.store.isFa
          ? 'لطفاً یک لینک مستقیم معتبر با http/https وارد کنید (مثلاً لینک .mp4 یا .m3u8).'
          : 'Enter a valid http/https video stream URL (.mp4 or .m3u8).');
      return;
    }

    setState(() {
      _loadingVideo = true;
      _videoError = null;
      _loadedUrl = url;
    });

    if (broadcast) {
      await widget.store.sendWatchSync(url: url, playing: autoPlay, positionSec: startAtSec);
    }

    // Native Flutter video_player works out-of-the-box on Android/iOS/macOS; Windows opens native browser/player gracefully
    if (Platform.isWindows || Platform.isLinux) {
      if (mounted) {
        setState(() {
          _loadingVideo = false;
          _videoError = null;
        });
      }
      return;
    }

    try {
      await _controller?.dispose();
      final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      if (startAtSec > 0) {
        await ctrl.seekTo(Duration(seconds: startAtSec));
      }
      if (autoPlay) {
        await ctrl.play();
      }
      ctrl.addListener(() {
        if (mounted) setState(() {});
      });
      setState(() {
        _controller = ctrl;
        _loadingVideo = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingVideo = false;
          _videoError = widget.store.isFa
              ? 'پخش مستقیم این لینک ممکن نیست. مطمئن شوید لینک مستقیم ویدیو (.mp4 یا .m3u8) است.'
              : 'Could not stream this URL directly. Use a direct .mp4 or .m3u8 stream link.';
        });
      }
    }
  }

  Future<void> _togglePlayPause() async {
    final ctrl = _controller;
    if (ctrl != null && ctrl.value.isInitialized) {
      final willPlay = !ctrl.value.isPlaying;
      if (willPlay) {
        await ctrl.play();
      } else {
        await ctrl.pause();
      }
      await widget.store.sendWatchSync(
        url: _loadedUrl,
        playing: willPlay,
        positionSec: ctrl.value.position.inSeconds,
      );
      if (mounted) setState(() {});
    } else if (_loadedUrl.isNotEmpty) {
      final wp = widget.store.watchParty;
      await widget.store.sendWatchSync(
        url: _loadedUrl,
        playing: !(wp?.playing ?? false),
        positionSec: wp?.positionSec ?? 0,
      );
    }
  }

  Future<void> _seekBy(int deltaSec) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final maxSec = ctrl.value.duration.inSeconds;
    final nextSec = (ctrl.value.position.inSeconds + deltaSec).clamp(0, maxSec > 0 ? maxSec : 36000);
    await ctrl.seekTo(Duration(seconds: nextSec));
    await widget.store.sendWatchSync(
      url: _loadedUrl,
      playing: ctrl.value.isPlaying,
      positionSec: nextSec,
    );
  }

  Future<void> _toggleLivePipCamera() async {
    if (_pipVideoOn) {
      _pipStream?.getTracks().forEach((t) => t.stop());
      await _pipStream?.dispose();
      _pipStream = null;
      if (mounted) setState(() => _pipVideoOn = false);
      return;
    }
    await _pipRenderer.initialize();
    final stream = await _hardware.openLocalCallStream(video: true, frontCamera: true);
    if (!mounted || stream == null) return;
    _pipStream = stream;
    _pipRenderer.srcObject = stream;
    setState(() => _pipVideoOn = true);
  }

  void _togglePipMute() {
    setState(() => _pipMicMuted = !_pipMicMuted);
    for (final t in _pipStream?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      t.enabled = !_pipMicMuted;
    }
  }

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;
    final ctrl = _controller;
    final isReady = ctrl != null && ctrl.value.isInitialized;
    final wp = store.watchParty;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(isFa ? 'سینمای دونفره (Watch Together)' : 'Watch Together Room',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        actions: [
          IconButton(
            tooltip: isFa ? 'تماس تصویری حین فیلم' : 'Live Video Call',
            icon: const Icon(Icons.videocam_outlined, size: 22),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => DuoCallScreen(store: store, isVideo: true)),
            ),
          ),
          IconButton(
            tooltip: isFa ? 'دوربین کوچک روی صفحه (PiP)' : 'Toggle Camera PiP',
            icon: Icon(_pipVideoOn ? Icons.picture_in_picture_alt_rounded : Icons.person_pin_rounded,
                color: _pipVideoOn ? DuoColors.emerald : Colors.white, size: 21),
            onPressed: _toggleLivePipCamera,
          ),
        ],
      ),
      body: Column(
        children: [
          // URL Stream Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _urlCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: isFa ? 'لینک مستقیم فیلم یا استریم (.mp4 / .m3u8)...' : 'Paste direct stream URL (.mp4 / .m3u8)...',
                      prefixIcon: const Icon(Icons.movie_filter_outlined, size: 19),
                    ),
                    onSubmitted: (v) => _loadVideoUrl(v, broadcast: true),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _loadingVideo ? null : () => _loadVideoUrl(_urlCtrl.text, broadcast: true),
                  child: Text(isFa ? 'پخش هم‌زمان' : 'Sync Play'),
                ),
              ],
            ),
          ),

          // Video Cinema Stage + Floating Partner PiP Overlay
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF0E0E12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (isReady)
                    VideoPlayer(ctrl)
                  else if (_loadingVideo)
                    const CircularProgressIndicator(color: Colors.white)
                  else if (_loadedUrl.isNotEmpty && (Platform.isWindows || Platform.isLinux))
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.connected_tv_rounded, size: 40, color: DuoColors.emerald),
                          const SizedBox(height: 10),
                          Text(
                            isFa
                                ? 'روم سینمای دونفره هم‌زمان فعال است (${wp?.playing == true ? 'در حال پخش' : 'متوقف'})'
                                : 'Co-Watch Room Synced (${wp?.playing == true ? 'Playing' : 'Paused'})',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          FilledButton.tonalIcon(
                            onPressed: () => Process.start('cmd', ['/c', 'start', '', _loadedUrl], runInShell: true),
                            icon: const Icon(Icons.open_in_new_rounded, size: 17),
                            label: Text(isFa ? 'باز کردن استریم در مرورگر / پلیر ویندوز' : 'Open Stream in Player'),
                          ),
                        ],
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.theaters_rounded, size: 42, color: Colors.white38),
                          const SizedBox(height: 10),
                          Text(
                            _videoError ??
                                (isFa
                                    ? 'لینک مستقیم ویدیو را بالا وارد کنید تا هم‌زمان برای هر دو نفر پخش شود (بدون دانلود روی سرور)'
                                    : 'Paste a direct video link above to stream simultaneously for both partners'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _videoError != null ? DuoColors.crimson : Colors.white60, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),

                  // Live PiP Camera Bubble in Top-Right Corner
                  if (_pipVideoOn && _pipStream != null)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        width: 84,
                        height: 112,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: DuoColors.emerald, width: 1.5),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            RTCVideoView(_pipRenderer, mirror: true, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
                            Positioned(
                              bottom: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: _togglePipMute,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                  child: Icon(_pipMicMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                                      size: 14, color: _pipMicMuted ? DuoColors.crimson : Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Synced Playback Controls
          if (isReady || _loadedUrl.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Column(
                children: [
                  if (isReady)
                    Row(
                      children: [
                        Text(_fmt(ctrl.value.position), style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                        Expanded(
                          child: Slider(
                            value: ctrl.value.position.inSeconds.toDouble().clamp(
                                  0,
                                  (ctrl.value.duration.inSeconds > 0 ? ctrl.value.duration.inSeconds : 1).toDouble(),
                                ),
                            max: (ctrl.value.duration.inSeconds > 0 ? ctrl.value.duration.inSeconds : 1).toDouble(),
                            onChangeEnd: (val) async {
                              await ctrl.seekTo(Duration(seconds: val.round()));
                              await store.sendWatchSync(
                                url: _loadedUrl,
                                playing: ctrl.value.isPlaying,
                                positionSec: val.round(),
                              );
                            },
                            onChanged: (_) {},
                          ),
                        ),
                        Text(_fmt(ctrl.value.duration), style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                      ],
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.replay_10_rounded, color: Colors.white),
                        onPressed: () => _seekBy(-10),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                        icon: Icon((isReady ? ctrl.value.isPlaying : (wp?.playing ?? false))
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded),
                        onPressed: _togglePlayPause,
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        icon: const Icon(Icons.forward_10_rounded, color: Colors.white),
                        onPressed: () => _seekBy(10),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // Quick Live Reactions Strip
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: ['❤️', '😂', '😮', '🔥', '🍿']
                  .map((e) => InkWell(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          store.sendMessage(type: MessageType.text, text: '$e ${isFa ? '(سینمای دونفره)' : '(Watch Party)'}');
                        },
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(e, style: const TextStyle(fontSize: 18)),
                        ),
                      ))
                  .toList(),
            ),
          ),

          // Live Mini Chat Feed right under the Cinema
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              itemCount: store.messages.length > 20 ? 20 : store.messages.length,
              itemBuilder: (context, idx) {
                final start = store.messages.length > 20 ? store.messages.length - 20 : 0;
                final m = store.messages[start + idx];
                final isMe = m.senderUid == 'me';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: isMe ? DuoColors.darkAccentBlue : const Color(0xFF1C1C1E),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(m.text, style: const TextStyle(color: Colors.white, fontSize: 13)),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Mini Chat Input Bar
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 13.5),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: isFa ? 'پیام سریع حین فیلم...' : 'Quick chat while watching...',
                      ),
                      onSubmitted: (v) {
                        if (v.trim().isEmpty) return;
                        store.sendMessage(type: MessageType.text, text: v.trim());
                        _chatCtrl.clear();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                    icon: const Icon(Icons.arrow_upward_rounded, size: 19),
                    onPressed: () {
                      final v = _chatCtrl.text.trim();
                      if (v.isEmpty) return;
                      store.sendMessage(type: MessageType.text, text: v);
                      _chatCtrl.clear();
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
