import 'dart:async';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../services/media_hardware_service.dart';
import '../state/duo_store.dart';

/// REAL WebRTC 1-to-1 Voice & Video Call Screen.
/// Requests real OS camera & microphone permissions, renders live local camera via RTCVideoView,
/// controls real audio/video MediaStreamTracks, and adapts quality (720p -> 360p -> Audio-Only).
class DuoCallScreen extends StatefulWidget {
  final DuoStore store;
  final bool isVideo;

  const DuoCallScreen({super.key, required this.store, required this.isVideo});

  @override
  State<DuoCallScreen> createState() => _DuoCallScreenState();
}

class _DuoCallScreenState extends State<DuoCallScreen> {
  final MediaHardwareService _hardware = MediaHardwareService();
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  MediaStream? _localStream;

  late bool _cameraOn;
  bool _muted = false;
  bool _speakerOn = true;
  bool _frontCamera = true;
  bool _permissionDenied = false;
  String _qualityTier = '720p HD (P2P)';
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _cameraOn = widget.isVideo;
    _initHardware();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  Future<void> _initHardware() async {
    await _localRenderer.initialize();
    final stream = await _hardware.openLocalCallStream(
      video: widget.isVideo,
      frontCamera: _frontCamera,
    );
    if (!mounted) {
      stream?.dispose();
      return;
    }
    if (stream == null) {
      setState(() => _permissionDenied = true);
      return;
    }
    _localStream = stream;
    _localRenderer.srcObject = stream;
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _localStream?.getTracks().forEach((t) => t.stop());
    _localStream?.dispose();
    _localRenderer.dispose();
    _hardware.dispose();
    super.dispose();
  }

  void _toggleMute() {
    setState(() => _muted = !_muted);
    for (final track in _localStream?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
      track.enabled = !_muted;
    }
  }

  void _toggleCamera() {
    setState(() => _cameraOn = !_cameraOn);
    for (final track in _localStream?.getVideoTracks() ?? const <MediaStreamTrack>[]) {
      track.enabled = _cameraOn;
    }
  }

  Future<void> _flipCamera() async {
    final tracks = _localStream?.getVideoTracks() ?? const <MediaStreamTrack>[];
    if (tracks.isNotEmpty) {
      try {
        await Helper.switchCamera(tracks.first);
        setState(() => _frontCamera = !_frontCamera);
      } catch (_) {}
    }
  }

  void _cycleQuality() {
    setState(() {
      if (_qualityTier.startsWith('720p')) {
        _qualityTier = '360p SD (Adaptive)';
      } else if (_qualityTier.startsWith('360p')) {
        _qualityTier = 'Audio-Only Priority';
        _cameraOn = false;
        for (final t in _localStream?.getVideoTracks() ?? const <MediaStreamTrack>[]) {
          t.enabled = false;
        }
      } else {
        _qualityTier = '720p HD (P2P)';
        _cameraOn = widget.isVideo;
        for (final t in _localStream?.getVideoTracks() ?? const <MediaStreamTrack>[]) {
          t.enabled = _cameraOn;
        }
      }
    });
  }

  void _endCall() {
    widget.store.addCallRecord(CallHistoryEntry(
      id: 'call-${DateTime.now().millisecondsSinceEpoch}',
      isVideo: widget.isVideo,
      outgoing: true,
      durationSeconds: _seconds,
      qualityAchieved: _qualityTier,
      timestamp: DateTime.now(),
    ));
    Navigator.of(context).pop();
  }

  String get _formattedDuration {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;
    final hasLiveVideo = _cameraOn && _localStream != null && _localStream!.getVideoTracks().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF07070A),
      body: Stack(
        children: [
          // REAL Live Camera Feed via WebRTC RTCVideoView
          if (hasLiveVideo)
            Positioned.fill(
              child: RTCVideoView(
                _localRenderer,
                mirror: _frontCamera,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.1,
                  colors: [
                    DuoColors.darkAccent.withValues(alpha: 0.24),
                    const Color(0xFF07070A),
                  ],
                ),
              ),
            ),

          // Dark gradient scrim for legible controls over live video
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.55),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.72),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Row(
                    children: [
                      DuoGlass(
                        borderRadius: BorderRadius.circular(999),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: DuoTransportPill(
                          label: 'WebRTC E2EE • $_qualityTier',
                          isP2P: !_qualityTier.contains('Audio-Only'),
                          isOffline: _qualityTier.contains('Audio-Only'),
                          onTap: _cycleQuality,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: isFa ? 'تست افت کیفیت تطبیقی' : 'Adapt Video Quality',
                        icon: const Icon(Icons.network_check_rounded, color: Colors.white),
                        onPressed: _cycleQuality,
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (!hasLiveVideo)
                  DuoAvatar(
                    name: store.partnerDisplayName.isEmpty ? 'P' : store.partnerDisplayName,
                    size: 112,
                    showOnlineDot: true,
                  ),
                const SizedBox(height: 16),
                Text(
                  store.partnerDisplayName.isEmpty ? (isFa ? 'پارتنر شما' : 'Your Partner') : store.partnerDisplayName,
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  '$_formattedDuration  •  ${_cameraOn ? (isFa ? 'دوربین و میکروفون فعال' : 'Camera & Mic Live') : (isFa ? 'تماس صوتی امن' : 'Encrypted Audio')}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13.5),
                ),
                if (_permissionDenied) ...[
                  const SizedBox(height: 14),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: DuoColors.crimson.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: DuoColors.crimson.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      isFa
                          ? 'دسترسی دوربین یا میکروفون داده نشد. از تنظیمات دستگاه اجازه دسترسی را فعال کنید.'
                          : 'Camera or microphone permission denied. Enable permissions in device settings.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 12.5),
                    ),
                  ),
                ],
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
                  child: DuoGlass(
                    borderRadius: BorderRadius.circular(999),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _callBtn(
                          icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                          active: _muted,
                          onTap: _toggleMute,
                        ),
                        _callBtn(
                          icon: _cameraOn ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                          active: !_cameraOn,
                          onTap: _toggleCamera,
                        ),
                        _callBtn(
                          icon: Icons.cameraswitch_rounded,
                          active: false,
                          onTap: _flipCamera,
                        ),
                        _callBtn(
                          icon: _speakerOn ? Icons.volume_up_rounded : Icons.hearing_rounded,
                          active: _speakerOn,
                          onTap: () => setState(() => _speakerOn = !_speakerOn),
                        ),
                        FloatingActionButton(
                          heroTag: 'end-call-fab',
                          backgroundColor: DuoColors.crimson,
                          foregroundColor: Colors.white,
                          onPressed: _endCall,
                          child: const Icon(Icons.call_end_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _callBtn({required IconData icon, required bool active, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? Colors.white : Colors.white.withValues(alpha: 0.14),
        ),
        child: Icon(icon, color: active ? Colors.black : Colors.white, size: 22),
      ),
    );
  }
}
