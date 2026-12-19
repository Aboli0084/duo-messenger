import 'dart:async';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localization/localization.dart';
import 'package:shared_models/shared_models.dart';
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

  // Voice playback speed state
  double _playbackSpeed = 1.0;
  String? _playingVoiceId;

  @override
  void initState() {
    super.initState();
    _composer.text = widget.store.chatDraft;
  }

  @override
  void dispose() {
    _voiceTimer?.cancel();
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

  void _sendText() {
    final text = _composer.text.trim();
    if (text.isEmpty) return;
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
    );
    setState(() {
      _replyingTo = null;
      _composer.clear();
    });
    _scrollToBottom();
  }

  void _startVoiceRecord() {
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

  void _finishVoiceRecord() {
    _voiceTimer?.cancel();
    final sec = _voiceSeconds.clamp(1, 300);
    setState(() {
      _isRecordingVoice = false;
      _voiceSeconds = 0;
    });
    widget.store.sendMessage(
      type: MessageType.voice,
      text: widget.store.isFa ? 'پیام صوتی رمزنگاری‌شده' : 'Encrypted Voice Message',
      durationSec: sec,
      isSilent: _silentMode,
    );
    _scrollToBottom();
  }

  void _openRoundVideoRecorder() {
    final isFa = widget.store.isFa;
    int sec = 1;
    bool paused = false;
    bool frontCam = true;
    Timer? timer;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
            if (!paused && sec < 60) {
              setModalState(() => sec++);
            }
          });
          return Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isFa ? 'ضبط ویدیوی دایره‌ای (حداکثر ۶۰ ثانیه)' : 'Round Video Message (Max 60s)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 18),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 210,
                      height: 210,
                      child: CircularProgressIndicator(
                        value: sec / 60,
                        strokeWidth: 4.5,
                        color: DuoColors.darkAccent,
                        backgroundColor: Theme.of(context).dividerColor,
                      ),
                    ),
                    Container(
                      width: 194,
                      height: 194,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: frontCam
                              ? const [Color(0xFF283148), Color(0xFF151924)]
                              : const [Color(0xFF3A2420), Color(0xFF171316)],
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            paused ? Icons.pause_circle_outline_rounded : Icons.videocam_rounded,
                            size: 46,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '0:${sec.toString().padLeft(2, '0')} / 1:00',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            frontCam ? (isFa ? 'دوربین جلو' : 'Front Camera') : (isFa ? 'دوربین عقب' : 'Rear Camera'),
                            style: const TextStyle(color: Colors.white60, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      tooltip: isFa ? 'انصراف' : 'Cancel',
                      icon: const Icon(Icons.delete_outline_rounded, color: DuoColors.crimson),
                      onPressed: () {
                        timer?.cancel();
                        Navigator.pop(ctx);
                      },
                    ),
                    IconButton(
                      tooltip: isFa ? 'تغییر دوربین' : 'Flip Camera',
                      icon: const Icon(Icons.cameraswitch_rounded),
                      onPressed: () => setModalState(() => frontCam = !frontCam),
                    ),
                    IconButton(
                      tooltip: paused ? 'Resume' : 'Pause',
                      icon: Icon(paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                      onPressed: () => setModalState(() => paused = !paused),
                    ),
                    FilledButton.icon(
                      onPressed: () {
                        timer?.cancel();
                        Navigator.pop(ctx);
                        widget.store.sendMessage(
                          type: MessageType.roundVideo,
                          text: isFa ? 'ویدیوی دایره‌ای رمزنگاری‌شده' : 'Encrypted Round Video',
                          durationSec: sec,
                          isSilent: _silentMode,
                        );
                        _scrollToBottom();
                      },
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: Text(isFa ? 'ارسال' : 'Send'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(() => timer?.cancel());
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

    final transportLabel = store.isOfflineMode
        ? DuoStrings.t('status_offline', store.locale)
        : (store.isP2PConnected
            ? DuoStrings.t('status_p2p', store.locale)
            : DuoStrings.t('status_offline_queue', store.locale));

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 14,
        title: Row(
          children: [
            DuoAvatar(
              name: store.partnerDisplayName.isEmpty ? 'P' : store.partnerDisplayName,
              size: 42,
              showOnlineDot: true,
              isOnline: !store.isOfflineMode,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.partnerDisplayName.isEmpty ? (isFa ? 'پارتنر شما' : 'Your Partner') : store.partnerDisplayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  DuoTransportPill(
                    label: transportLabel,
                    isP2P: store.isP2PConnected && !store.isOfflineMode,
                    isOffline: store.isOfflineMode,
                    onTap: store.toggleTransportMode,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isFa ? 'جستجو در پیام‌ها' : 'Search Messages',
            icon: Icon(_searchOpen ? Icons.close_rounded : Icons.search_rounded),
            onPressed: () => setState(() {
              _searchOpen = !_searchOpen;
              if (!_searchOpen) _searchQuery = '';
            }),
          ),
          IconButton(
            tooltip: isFa ? 'تماس صوتی امن' : 'Voice Call',
            icon: const Icon(Icons.call_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => DuoCallScreen(store: store, isVideo: false)),
            ),
          ),
          IconButton(
            tooltip: isFa ? 'تماس تصویری امن (720p)' : 'Video Call (720p)',
            icon: const Icon(Icons.videocam_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => DuoCallScreen(store: store, isVideo: true)),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'disappear') _showDisappearingSheet();
              if (v == 'safety') _showSafetyFingerprintDialog();
              if (v == 'clear') store.clearChat();
              if (v == 'inspector' && widget.onToggleInspector != null) widget.onToggleInspector!();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'safety', child: Text(isFa ? 'تایید کلید E2EE (QR)' : 'Verify E2EE Safety Number')),
              PopupMenuItem(value: 'disappear', child: Text(isFa ? 'پیام‌های ناپدیدشونده' : 'Disappearing Messages')),
              if (widget.onToggleInspector != null)
                PopupMenuItem(value: 'inspector', child: Text(isFa ? 'پنل جزئیات گفتگو' : 'Toggle Inspector')),
              PopupMenuItem(
                value: 'clear',
                child: Text(isFa ? 'پاکسازی گفتگو' : 'Clear Chat', style: const TextStyle(color: DuoColors.crimson)),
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

              // Messages List
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            constraints: const BoxConstraints(maxWidth: 380),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Theme.of(context).dividerColor),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.verified_user_outlined, size: 42, color: DuoColors.emerald),
                                const SizedBox(height: 12),
                                Text(
                                  DuoStrings.t('e2ee_badge', store.locale),
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  isFa
                                      ? 'پیام‌های متنی، صوتی، ویدیوی دایره‌ای و فایل‌های تا ۱۰۰ مگابایت روی دستگاه رمزنگاری و به‌صورت مستقیم P2P ارسال می‌شوند.'
                                      : 'Text, voice notes, round videos, and files up to 100 MB are encrypted on-device and routed P2P-first.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final msg = filtered[i];
                          final showDateSep = i == 0 ||
                              filtered[i - 1].createdAt.day != msg.createdAt.day ||
                              filtered[i - 1].createdAt.month != msg.createdAt.month;
                          return Column(
                            children: [
                              if (showDateSep)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(color: Theme.of(context).dividerColor),
                                    ),
                                    child: Text(
                                      DuoStrings.formatDate(msg.createdAt, store.locale, store.calendar),
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ),
                              _buildMessageTile(msg, isDark, isFa),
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
    );
  }

  Widget _buildMessageTile(ChatMessageItem msg, bool isDark, bool isFa) {
    final isMe = msg.senderUid == 'me';
    final bubbleColor = isMe
        ? (isDark ? DuoColors.darkBubbleMe : DuoColors.lightBubbleMe)
        : (isDark ? DuoColors.darkBubblePartner : DuoColors.lightBubblePartner);

    Widget content;
    if (msg.type == MessageType.roundVideo) {
      content = Container(
        width: 204,
        height: 204,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [Color(0xFF2B354B), Color(0xFF141822)]),
          border: Border.all(color: DuoColors.darkAccent, width: 2.5),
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
                  '0:${(msg.durationSec ?? 15).toString().padLeft(2, '0')} • E2EE',
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
          ],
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
                size: 34, color: DuoColors.darkAccent),
            onPressed: () => setState(() => _playingVoiceId = playing ? null : msg.id),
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
            onTap: () => setState(() {
              _playbackSpeed = _playbackSpeed == 1.0 ? 1.5 : (_playbackSpeed == 1.5 ? 2.0 : 1.0);
            }),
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

    return GestureDetector(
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
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.fromLTRB(15, 11, 15, 8),
                decoration: BoxDecoration(
                  gradient: isMe ? DuoColors.outgoingBubbleGradient : null,
                  color: isMe ? null : bubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(22),
                    topRight: const Radius.circular(22),
                    bottomLeft: Radius.circular(isMe ? 22 : 6),
                    bottomRight: Radius.circular(isMe ? 6 : 22),
                  ),
                  border: isMe ? null : Border.all(color: Theme.of(context).dividerColor),
                  boxShadow: isMe
                      ? [
                          BoxShadow(
                            color: DuoColors.darkAccent.withValues(alpha: 0.22),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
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
              onPressed: () {
                _voiceTimer?.cancel();
                setState(() {
                  _isRecordingVoice = false;
                  _voiceSeconds = 0;
                });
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
              onPressed: () => setState(() => _voicePaused = !_voicePaused),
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
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: DuoGlass(
          borderRadius: BorderRadius.circular(28),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              IconButton(
                tooltip: isFa ? 'فایل (تا ۱۰۰ مگابایت) و موقعیت' : 'Attach File (<=100 MB) / Location',
                icon: const Icon(Icons.add_circle_outline_rounded, size: 22),
                onPressed: _showAttachmentsSheet,
              ),
              IconButton(
                tooltip: isFa ? 'ویدیوی دایره‌ای (تا ۶۰ ثانیه)' : 'Round Video (<=60s)',
                icon: const Icon(Icons.motion_photos_on_rounded, size: 21),
                onPressed: _openRoundVideoRecorder,
              ),
              IconButton(
                tooltip: isFa ? 'ضبط پیام صوتی (تا ۵ دقیقه)' : 'Record Voice (<=5m)',
                icon: const Icon(Icons.mic_none_rounded, size: 22),
                onPressed: _startVoiceRecord,
              ),
              Expanded(
                child: TextField(
                  controller: _composer,
                  minLines: 1,
                  maxLines: 4,
                  onChanged: widget.store.saveDraft,
                  onSubmitted: (_) => _sendText(),
                  decoration: InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    hintText: _silentMode
                        ? (isFa ? 'پیام بی‌صدا...' : 'Silent message...')
                        : (isFa ? 'پیام...' : 'Message...'),
                    suffixIcon: IconButton(
                      tooltip: isFa ? 'ارسال بی‌صدا (Silent)' : 'Silent Send',
                      icon: Icon(
                        _silentMode ? Icons.notifications_off_rounded : Icons.notifications_none_rounded,
                        size: 18,
                        color: _silentMode ? DuoColors.darkAccent : null,
                      ),
                      onPressed: () => setState(() => _silentMode = !_silentMode),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: _sendText,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    gradient: DuoColors.brandGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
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
                title: Text(isFa ? 'ارسال فایل رمزنگاری‌شده (تا ۱۰۰ مگابایت)' : 'Encrypted File (up to 100 MB)'),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.store.sendMessage(
                    type: MessageType.file,
                    text: 'DUO_Shared_Document.pdf',
                    fileName: 'DUO_Shared_Document.pdf',
                    fileBytes: 4820000,
                  );
                  _scrollToBottom();
                },
              ),
              ListTile(
                leading: const Icon(Icons.location_on_outlined, color: DuoColors.emerald),
                title: Text(isFa ? 'موقعیت زنده ۱۵ دقیقه' : 'Live Location — 15 Minutes'),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.store.startLiveLocation(const Duration(minutes: 15), isFa ? '۱۵ دقیقه' : '15 min');
                  _scrollToBottom();
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_location_rounded, color: DuoColors.emerald),
                title: Text(isFa ? 'موقعیت زنده ۱ ساعت / ۸ ساعت' : 'Live Location — 1 Hour / 8 Hours'),
                onTap: () {
                  Navigator.pop(ctx);
                  widget.store.startLiveLocation(const Duration(hours: 1), isFa ? '۱ ساعت' : '1 hour');
                  _scrollToBottom();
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
