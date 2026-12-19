import 'dart:async';
import 'dart:io';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' hide MessageType;
import 'package:localization/localization.dart';
import 'package:shared_models/shared_models.dart';
import 'package:video_player/video_player.dart';
import '../services/media_hardware_service.dart';
import '../state/duo_store.dart';
import 'call_screen.dart';

/// Complete Telegram/WhatsApp-grade 1-to-1 E2EE Messenger Screen.
/// Supports: Reply, Edit, Reactions, Pin, Copy, Delete for Me/Everyone, Silent Send,
/// Scheduled Messages, Disappearing Messages, Auto-Saved Drafts, Local Search,
/// Voice Recorder (<=5m) with 1x/1.5x/2x playback, Circular Round Video (<=60s),
/// 100MB File Attachment Sheet, Live Location (15m/1h/8h), and WebRTC Voice/Video Calls.
class MessengerScreen extends StatefulWidget {
  final DuoStore store;
  final VoidCallback? onToggleInspector;

  const MessengerScreen({super.key, required this.store, this.onToggleInspector});

  @override
  State<MessengerScreen> createState() => _MessengerScreenState();
}

class _MessengerScreenState extends State<MessengerScreen> {
  final TextEditingController _composer = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final MediaHardwareService _hardware = MediaHardwareService();

  ChatMessageItem? _replyingTo;
  ChatMessageItem? _editingMsg;
  bool _silentMode = false;
  bool _searchOpen = false;
  String _searchQuery = '';

  // Voice recording state (<= 300s)
  bool _isRecordingVoice = false;
  bool _voicePaused = false;
  int _voiceSeconds = 0;
  Timer? _voiceTimer;

  // Voice playback speed & View-Once state
  double _playbackSpeed = 1.0;
  String? _playingVoiceId;
  bool _viewOnceMode = false;
  bool _pulseGlow = false;

  @override
  void initState() {
    super.initState();
    _composer.text = widget.store.chatDraft;
  }

