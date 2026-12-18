import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:localization/localization.dart';
import 'package:shared_models/shared_models.dart';

class ChatScreen extends StatefulWidget {
  final DuoLocale locale;
  final DuoCalendarType calendar;

  const ChatScreen({
    super.key,
    required this.locale,
    required this.calendar,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _composer = TextEditingController();
  final List<DuoMessage> _messages = [];
  bool _isP2PConnected = true;
  bool _isRecordingVoice = false;
  bool _isRecordingRoundVideo = false;
  bool _searchVisible = false;
  String _searchQuery = '';

  void _sendMessage(MessageType type, {String? text, int? durationSec}) {
    final trimmed = text?.trim() ?? '';
    if (type == MessageType.text && trimmed.isEmpty) return;

    final now = DateTime.now();
    final msg = DuoMessage(
      id: 'msg-${now.microsecondsSinceEpoch}',
      relationshipId: 'active-rel',
      senderUid: 'me',
      recipientUid: 'partner',
      idempotencyKey: 'idem-${now.microsecondsSinceEpoch}',
      type: type,
      state: _isP2PConnected ? MessageState.sent : MessageState.queuedLocally,
      plaintextBody: type == MessageType.text ? trimmed : null,
      durationSeconds: durationSec,
      createdAt: now,
    );

    setState(() {
      _messages.add(msg);
      _composer.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _searchQuery.isEmpty
        ? _messages
        : _messages
            .where((m) => (m.plaintextBody ?? '').toLowerCase().contains(_searchQuery.toLowerCase()))
            .toList();

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DuoStrings.t('nav_chat', widget.locale),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            DuoTransportPill(
              label: _isP2PConnected
                  ? DuoStrings.t('status_p2p', widget.locale)
                  : DuoStrings.t('status_offline_queue', widget.locale),
              isP2P: _isP2PConnected,
              isOffline: !_isP2PConnected,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Local FTS5 Search',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => setState(() => _searchVisible = !_searchVisible),
          ),
          IconButton(
            tooltip: 'Voice Call (WebRTC)',
            icon: const Icon(Icons.call_outlined),
            onPressed: () => _showCallSheet(context, video: false),
          ),
          IconButton(
            tooltip: 'Video Call (WebRTC 720p Adaptive)',
            icon: const Icon(Icons.videocam_outlined),
            onPressed: () => _showCallSheet(context, video: true),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_searchVisible)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: widget.locale == DuoLocale.fa
                      ? 'جستجوی محلی روی دستگاه (FTS5)...'
                      : 'Local on-device search (FTS5)...',
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              '${DuoStrings.formatDate(DateTime.now(), widget.locale, widget.calendar)}  •  ${DuoStrings.t('e2ee_badge', widget.locale)}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_user_outlined,
                              size: 44, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 12),
                          Text(
                            DuoStrings.t('tagline', widget.locale),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.locale == DuoLocale.fa
                                ? 'پیام‌ها پیش از خروج از دستگاه رمزنگاری می‌شوند و در صورت آنلاین بودن دو طرف، مستقیم (P2P) ارسال می‌گردند.'
                                : 'Messages are encrypted on-device and sent directly over P2P whenever both partners are online.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => DuoMessageBubble(
                      message: filtered[i],
                      isMe: filtered[i].senderUid == 'me',
                    ),
                  ),
          ),
          _buildComposer(context),
        ],
      ),
    );
  }

  Widget _buildComposer(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: Row(
          children: [
            // Distinct Attachment / Location / 100 MB File Picker
            IconButton(
              tooltip: 'Attach File (<=100 MB) or Location (15m/1h/8h)',
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () => _showAttachmentSheet(context),
            ),
            // Distinct Round Video Message button (<= 60s circular)
            IconButton(
              tooltip: DuoStrings.t('round_video', widget.locale),
              icon: Icon(
                _isRecordingRoundVideo ? Icons.stop_circle_rounded : Icons.motion_photos_on_rounded,
                color: _isRecordingRoundVideo ? DuoColors.danger : null,
              ),
              onPressed: () {
                setState(() => _isRecordingRoundVideo = !_isRecordingRoundVideo);
                if (!_isRecordingRoundVideo) {
                  _sendMessage(MessageType.roundVideo, durationSec: 18);
                }
              },
            ),
            // Distinct Voice Message button (<= 5 min)
            IconButton(
              tooltip: DuoStrings.t('voice_message', widget.locale),
              icon: Icon(
                _isRecordingVoice ? Icons.stop_rounded : Icons.mic_none_rounded,
                color: _isRecordingVoice ? DuoColors.danger : null,
              ),
              onPressed: () {
                setState(() => _isRecordingVoice = !_isRecordingVoice);
                if (!_isRecordingVoice) {
                  _sendMessage(MessageType.voice, durationSec: 24);
                }
              },
            ),
            Expanded(
              child: TextField(
                controller: _composer,
                minLines: 1,
                maxLines: 4,
                onSubmitted: (v) => _sendMessage(MessageType.text, text: v),
                decoration: InputDecoration(
                  hintText: widget.locale == DuoLocale.fa ? 'پیام خصوصی...' : 'Private message...',
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                shape: const CircleBorder(),
                padding: const EdgeInsets.all(12),
              ),
              onPressed: () => _sendMessage(MessageType.text, text: _composer.text),
              child: const Icon(Icons.arrow_upward_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  void _showAttachmentSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            runSpacing: 8,
            children: [
              ListTile(
                leading: const Icon(Icons.insert_drive_file_outlined),
                title: Text(widget.locale == DuoLocale.fa
                    ? 'ارسال فایل رمزنگاری‌شده (تا ۱۰۰ مگابایت)'
                    : 'Encrypted File (Chunked R2 up to 100 MB)'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: Text(widget.locale == DuoLocale.fa
                    ? 'اشتراک‌گذاری موقعیت (یک‌باره یا زنده ۱۵دقیقه/۱ساعت/۸ساعت)'
                    : 'Location Sharing (One-time or Live 15m / 1h / 8h)'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.wifi_tethering_outlined),
                title: Text(widget.locale == DuoLocale.fa
                    ? 'تغییر وضعیت آزمایشی P2P / صف آفلاین'
                    : 'Toggle P2P / Offline Queue Transport'),
                onTap: () {
                  setState(() => _isP2PConnected = !_isP2PConnected);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCallSheet(BuildContext context, {required bool video}) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(video ? Icons.videocam_rounded : Icons.call_rounded,
                  size: 40, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                video
                    ? (widget.locale == DuoLocale.fa
                        ? 'تماس تصویری امن (720p تطبیقی)'
                        : 'Encrypted Video Call (720p Adaptive)')
                    : (widget.locale == DuoLocale.fa ? 'تماس صوتی امن (WebRTC)' : 'Encrypted Voice Call (WebRTC)'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                widget.locale == DuoLocale.fa
                    ? 'اولویت با پایداری صدا (افت خودکار به 360p و حالت صوتی + ۳۰ ثانیه تلاش اتصال مجدد)'
                    : 'Audio continuity priority (720p -> 360p -> audio-only fallback + 30s reconnect)',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              FilledButton.tonalIcon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.call_end_rounded),
                label: Text(widget.locale == DuoLocale.fa ? 'بستن' : 'Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
