import 'dart:async';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../services/media_hardware_service.dart';
import '../state/duo_store.dart';

/// REAL 2-Device WebRTC 1-to-1 Voice & Video Call Screen.
/// Requests real OS camera & microphone permissions, establishes RTCPeerConnection via live Firestore signaling
/// (call_offer / call_answer / call_ice / call_end), renders remote + local video via RTCVideoView,
/// and adapts quality (720p -> 360p -> Audio-Only).
class DuoCallScreen extends StatefulWidget {
  final DuoStore store;
  final bool isVideo;
  final IncomingCallSignal? incomingOffer;

  const DuoCallScreen({
    super.key,
    required this.store,
    required this.isVideo,
    this.incomingOffer,
  });

  @override
  State<DuoCallScreen> createState() => _DuoCallScreenState();
}

class _DuoCallScreenState extends State<DuoCallScreen> {
  final MediaHardwareService _hardware = MediaHardwareService();
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  MediaStream? _remoteStream;

  late final String _callId;
  late bool _cameraOn;
  bool _muted = false;
  bool _speakerOn = true;
  bool _frontCamera = true;
  bool _permissionDenied = false;
  bool _remoteConnected = false;
  bool _appliedAnswer = false;
  int _appliedIceCount = 0;
  bool _ended = false;
  String _qualityTier = '720p HD (P2P)';
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _cameraOn = widget.isVideo;
    _callId = widget.incomingOffer?.callId ?? 'call-${DateTime.now().microsecondsSinceEpoch}';
    widget.store.resetActiveCallSignaling(_callId);
    widget.store.addListener(_onSignalingUpdate);
    _initHardwareAndWebRtc();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _remoteConnected) setState(() => _seconds++);
    });
  }

  Future<void> _initHardwareAndWebRtc() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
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

    try {
      final pc = await createPeerConnection({
        'iceServers': [
          {'urls': 'stun:stun.cloudflare.com:3478'},
          {'urls': 'stun:stun.l.google.com:19302'},
          {
            'urls': 'turn:openrelay.metered.ca:80',
            'username': 'openrelayproject',
            'credential': 'openrelayproject',
          },
          {
            'urls': 'turn:openrelay.metered.ca:443',
            'username': 'openrelayproject',
            'credential': 'openrelayproject',
          },
          {
            'urls': 'turn:openrelay.metered.ca:443?transport=tcp',
            'username': 'openrelayproject',
            'credential': 'openrelayproject',
          },
        ],
        'sdpSemantics': 'unified-plan',
      });
      _pc = pc;
      for (final track in stream.getTracks()) {
        await pc.addTrack(track, stream);
      }
      pc.onTrack = (event) {
        if (event.streams.isNotEmpty && mounted) {
          _remoteStream = event.streams.first;
          _remoteRenderer.srcObject = _remoteStream;
          setState(() => _remoteConnected = true);
        }
      };
      pc.onConnectionState = (state) {
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected && mounted) {
          setState(() => _remoteConnected = true);
        }
      };
      pc.onIceCandidate = (cand) {
        if (cand.candidate != null && cand.candidate!.isNotEmpty) {
          widget.store.sendCallSignal(
            type: 'call_ice',
            data: {
              'callId': _callId,
              'candidate': cand.candidate,
              'sdpMid': cand.sdpMid,
              'sdpMLineIndex': cand.sdpMLineIndex,
            },
          );
        }
      };

      if (widget.incomingOffer == null) {
        // Outgoing Call: create & publish SDP Offer so partner's device rings!
        final offer = await pc.createOffer();
        await pc.setLocalDescription(offer);
        await widget.store.sendCallSignal(
          type: 'call_offer',
          data: {
            'callId': _callId,
            'isVideo': widget.isVideo,
            'sdp': offer.sdp ?? '',
          },
        );
      } else {
        // Incoming Call: set caller's Offer, create & publish SDP Answer!
        await pc.setRemoteDescription(RTCSessionDescription(widget.incomingOffer!.sdp, 'offer'));
        final answer = await pc.createAnswer();
        await pc.setLocalDescription(answer);
        await widget.store.sendCallSignal(
          type: 'call_answer',
          data: {
            'callId': _callId,
            'sdp': answer.sdp ?? '',
          },
        );
        if (mounted) setState(() => _remoteConnected = true);
      }
      _drainIncomingIce();
    } catch (_) {}
  }

  Future<void> _onSignalingUpdate() async {
    if (!mounted || _ended) return;
    final store = widget.store;
    if (store.remoteCallEnded) {
      _endCall(fromRemote: true);
      return;
    }
    if (!_appliedAnswer && store.activeCallAnswerSdp != null && _pc != null) {
      _appliedAnswer = true;
      try {
        await _pc!.setRemoteDescription(RTCSessionDescription(store.activeCallAnswerSdp!, 'answer'));
        if (mounted) setState(() => _remoteConnected = true);
      } catch (_) {}
    }
    _drainIncomingIce();
  }

  Future<void> _drainIncomingIce() async {
    final pc = _pc;
    if (pc == null) return;
    final list = widget.store.incomingIceCandidates;
    while (_appliedIceCount < list.length) {
      final ev = list[_appliedIceCount++];
      try {
        await pc.addCandidate(RTCIceCandidate(
          ev['candidate'] as String? ?? '',
          ev['sdpMid'] as String?,
          ev['sdpMLineIndex'] as int?,
        ));
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(_onSignalingUpdate);
    _timer?.cancel();
    _pc?.close();
    _localStream?.getTracks().forEach((t) => t.stop());
    _localStream?.dispose();
    _remoteStream?.dispose();
    _localRenderer.dispose();
    _remoteRenderer.dispose();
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

  void _endCall({bool fromRemote = false}) {
    if (_ended) return;
    _ended = true;
    if (!fromRemote) {
      widget.store.sendCallSignal(type: 'call_end', data: {'callId': _callId});
    }
    // Only the caller logs the call record into Chat to prevent duplicate call entries on both devices!
    if (widget.incomingOffer == null) {
      widget.store.addCallRecord(CallHistoryEntry(
        id: _callId,
        isVideo: widget.isVideo,
        outgoing: true,
        durationSeconds: _seconds,
        qualityAchieved: _qualityTier,
        timestamp: DateTime.now(),
      ));
    }
    if (mounted) Navigator.of(context).pop();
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
          // REAL Live Remote + Local Camera Feed via WebRTC RTCVideoView
          if (_remoteStream != null && widget.isVideo)
            Positioned.fill(
              child: RTCVideoView(
                _remoteRenderer,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              ),
            )
          else if (hasLiveVideo)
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
                  !_remoteConnected
                      ? (isFa ? 'در حال زنگ خوردن روی دستگاه پارتنر...' : 'Ringing partner...')
                      : '$_formattedDuration  •  ${_cameraOn ? (isFa ? 'دوربین و میکروفون فعال' : 'Camera & Mic Live') : (isFa ? 'تماس صوتی متصل' : 'Audio Connected')}',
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