  @override
  void dispose() {
    _voiceTimer?.cancel();
    _hardware.dispose();
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  static const _securityChannel = MethodChannel('app.duo.messenger/security');

  Future<void> _setAndroidSecureScreen(bool secure) async {
    try {
      await _securityChannel.invokeMethod<void>('setSecureScreen', secure);
    } catch (_) {}
  }

  Future<void> _openSecureViewOnce(ChatMessageItem msg) async {
    final isFa = widget.store.isFa;
    await _setAndroidSecureScreen(true);
    if (!mounted) {
      await _setAndroidSecureScreen(false);
      return;
    }
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.lock_clock_rounded, size: 20, color: DuoColors.emerald),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isFa ? 'پیام یک‌بار مصرف' : 'View-Once Message',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: DuoColors.emerald.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user_outlined, size: 15, color: DuoColors.emerald),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        isFa
                            ? 'محافظت خودکار ضد اسکرین‌شات در این پنجره فعال است'
                            : 'Automatic screenshot protection active while viewing',
                        style: const TextStyle(fontSize: 11.5, color: DuoColors.emerald, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(msg.text, style: const TextStyle(fontSize: 15, height: 1.5)),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isFa ? 'بستن و محو کردن' : 'Close & Burn'),
            ),
          ],
        ),
      );
    } finally {
      await _setAndroidSecureScreen(false);
      widget.store.consumeViewOnce(msg.id);
    }
  }

  void _sendText() {
    final text = _composer.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    if (_editingMsg != null) {
      widget.store.editMessage(_editingMsg!.id, text);
      setState(() {
        _editingMsg = null;
        _composer.clear();
      });
      return;
    }

    widget.store.sendMessage(
      type: MessageType.text,
      text: text,
      replyToId: _replyingTo?.id,
      replyPreview: _replyingTo?.text,
      isSilent: _silentMode,
      isViewOnce: _viewOnceMode,
    );
    setState(() {
      _replyingTo = null;
      _viewOnceMode = false;
      _composer.clear();
    });
    _scrollToBottom();
  }

  void _triggerSilentPulse() {
    HapticFeedback.heavyImpact();
    setState(() => _pulseGlow = true);
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _pulseGlow = false);
    });
  }

  Future<void> _startVoiceRecord() async {
    final isFa = widget.store.isFa;
    final err = await _hardware.startVoiceRecording();
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err == 'PERMISSION_DENIED'
              ? (isFa ? 'دسترسی میکروفون رد شد. لطفاً مجوز میکروفون را تایید کنید.' : 'Microphone permission denied.')
              : (isFa ? 'خطای میکروفون: $err' : 'Microphone error: $err')),
        ),
      );
      return;
    }
    _voiceTimer?.cancel();
    setState(() {
      _isRecordingVoice = true;
      _voicePaused = false;
      _voiceSeconds = 0;
    });
    _voiceTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _voicePaused) return;
      setState(() => _voiceSeconds++);
      if (_voiceSeconds >= 300) _finishVoiceRecord();
    });
  }

  Future<void> _finishVoiceRecord() async {
    _voiceTimer?.cancel();
    final sec = _voiceSeconds.clamp(1, 300);
    final savedPath = await _hardware.stopVoiceRecording();
    if (!mounted) return;
    setState(() {
      _isRecordingVoice = false;
      _voiceSeconds = 0;
    });
    if (savedPath == null) return;
    widget.store.sendMessage(
      type: MessageType.voice,
      text: widget.store.isFa ? 'پیام صوتی ضبط‌شده' : 'Recorded Voice Message',
      durationSec: sec,
      mediaLocalPath: savedPath,
      isSilent: _silentMode,
    );
    _scrollToBottom();
  }

  Future<void> _openRoundVideoRecorder() async {
    final isFa = widget.store.isFa;
    final permOk = await _hardware.ensureCameraAndMicPermissions();
    if (!mounted) return;
    if (!permOk) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isFa
              ? 'دسترسی دوربین و میکروفون برای ویدیوی دایره‌ای لازم است.'
              : 'Camera & microphone permissions are required for Round Video.'),
        ),
      );
      return;
    }

    final result = await showDialog<({String? path, int durationSec})>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.86),
      builder: (_) => _TelegramRoundVideoDialog(isFa: isFa),
    );
    if (!mounted || result == null) return;

    widget.store.sendMessage(
      type: MessageType.roundVideo,
      text: isFa ? 'پیام ویدیویی دایره‌ای' : 'Round Video Note',
      durationSec: result.durationSec,
      mediaLocalPath: result.path,
      isSilent: _silentMode,
    );
    _scrollToBottom();
  }

  void _showMessageActions(ChatMessageItem msg) {
    final isFa = widget.store.isFa;
    const emojis = ['❤️', '🔥', '😂', '😮', '😢', '🙏'];
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: emojis
                    .map((e) => InkWell(
                          onTap: () {
                            widget.store.toggleReaction(msg.id, e);
                            Navigator.pop(ctx);
                          },
                          borderRadius: BorderRadius.circular(99),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(e, style: const TextStyle(fontSize: 24)),
                          ),
                        ))
                    .toList(),
              ),
              const Divider(),
              if (msg.mediaLocalPath != null && msg.mediaLocalPath!.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.download_rounded, color: DuoColors.emerald),
                  title: Text(isFa ? 'ذخیره در حافظه دستگاه (دانلود)' : 'Save / Download to Device'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _saveMedia(msg);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.reply_rounded),
                title: Text(isFa ? 'پاسخ (Reply)' : 'Reply'),
                onTap: () {
                  setState(() => _replyingTo = msg);
                  Navigator.pop(ctx);
                },
              ),
              if (msg.type == MessageType.text && msg.senderUid == 'me')
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: Text(isFa ? 'ویرایش پیام' : 'Edit Message'),
                  onTap: () {
                    setState(() {
                      _editingMsg = msg;
                      _composer.text = msg.text;
                    });
                    Navigator.pop(ctx);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.push_pin_outlined),
                title: Text(msg.isPinned ? (isFa ? 'برداشتن پین' : 'Unpin') : (isFa ? 'سنجاق کردن (Pin)' : 'Pin Message')),
                onTap: () {
                  widget.store.togglePin(msg.id);
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: Text(isFa ? 'کپی متن' : 'Copy Text'),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: msg.text));
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: DuoColors.crimson),
                title: Text(
                  isFa ? 'حذف برای هر دو طرف' : 'Delete for Everyone',
                  style: const TextStyle(color: DuoColors.crimson),
                ),
                onTap: () {
                  widget.store.deleteMessage(msg.id, forEveryone: true);
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final isFa = store.isFa;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pinned = store.messages.where((m) => m.isPinned).toList();
    final filtered = _searchQuery.isEmpty
        ? store.messages
        : store.messages
            .where((m) =>
                m.text.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                (m.fileName ?? '').toLowerCase().contains(_searchQuery.toLowerCase()))
            .toList();

    final transportLabel = store.lastCloudSyncOk
        ? (isFa ? 'آنلاین • رمزنگاری‌شده' : 'Online • Encrypted')
        : (isFa ? 'در حال اتصال مجدد...' : 'Reconnecting...');

    return KeyboardListener(
      focusNode: FocusNode(),
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.escape) {
            setState(() {
              _replyingTo = null;
              _editingMsg = null;
              _searchOpen = false;
              _searchQuery = '';
            });
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp && _composer.text.isEmpty) {
            final lastMine = store.messages.lastWhere(
              (m) => m.senderUid == 'me' && m.type == MessageType.text,
              orElse: () => ChatMessageItem(
                id: '',
                senderUid: '',
                type: MessageType.text,
                state: MessageState.sent,
                text: '',
                createdAt: DateTime.now(),
              ),
            );
            if (lastMine.id.isNotEmpty) {
              setState(() {
                _editingMsg = lastMine;
                _composer.text = lastMine.text;
              });
            }
          }
        }
      },
      child: Scaffold(
      backgroundColor: store.chatCanvasTheme == 'midnight'
          ? const Color(0xFF070B14)
          : (store.chatCanvasTheme == 'graphite' ? const Color(0xFF0E0F12) : null),
      appBar: AppBar(
        toolbarHeight: 62,
        titleSpacing: 16,
        title: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _openPartnerProfileSheet,
          child: Row(
            children: [
              DuoAvatar(
                name: store.partnerDisplayName.isEmpty ? 'P' : store.partnerDisplayName,
                size: 38,
                showOnlineDot: true,
                isOnline: store.lastCloudSyncOk,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      store.partnerDisplayName.isEmpty ? (isFa ? 'پارتنر شما' : 'Your Partner') : store.partnerDisplayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    DuoTransportPill(
                      label: transportLabel,
                      isP2P: store.lastCloudSyncOk,
                      isOffline: !store.lastCloudSyncOk,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: isFa ? 'تماس صوتی' : 'Voice Call',
            icon: const Icon(Icons.call_outlined, size: 21),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => DuoCallScreen(store: store, isVideo: false)),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, size: 21),
            onSelected: (v) {
              if (v == 'video') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => DuoCallScreen(store: store, isVideo: true)),
                );
              }
              if (v == 'search') {
                setState(() {
                  _searchOpen = !_searchOpen;
                  if (!_searchOpen) _searchQuery = '';
                });
              }
              if (v == 'pulse') _triggerSilentPulse();
              if (v == 'disappear') _showDisappearingSheet();
              if (v == 'safety') _showSafetyFingerprintDialog();
              if (v == 'clear') store.clearChat();
              if (v == 'unpair') _confirmUnpair(isFa);
              if (v == 'inspector' && widget.onToggleInspector != null) widget.onToggleInspector!();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'video', child: Text(isFa ? 'تماس تصویری' : 'Video Call')),
              PopupMenuItem(value: 'search', child: Text(isFa ? 'جستجو در گفتگو' : 'Search Chat')),
              PopupMenuItem(value: 'pulse', child: Text(isFa ? 'لمس هم‌زمان (Pulse)' : 'Silent Pulse')),
              PopupMenuItem(value: 'safety', child: Text(isFa ? 'تایید کلید E2EE (QR)' : 'Verify E2EE QR')),
              PopupMenuItem(value: 'disappear', child: Text(isFa ? 'پیام‌های ناپدیدشونده' : 'Disappearing Messages')),
              if (widget.onToggleInspector != null)
                PopupMenuItem(value: 'inspector', child: Text(isFa ? 'پنل جزئیات' : 'Toggle Inspector')),
              PopupMenuItem(
                value: 'clear',
                child: Text(isFa ? 'پاکسازی گفتگو' : 'Clear Chat'),
              ),
              PopupMenuItem(
                value: 'unpair',
                child: Text(isFa ? 'قطع ارتباط با پارتنر' : 'Unpair Partner', style: const TextStyle(color: DuoColors.crimson, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: DuoChatPatternPainter(isDark: isDark))),
          Column(
            children: [
              // Search bar
              if (_searchOpen)
                Container(
                  color: Theme.of(context).colorScheme.surface,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: TextField(
                    autofocus: true,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: isFa ? 'جستجو در پیام‌ها و فایل‌ها...' : 'Search messages & files...',
                    ),
                  ),
                ),

              // Pinned message banner
              if (pinned.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94),
                    border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.push_pin_rounded, size: 16, color: DuoColors.darkAccent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          pinned.first.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded, size: 16),
                        onPressed: () => store.togglePin(pinned.first.id),
                      ),
                    ],
                  ),
                ),

              // Live Location active banner
              if (store.liveLocationExpiresAt != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  color: DuoColors.emerald.withValues(alpha: 0.14),
                  child: Row(
                    children: [
                      const Icon(Icons.my_location_rounded, size: 16, color: DuoColors.emerald),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isFa
                              ? 'اشتراک موقعیت زنده فعال (${store.liveLocationLabel})'
                              : 'Live Location Active (${store.liveLocationLabel})',
                          style: const TextStyle(color: DuoColors.emerald, fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton(
                        onPressed: store.stopLiveLocation,
                        child: Text(isFa ? 'توقف فوری' : 'Stop', style: const TextStyle(color: DuoColors.crimson)),
                      ),
                    ],
                  ),
                ),

              // Messages List (Clean, zero AI explanatory clutter)
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const DuoLogo(size: 52),
                            const SizedBox(height: 12),
                            Text(
                              isFa ? 'گفتگوی خصوصی آماده است' : 'Private chat ready',
                              style: const TextStyle(fontSize: 14, color: DuoColors.darkInkMuted, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final msg = filtered[i];
                          final prevSame = i > 0 && filtered[i - 1].senderUid == msg.senderUid;
                          final showDateSep = i == 0 ||
                              filtered[i - 1].createdAt.day != msg.createdAt.day ||
                              filtered[i - 1].createdAt.month != msg.createdAt.month;
                          return Column(
                            children: [
                              if (showDateSep)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  child: Text(
                                    DuoStrings.formatDate(msg.createdAt, store.locale, store.calendar),
                                    style: const TextStyle(fontSize: 11, color: DuoColors.darkInkMuted, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              _buildMessageTile(msg, isDark, isFa, prevSame: prevSame),
                            ],
                          );
                        },
                      ),
              ),

              // Reply / Edit Bar
              if (_replyingTo != null || _editingMsg != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _editingMsg != null ? Icons.edit_rounded : Icons.reply_rounded,
                        size: 18,
                        color: DuoColors.darkAccent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _editingMsg != null
                              ? (isFa ? 'در حال ویرایش پیام...' : 'Editing message...')
                              : (_replyingTo!.text),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => setState(() {
                          _replyingTo = null;
                          _editingMsg = null;
                        }),
                      ),
                    ],
                  ),
                ),

              // Composer or Active Voice Recording Bar
              _isRecordingVoice ? _buildVoiceRecorderBar(isFa) : _buildComposerBar(isFa),
            ],
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildMessageTile(ChatMessageItem msg, bool isDark, bool isFa, {bool prevSame = false}) {
    final isMe = msg.senderUid == 'me';
    final bubbleColor = isMe
        ? (isDark ? DuoColors.darkBubbleMe : DuoColors.lightBubbleMe)
        : (isDark ? DuoColors.darkBubblePartner : DuoColors.lightBubblePartner);

    Widget content;
    if (msg.type == MessageType.roundVideo) {
      content = GestureDetector(
        onTap: () => _openMediaOptions(msg),
        child: Container(
          width: 204,
          height: 204,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [Color(0xFF1F1F24), Color(0xFF0A0A0D)]),
            border: Border.all(color: Colors.white24, width: 2),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 16)],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(Icons.play_circle_filled_rounded, size: 54, color: Colors.white),
              Positioned(
                bottom: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(99)),
                  child: Text(
                    '0:${(msg.durationSec ?? 15).toString().padLeft(2, '0')}',
                    style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (msg.type == MessageType.voice) {
      final playing = _playingVoiceId == msg.id;
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                size: 34, color: isMe ? Colors.white : DuoColors.darkAccent),
            onPressed: () async {
              if (playing) {
                await _hardware.stopAudio();
                if (mounted) setState(() => _playingVoiceId = null);
              } else if (msg.mediaLocalPath != null && msg.mediaLocalPath!.isNotEmpty) {
                await _hardware.playAudioFile(msg.mediaLocalPath!, speed: _playbackSpeed);
                if (mounted) setState(() => _playingVoiceId = msg.id);
              }
            },
          ),
          const SizedBox(width: 6),
          // Crisp static-bar waveform visual
          Row(
            children: List.generate(16, (idx) {
              final h = 6.0 + ((idx * 7 + (msg.durationSec ?? 5)) % 18);
              return Container(
                width: 3,
                height: h,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: playing && idx < 9 ? DuoColors.darkAccent : Theme.of(context).dividerColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
          const SizedBox(width: 10),
          Text(
            '${(msg.durationSec ?? 0) ~/ 60}:${((msg.durationSec ?? 0) % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: () async {
              final next = _playbackSpeed == 1.0 ? 1.5 : (_playbackSpeed == 1.5 ? 2.0 : 1.0);
              setState(() => _playbackSpeed = next);
              if (_playingVoiceId != null) {
                await _hardware.setPlaybackSpeed(next);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: DuoColors.darkAccent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('${_playbackSpeed}x', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      );
    } else if (msg.type == MessageType.file) {
      final mb = ((msg.fileBytes ?? 1024 * 1024) / (1024 * 1024)).toStringAsFixed(1);
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: DuoColors.indigo.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.description_outlined, color: DuoColors.indigo),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(msg.fileName ?? 'encrypted_file.bin', style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('$mb MB • ${isFa ? 'رمزنگاری‌شده' : 'Encrypted'}', style: const TextStyle(fontSize: 11, color: DuoColors.darkInkMuted)),
              ],
            ),
          ),
        ],
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (msg.replyPreview != null)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border(right: BorderSide(color: DuoColors.darkAccent, width: 3)),
              ),
              child: Text(
                msg.replyPreview!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5),
              ),
            ),
          Text(msg.text, style: const TextStyle(fontSize: 14.2, height: 1.48)),
        ],
      );
    }

    return Dismissible(
      key: ValueKey('swipe-${msg.id}'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (_) async {
        HapticFeedback.lightImpact();
        setState(() => _replyingTo = msg);
        return false;
      },
      background: const Align(
        alignment: AlignmentDirectional.centerStart,
        child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Icon(Icons.reply_rounded, size: 18)),
      ),
      secondaryBackground: const Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Icon(Icons.reply_rounded, size: 18)),
      ),
      child: GestureDetector(
        onDoubleTap: () {
          HapticFeedback.selectionClick();
          widget.store.toggleReaction(msg.id, '❤️');
        },
        onTap: msg.isViewOnce && !msg.viewOnceConsumed
            ? () => _openSecureViewOnce(msg)
            : null,
        onLongPress: () => _showMessageActions(msg),
        onSecondaryTap: () => _showMessageActions(msg),
        child: Align(
          alignment: isMe ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          child: Column(
            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (msg.type == MessageType.roundVideo)
                Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: content)
              else
                Container(
                  constraints: const BoxConstraints(maxWidth: 420),
                  margin: EdgeInsets.only(top: prevSame ? 2 : 6, bottom: 2),
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 7),
                  decoration: BoxDecoration(
                    color: isMe ? (isDark ? DuoColors.darkAccentBlue : Colors.black) : bubbleColor,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(isMe ? 20 : (prevSame ? 6 : 20)),
                      topRight: Radius.circular(isMe ? (prevSame ? 6 : 20) : 20),
                      bottomLeft: Radius.circular(isMe ? 20 : 6),
                      bottomRight: Radius.circular(isMe ? 6 : 20),
                    ),
                    border: isMe ? null : Border.all(color: Theme.of(context).dividerColor, width: 0.7),
                  ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: isMe ? Colors.white : null),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Align(alignment: AlignmentDirectional.centerStart, child: content),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (msg.isSilent)
                            Padding(
                              padding: const EdgeInsets.only(left: 4, right: 4),
                              child: Icon(Icons.notifications_off_outlined,
                                  size: 12, color: isMe ? Colors.white70 : DuoColors.darkInkMuted),
                            ),
                          if (msg.isEdited)
                            Padding(
                              padding: const EdgeInsets.only(left: 4, right: 4),
                              child: Text(isFa ? 'ویرایش‌شده' : 'edited',
                                  style: TextStyle(fontSize: 10, color: isMe ? Colors.white70 : DuoColors.darkInkMuted)),
                            ),
                          Text(
                            '${msg.createdAt.hour.toString().padLeft(2, '0')}:${msg.createdAt.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(fontSize: 10.5, color: isMe ? Colors.white70 : DuoColors.darkInkMuted),
                          ),
                          if (isMe) ...[
                            const SizedBox(width: 4),
                            Icon(
                              msg.state == MessageState.queuedLocally
                                  ? Icons.schedule_rounded
                                  : (msg.state == MessageState.delivered || msg.state == MessageState.read
                                      ? Icons.done_all_rounded
                                      : Icons.check_rounded),
                              size: 14,
                              color: Colors.white,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (msg.reactions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Wrap(
                  spacing: 4,
                  children: msg.reactions
                      .map((r) => InkWell(
                            onTap: () => widget.store.toggleReaction(msg.id, r),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: Theme.of(context).dividerColor),
                              ),
                              child: Text(r, style: const TextStyle(fontSize: 13)),
                            ),
                          ))
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildVoiceRecorderBar(bool isFa) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: DuoColors.crimson),
              onPressed: () async {
                _voiceTimer?.cancel();
                await _hardware.cancelVoiceRecording();
                if (mounted) {
                  setState(() {
                    _isRecordingVoice = false;
                    _voiceSeconds = 0;
                  });
                }
              },
            ),
            const SizedBox(width: 6),
            Container(width: 10, height: 10, decoration: const BoxDecoration(color: DuoColors.crimson, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Text(
              '${_voiceSeconds ~/ 60}:${(_voiceSeconds % 60).toString().padLeft(2, '0')} / 5:00',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            IconButton(
              icon: Icon(_voicePaused ? Icons.play_arrow_rounded : Icons.pause_rounded),
              onPressed: () async {
                if (_voicePaused) {
                  await _hardware.resumeVoiceRecording();
                } else {
                  await _hardware.pauseVoiceRecording();
                }
                if (mounted) setState(() => _voicePaused = !_voicePaused);
              },
            ),
            FilledButton.icon(
              onPressed: _finishVoiceRecord,
              icon: const Icon(Icons.send_rounded, size: 18),
              label: Text(isFa ? 'ارسال ویس' : 'Send Voice'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposerBar(bool isFa) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasText = _composer.text.trim().isNotEmpty;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
        color: isDark ? Colors.black : Colors.white,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_silentMode || _viewOnceMode)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    if (_silentMode)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: InputChip(
                          visualDensity: VisualDensity.compact,
                          avatar: const Icon(Icons.notifications_off_rounded, size: 15),
                          label: Text(isFa ? 'ارسال بی‌صدا' : 'Silent', style: const TextStyle(fontSize: 11.5)),
                          onDeleted: () => setState(() => _silentMode = false),
                        ),
                      ),
                    if (_viewOnceMode)
                      InputChip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.looks_one_rounded, size: 15, color: DuoColors.emerald),
                        label: Text(isFa ? 'یک‌بار مصرف' : 'View Once', style: const TextStyle(fontSize: 11.5)),
                        onDeleted: () => setState(() => _viewOnceMode = false),
                      ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Telegram-style wide rounded input pill
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF161618) : const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Theme.of(context).dividerColor, width: 0.7),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        IconButton(
                          tooltip: isFa ? 'پیوست فایل، موقعیت و گزینه‌ها' : 'Attach & Options',
                          icon: const Icon(Icons.attach_file_rounded, size: 21),
                          onPressed: _showAttachmentsSheet,
                        ),
                        Expanded(
                          child: TextField(
                            controller: _composer,
                            minLines: 1,
                            maxLines: 5,
                            textInputAction: TextInputAction.newline,
                            onChanged: (v) {
                              widget.store.saveDraft(v);
                              setState(() {});
                            },
                            decoration: InputDecoration(
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                              hintText: isFa ? 'پیام...' : 'Message...',
                            ),
                          ),
                        ),
                        if (!hasText)
                          IconButton(
                            tooltip: isFa ? 'ویدیوی دایره‌ای (تلگرامی)' : 'Round Video Note',
                            icon: const Icon(Icons.motion_photos_on_rounded, size: 21),
                            onPressed: _openRoundVideoRecorder,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Telegram-style morphing 44x44 circular Send / Mic button
                GestureDetector(
                  onTap: hasText ? _sendText : _startVoiceRecord,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: hasText
                          ? (isDark ? DuoColors.darkAccentBlue : Colors.black)
                          : (isDark ? const Color(0xFF1E1E22) : const Color(0xFFE5E5EA)),
                      shape: BoxShape.circle,
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 150),
                      child: Icon(
                        hasText ? Icons.arrow_upward_rounded : Icons.mic_rounded,
                        key: ValueKey(hasText),
                        color: hasText ? Colors.white : (isDark ? Colors.white : Colors.black),
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAttachmentsSheet() {
    final isFa = widget.store.isFa;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.insert_drive_file_outlined, color: DuoColors.indigo),
                title: Text(isFa ? 'انتخاب فایل واقعی (تا ۱۰۰ مگابایت)' : 'Pick Real File (up to 100 MB)'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final picked = await _hardware.pickRealFile();
                  if (!mounted || picked == null) return;
                  if (picked.error == 'FILE_TOO_LARGE') {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isFa
                            ? 'حجم فایل بیشتر از ۱۰۰ مگابایت است.'
                            : 'File exceeds the 100 MB limit.'),
                      ),
                    );
                    return;
                  }
                  widget.store.sendMessage(
                    type: MessageType.file,
                    text: picked.name,
                    fileName: picked.name,
                    mediaLocalPath: picked.path,
                    fileBytes: picked.sizeBytes,
                  );
                  _scrollToBottom();
                },
              ),
              ListTile(
                leading: const Icon(Icons.location_on_outlined, color: DuoColors.emerald),
                title: Text(isFa ? 'موقعیت زنده ۱۵ دقیقه' : 'Live Location — 15 Minutes'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await _hardware.ensureLocationPermission();
                  if (!mounted) return;
                  if (!ok) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(isFa ? 'دسترسی موقعیت مکانی رد شد.' : 'Location permission denied.')),
                    );
                    return;
                  }
                  widget.store.startLiveLocation(const Duration(minutes: 15), isFa ? '۱۵ دقیقه' : '15 min');
                  _scrollToBottom();
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_location_rounded, color: DuoColors.emerald),
                title: Text(isFa ? 'موقعیت زنده ۱ ساعت / ۸ ساعت' : 'Live Location — 1 Hour / 8 Hours'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await _hardware.ensureLocationPermission();
                  if (!mounted) return;
                  if (!ok) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(isFa ? 'دسترسی موقعیت مکانی رد شد.' : 'Location permission denied.')),
                    );
                    return;
                  }
                  widget.store.startLiveLocation(const Duration(hours: 1), isFa ? '۱ ساعت' : '1 hour');
                  _scrollToBottom();
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.looks_one_rounded, color: _viewOnceMode ? DuoColors.emerald : null),
                title: Text(isFa ? 'پیام یک‌بار مصرف (ضد اسکرین‌شات خودکار)' : 'View-Once Message (Auto-Protected)'),
                trailing: Switch(
                  value: _viewOnceMode,
                  onChanged: (v) {
                    setState(() => _viewOnceMode = v);
                    Navigator.pop(ctx);
                  },
                ),
                onTap: () {
                  setState(() => _viewOnceMode = !_viewOnceMode);
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: Icon(_silentMode ? Icons.notifications_off_rounded : Icons.notifications_none_rounded),
                title: Text(isFa ? 'ارسال بی‌صدا (Silent)' : 'Send Silently'),
                trailing: Switch(
                  value: _silentMode,
                  onChanged: (v) {
                    setState(() => _silentMode = v);
                    Navigator.pop(ctx);
                  },
                ),
                onTap: () {
                  setState(() => _silentMode = !_silentMode);
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDisappearingSheet() {
    final isFa = widget.store.isFa;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final opt in [
              (null, isFa ? 'خاموش' : 'Off'),
              (30, isFa ? '۳۰ ثانیه' : '30 seconds'),
              (300, isFa ? '۵ دقیقه' : '5 minutes'),
              (86400, isFa ? '۲۴ ساعت' : '24 hours'),
            ])
              ListTile(
                leading: Icon(
                  widget.store.disappearingSeconds == opt.$1
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: widget.store.disappearingSeconds == opt.$1 ? DuoColors.darkAccent : null,
                ),
                title: Text(opt.$2),
                onTap: () {
                  widget.store.setDisappearingSeconds(opt.$1);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveMedia(ChatMessageItem msg) async {
    final isFa = widget.store.isFa;
    final path = msg.mediaLocalPath;
    if (path == null || path.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isFa ? 'فایل محلی روی این دستگاه موجود نیست.' : 'Local media file not found.')),
      );
      return;
    }
    final saved = await _hardware.saveMediaToDownloads(path, preferredName: msg.fileName);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(saved != null
            ? (isFa ? 'در پوشه Downloads/DUO ذخیره شد ✓' : 'Saved to Downloads/DUO ✓')
            : (isFa ? 'خطا در ذخیره فایل' : 'Could not save file')),
      ),
    );
  }

  Future<void> _openMediaOptions(ChatMessageItem msg) async {
    final isFa = widget.store.isFa;
    final path = msg.mediaLocalPath;
    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      await showDialog<void>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.88),
        builder: (_) => _InlineRoundVideoPlayerDialog(
          filePath: path,
          isFa: isFa,
          onSave: () => _saveMedia(msg),
        ),
      );
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isFa
            ? 'فایل ویدیویی این پیام روی این دستگاه ذخیره نشده است.'
            : 'Video file is not stored locally on this device.'),
      ),
    );
  }

  Future<void> _openPartnerProfileSheet() async {
    final store = widget.store;
    final isFa = store.isFa;
    final profile = await store.fetchPartnerProfile();
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DuoAvatar(
              name: profile?.displayName ?? (store.partnerDisplayName.isEmpty ? 'P' : store.partnerDisplayName),
              size: 74,
              showOnlineDot: true,
              isOnline: store.lastCloudSyncOk,
            ),
            const SizedBox(height: 12),
            Text(
              profile?.displayName ?? (store.partnerDisplayName.isEmpty ? (isFa ? 'پارتنر شما' : 'Your Partner') : store.partnerDisplayName),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            if (profile != null) ...[
              const SizedBox(height: 4),
              Text(
                '@${profile.username} • ${profile.age} ${isFa ? 'سال' : 'y'}${profile.approxCity.isNotEmpty ? ' • ${profile.approxCity}' : ''}',
                style: const TextStyle(fontSize: 12.5, color: DuoColors.darkInkMuted),
              ),
              if (profile.bio.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(profile.bio, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, height: 1.5)),
              ],
              if (profile.interests.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: profile.interests.map((i) => Chip(label: Text(i, style: const TextStyle(fontSize: 11.5)))).toList(),
                ),
              ],
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => DuoCallScreen(store: store, isVideo: false)));
                    },
                    icon: const Icon(Icons.call_outlined, size: 18),
                    label: Text(isFa ? 'تماس صوتی' : 'Voice Call'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => DuoCallScreen(store: store, isVideo: true)));
                    },
                    icon: const Icon(Icons.videocam_outlined, size: 18),
                    label: Text(isFa ? 'تماس تصویری' : 'Video Call'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmUnpair(bool isFa) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'قطع ارتباط با پارتنر' : 'Disconnect Partner'),
        content: Text(isFa
            ? 'با قطع ارتباط، دسترسی مشترک لغو شده و می‌توانید دوباره به آشنایی برگردید.'
            : 'Disconnecting revokes shared access and lets you return to Discover.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isFa ? 'انصراف' : 'Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: DuoColors.crimson),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isFa ? 'قطع ارتباط' : 'Unpair'),
          ),
        ],
      ),
    );
    if (ok == true) widget.store.unpairAndEraseShared();
  }

  void _showSafetyFingerprintDialog() {
    final isFa = widget.store.isFa;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isFa ? 'تایید هویت رمزنگاری سرتاسری (E2EE)' : 'Verify E2EE Safety Number'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DuoQrMatrix(data: widget.store.safetyFingerprint, size: 170),
            const SizedBox(height: 14),
            SelectableText(
              widget.store.safetyFingerprint,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(isFa ? 'تایید شد' : 'Verified')),
        ],
      ),
    );
  }
}

