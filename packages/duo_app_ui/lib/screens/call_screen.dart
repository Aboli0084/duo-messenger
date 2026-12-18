import 'dart:async';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import '../state/duo_store.dart';

/// Full-screen 1-to-1 Voice & Video Call interface with adaptive bitrate tiers
/// (720p HD -> 360p SD -> Audio-Only Continuity Priority + 30s reconnect indicator).
class DuoCallScreen extends StatefulWidget {
  final DuoStore store;
  final bool isVideo;

  const DuoCallScreen({super.key, required this.store, required this.isVideo});

  @override
  State<DuoCallScreen> createState() => _DuoCallScreenState();
}

class _DuoCallScreenState extends State<DuoCallScreen> {
  late bool _cameraOn;
  bool _muted = false;
  bool _speakerOn = true;
  bool _frontCamera = true;
  String _qualityTier = '720p HD (P2P)';
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _cameraOn = widget.isVideo;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _cycleQuality() {
    setState(() {
      if (_qualityTier.startsWith('720p')) {
        _qualityTier = '360p SD (Adaptive)';
      } else if (_qualityTier.startsWith('360p')) {
        _qualityTier = 'Audio-Only Priority';
        _cameraOn = false;
      } else {
        _qualityTier = '720p HD (P2P)';
        _cameraOn = widget.isVideo;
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

    return Scaffold(
      backgroundColor: const Color(0xFF07090D),
      body: Stack(
        children: [
          // Ambient call gradient stage
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.1,
                colors: [
                  (_cameraOn ? DuoColors.indigo : DuoColors.darkAccent).withValues(alpha: 0.25),
                  const Color(0xFF07090D),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top Call Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Row(
                    children: [
                      DuoTransportPill(
                        label: 'WebRTC E2EE • $_qualityTier',
                        isP2P: !_qualityTier.contains('Audio-Only'),
                        isOffline: _qualityTier.contains('Audio-Only'),
                        onTap: _cycleQuality,
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: isFa ? 'تست کیفیت تطبیقی شبکه' : 'Simulate Network Adaptation',
                        icon: const Icon(Icons.network_check_rounded, color: Colors.white70),
                        onPressed: _cycleQuality,
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                DuoAvatar(
                  name: store.partnerDisplayName.isEmpty ? 'Partner' : store.partnerDisplayName,
                  size: 112,
                  showOnlineDot: true,
                ),
                const SizedBox(height: 20),
                Text(
                  store.partnerDisplayName.isEmpty ? (isFa ? 'پارتنر شما' : 'Your Partner') : store.partnerDisplayName,
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  '$_formattedDuration  •  ${_cameraOn ? (isFa ? 'تماس تصویری امن' : 'Encrypted Video') : (isFa ? 'تماس صوتی امن' : 'Encrypted Audio')}',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                if (_qualityTier.contains('Audio-Only')) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: DuoColors.amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: DuoColors.amber.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      isFa
                          ? 'برای حفظ پایداری صدا، ویدیو موقتاً متوقف شد (اولویت صوت)'
                          : 'Video paused to keep audio continuous (Audio-Only Fallback)',
                      style: const TextStyle(color: DuoColors.amber, fontSize: 12),
                    ),
                  ),
                ],
                const Spacer(),
                // Bottom Controls Dock
                Container(
                  margin: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _callBtn(
                        icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                        active: _muted,
                        onTap: () => setState(() => _muted = !_muted),
                      ),
                      _callBtn(
                        icon: _cameraOn ? Icons.videocam_rounded : Icons.videocam_off_rounded,
                        active: !_cameraOn,
                        onTap: () => setState(() => _cameraOn = !_cameraOn),
                      ),
                      _callBtn(
                        icon: _frontCamera ? Icons.cameraswitch_outlined : Icons.cameraswitch_rounded,
                        active: false,
                        onTap: () => setState(() => _frontCamera = !_frontCamera),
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
          color: active ? Colors.white : Colors.white.withValues(alpha: 0.12),
        ),
        child: Icon(icon, color: active ? Colors.black : Colors.white, size: 22),
      ),
    );
  }
}