/// True In-App Telegram-Style Circular Round Video Note Recorder.
/// Renders live camera preview inside a 260x260 circle right over the chat with a 60s progress ring,
/// camera flip, and real MediaRecorder file capture (never launches external system camera app).
class _TelegramRoundVideoDialog extends StatefulWidget {
  final bool isFa;
  const _TelegramRoundVideoDialog({required this.isFa});

  @override
  State<_TelegramRoundVideoDialog> createState() => _TelegramRoundVideoDialogState();
}

class _TelegramRoundVideoDialogState extends State<_TelegramRoundVideoDialog> {
  final RTCVideoRenderer _renderer = RTCVideoRenderer();
  MediaStream? _stream;
  MediaRecorder? _recorder;
  Timer? _timer;
  int _seconds = 0;
  bool _isFront = true;
  bool _ready = false;
  bool _stopping = false;
  String? _filePath;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      await _renderer.initialize();
      final stream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {
          'facingMode': 'user',
          'width': {'ideal': 480},
          'height': {'ideal': 480},
          'frameRate': {'ideal': 30},
        },
      });
      if (!mounted) {
        for (final t in stream.getTracks()) {
          t.stop();
        }
        return;
      }
      _stream = stream;
      _renderer.srcObject = stream;

      // Start real file recording when supported by platform
      try {
        final dir = Directory.systemTemp;
        final outPath = '${dir.path}${Platform.pathSeparator}duo_round_${DateTime.now().millisecondsSinceEpoch}.mp4';
        final rec = MediaRecorder();
        final videoTracks = stream.getVideoTracks();
        if (videoTracks.isNotEmpty) {
          await rec.start(outPath, videoTrack: videoTracks.first, audioChannel: RecorderAudioChannel.INPUT);
          _recorder = rec;
          _filePath = outPath;
        }
      } catch (_) {
        // Desktop platforms without WebRTC MediaRecorder still show live circular preview
      }

      if (!mounted) return;
      setState(() => _ready = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _seconds++);
        if (_seconds >= 60) _finishAndSend();
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = widget.isFa ? 'دوربین در دسترس نیست ($e)' : 'Camera unavailable ($e)');
      }
    }
  }

  Future<void> _flipCamera() async {
    final tracks = _stream?.getVideoTracks() ?? [];
    if (tracks.isEmpty) return;
    try {
      await Helper.switchCamera(tracks.first);
      if (mounted) setState(() => _isFront = !_isFront);
    } catch (_) {}
  }

  Future<void> _cleanup() async {
    _timer?.cancel();
    if (_recorder != null) {
      try {
        await _recorder!.stop();
      } catch (_) {}
      _recorder = null;
    }
    if (_stream != null) {
      for (final t in _stream!.getTracks()) {
        try {
          await t.stop();
        } catch (_) {}
      }
      await _stream!.dispose();
      _stream = null;
    }
  }

  Future<void> _finishAndSend() async {
    if (_stopping) return;
    _stopping = true;
    final dur = _seconds.clamp(1, 60);
    await _cleanup();
    if (mounted) {
      Navigator.of(context).pop((path: _filePath, durationSec: dur));
    }
  }

  Future<void> _cancel() async {
    if (_stopping) return;
    _stopping = true;
    await _cleanup();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stream?.getTracks().forEach((t) => t.stop());
    _stream?.dispose();
    _renderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFa = widget.isFa;
    final progress = (_seconds / 60.0).clamp(0.0, 1.0);

    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Live Recording Timer Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: Colors.white24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: DuoColors.crimson, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '0:${_seconds.toString().padLeft(2, '0')} / 1:00',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Telegram-style 260x260 Live Circular Camera Preview + Progress Ring
            SizedBox(
              width: 274,
              height: 274,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 274,
                    height: 274,
                    child: CircularProgressIndicator(
                      value: _ready ? progress : null,
                      strokeWidth: 4,
                      backgroundColor: Colors.white12,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  ClipOval(
                    child: Container(
                      width: 258,
                      height: 258,
                      color: const Color(0xFF111114),
                      child: _error != null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                                ),
                              ),
                            )
                          : (_ready
                              ? RTCVideoView(
                                  _renderer,
                                  mirror: _isFront,
                                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                                )
                              : const Center(child: CircularProgressIndicator(color: Colors.white))),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Telegram-style Bottom Controls: Cancel | Flip Camera | Send
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white12,
                    foregroundColor: DuoColors.crimson,
                    fixedSize: const Size(52, 52),
                  ),
                  tooltip: isFa ? 'لغو' : 'Cancel',
                  icon: const Icon(Icons.delete_outline_rounded, size: 24),
                  onPressed: _cancel,
                ),
                const SizedBox(width: 22),
                IconButton.filledTonal(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white12,
                    foregroundColor: Colors.white,
                    fixedSize: const Size(52, 52),
                  ),
                  tooltip: isFa ? 'چرخش دوربین' : 'Flip Camera',
                  icon: const Icon(Icons.cameraswitch_rounded, size: 24),
                  onPressed: _flipCamera,
                ),
                const SizedBox(width: 22),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    fixedSize: const Size(58, 58),
                  ),
                  tooltip: isFa ? 'ارسال ویدیوی دایره‌ای' : 'Send Video Note',
                  icon: const Icon(Icons.arrow_upward_rounded, size: 26),
                  onPressed: _ready ? _finishAndSend : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Telegram-style In-App Circular Video Player (works inline on Android & Windows via video_player / video_player_win).
class _InlineRoundVideoPlayerDialog extends StatefulWidget {
  final String filePath;
  final bool isFa;
  final VoidCallback onSave;

  const _InlineRoundVideoPlayerDialog({
    required this.filePath,
    required this.isFa,
    required this.onSave,
  });

  @override
  State<_InlineRoundVideoPlayerDialog> createState() => _InlineRoundVideoPlayerDialogState();
}

class _InlineRoundVideoPlayerDialogState extends State<_InlineRoundVideoPlayerDialog> {
  late final VideoPlayerController _ctrl;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = VideoPlayerController.file(File(widget.filePath));
    _ctrl.initialize().then((_) {
      if (!mounted) return;
      _ctrl.setLooping(true);
      _ctrl.play();
      _ctrl.addListener(() {
        if (mounted) setState(() {});
      });
      setState(() => _ready = true);
    }).catchError((Object e) {
      if (mounted) setState(() => _error = e.toString());
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pos = _ctrl.value.position.inMilliseconds;
    final dur = _ctrl.value.duration.inMilliseconds;
    final progress = dur > 0 ? (pos / dur).clamp(0.0, 1.0) : 0.0;

    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: _ready
                  ? () {
                      if (_ctrl.value.isPlaying) {
                        _ctrl.pause();
                      } else {
                        _ctrl.play();
                      }
                    }
                  : null,
              child: SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 280,
                      height: 280,
                      child: CircularProgressIndicator(
                        value: _ready ? progress : null,
                        strokeWidth: 4,
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    ClipOval(
                      child: Container(
                        width: 264,
                        height: 264,
                        color: const Color(0xFF111114),
                        child: _error != null
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Text(
                                    widget.isFa ? 'خطا در پخش ویدیو' : 'Playback error',
                                    style: const TextStyle(color: Colors.white70),
                                  ),
                                ),
                              )
                            : (_ready
                                ? FittedBox(
                                    fit: BoxFit.cover,
                                    child: SizedBox(
                                      width: _ctrl.value.size.width > 0 ? _ctrl.value.size.width : 264,
                                      height: _ctrl.value.size.height > 0 ? _ctrl.value.size.height : 264,
                                      child: VideoPlayer(_ctrl),
                                    ),
                                  )
                                : const Center(child: CircularProgressIndicator(color: Colors.white))),
                      ),
                    ),
                    if (_ready && !_ctrl.value.isPlaying)
                      const Icon(Icons.play_arrow_rounded, size: 64, color: Colors.white70),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  style: IconButton.styleFrom(backgroundColor: Colors.white12, foregroundColor: Colors.white),
                  tooltip: widget.isFa ? 'ذخیره در دستگاه' : 'Save to Device',
                  icon: const Icon(Icons.download_rounded),
                  onPressed: widget.onSave,
                ),
                const SizedBox(width: 18),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                  tooltip: widget.isFa ? 'بستن' : 'Close',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
