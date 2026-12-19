import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

class PickedFileResult {
  final String name;
  final String path;
  final int sizeBytes;
  final String? error;

  const PickedFileResult({
    required this.name,
    required this.path,
    required this.sizeBytes,
    this.error,
  });
}

/// Real cross-platform hardware & permission controller (Android + Windows):
/// - Real runtime OS permission requests (Mic, Camera, Location, Media)
/// - Real microphone recording (.m4a) & real audio playback with speed control
/// - Real file picker (enforcing <= 100 MB limit, zero fake files)
/// - Real WebRTC local camera + microphone stream for Calls & Round Video preview
class MediaHardwareService {
  static const int maxFileBytes = 104857600; // 100 MB
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  final ImagePicker _imagePicker = ImagePicker();

  String? _currentRecordingPath;
  bool get isPlaying => _player.state == PlayerState.playing;

  Directory _mediaDir() {
    final base = Platform.environment['LOCALAPPDATA'] ??
        Platform.environment['HOME'] ??
        Directory.systemTemp.path;
    final dir = Directory('$base${Platform.pathSeparator}DUO_Private_Data${Platform.pathSeparator}media');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  /// Requests real OS microphone permission on Android/iOS.
  Future<bool> ensureMicrophonePermission() async {
    if (Platform.isAndroid || Platform.isIOS) {
      final status = await Permission.microphone.request();
      return status.isGranted;
    }
    return await _recorder.hasPermission();
  }

  /// Requests real OS camera + microphone permissions on Android/iOS.
  Future<bool> ensureCameraAndMicPermissions() async {
    if (Platform.isAndroid || Platform.isIOS) {
      final statuses = await [Permission.camera, Permission.microphone].request();
      return (statuses[Permission.camera]?.isGranted ?? false) &&
          (statuses[Permission.microphone]?.isGranted ?? false);
    }
    return true;
  }

  /// Requests real OS location permission on Android/iOS.
  Future<bool> ensureLocationPermission() async {
    if (Platform.isAndroid || Platform.isIOS) {
      final status = await Permission.locationWhenInUse.request();
      return status.isGranted;
    }
    return true;
  }

  /// Starts REAL microphone audio capture to a local .m4a file.
  Future<String?> startVoiceRecording() async {
    final granted = await ensureMicrophonePermission();
    if (!granted) return 'PERMISSION_DENIED';
    final path = '${_mediaDir().path}${Platform.pathSeparator}voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    _currentRecordingPath = path;
    try {
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 96000, sampleRate: 44100),
        path: path,
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> pauseVoiceRecording() async {
    if (await _recorder.isRecording()) {
      await _recorder.pause();
    }
  }

  Future<void> resumeVoiceRecording() async {
    if (await _recorder.isPaused()) {
      await _recorder.resume();
    }
  }

  Future<void> cancelVoiceRecording() async {
    try {
      await _recorder.stop();
      if (_currentRecordingPath != null) {
        final f = File(_currentRecordingPath!);
        if (await f.exists()) await f.delete();
      }
    } catch (_) {}
    _currentRecordingPath = null;
  }

  Future<String?> stopVoiceRecording() async {
    try {
      final outPath = await _recorder.stop();
      return outPath ?? _currentRecordingPath;
    } catch (_) {
      return null;
    }
  }

  /// Plays back a REAL recorded audio file from disk with speed control (1.0x / 1.5x / 2.0x).
  Future<void> playAudioFile(String filePath, {double speed = 1.0}) async {
    await _player.stop();
    await _player.setPlaybackRate(speed);
    await _player.play(DeviceFileSource(filePath));
  }

  Future<void> setPlaybackSpeed(double speed) async {
    await _player.setPlaybackRate(speed);
  }

  Future<void> stopAudio() async {
    await _player.stop();
  }

  /// Picks a real photo from Gallery (Android/iOS) or File Explorer (Windows/macOS/Linux).
  Future<String?> pickRealImage() async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final x = await _imagePicker.pickImage(source: ImageSource.gallery, imageQuality: 82);
        return x?.path;
      }
      const group = XTypeGroup(label: 'images', extensions: ['jpg', 'jpeg', 'png', 'webp']);
      final XFile? file = await openFile(acceptedTypeGroups: [group]);
      return file?.path;
    } catch (_) {
      return null;
    }
  }

  /// Opens the REAL OS File Manager (official Flutter file_selector) and validates the 100 MB cap.
  Future<PickedFileResult?> pickRealFile() async {
    final XFile? file = await openFile();
    if (file == null) return null;
    final sizeBytes = await file.length();
    if (sizeBytes > maxFileBytes) {
      return PickedFileResult(name: file.name, path: file.path, sizeBytes: sizeBytes, error: 'FILE_TOO_LARGE');
    }
    return PickedFileResult(name: file.name, path: file.path, sizeBytes: sizeBytes);
  }

  /// Opens the REAL device camera to record a Round Video (<= 60s) on Android/iOS,
  /// or picks a real video file on desktop.
  Future<String?> captureRoundVideo({bool frontCamera = true}) async {
    final ok = await ensureCameraAndMicPermissions();
    if (!ok) return 'PERMISSION_DENIED';
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final xfile = await _imagePicker.pickVideo(
          source: ImageSource.camera,
          preferredCameraDevice: frontCamera ? CameraDevice.front : CameraDevice.rear,
          maxDuration: const Duration(seconds: 60),
        );
        return xfile?.path;
      } else {
        const typeGroup = XTypeGroup(label: 'videos', extensions: ['mp4', 'mov', 'mkv', 'webm']);
        final XFile? file = await openFile(acceptedTypeGroups: [typeGroup]);
        return file?.path;
      }
    } catch (_) {
      return null;
    }
  }

  /// Opens a REAL WebRTC local Camera + Microphone MediaStream (Android & Windows).
  Future<MediaStream?> openLocalCallStream({required bool video, bool frontCamera = true}) async {
    final ok = video ? await ensureCameraAndMicPermissions() : await ensureMicrophonePermission();
    if (!ok) return null;
    try {
      final constraints = <String, dynamic>{
        'audio': true,
        'video': video
            ? {
                'facingMode': frontCamera ? 'user' : 'environment',
                'width': {'ideal': 1280},
                'height': {'ideal': 720},
                'frameRate': {'ideal': 30},
              }
            : false,
      };
      return await navigator.mediaDevices.getUserMedia(constraints);
    } catch (_) {
      return null;
    }
  }

  /// Copies a local photo, video, voice, or file into the user's Downloads/DUO folder.
  Future<String?> saveMediaToDownloads(String sourcePath, {String? preferredName}) async {
    try {
      final src = File(sourcePath);
      if (!src.existsSync()) return null;
      final name = (preferredName != null && preferredName.trim().isNotEmpty)
          ? preferredName.trim()
          : sourcePath.split(Platform.pathSeparator).last;
      Directory destDir;
      if (Platform.isAndroid) {
        destDir = Directory('/storage/emulated/0/Download/DUO');
      } else {
        final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? Directory.systemTemp.path;
        destDir = Directory('$home${Platform.pathSeparator}Downloads${Platform.pathSeparator}DUO');
      }
      if (!destDir.existsSync()) {
        destDir.createSync(recursive: true);
      }
      final outPath = '${destDir.path}${Platform.pathSeparator}$name';
      await src.copy(outPath);
      return outPath;
    } catch (_) {
      return null;
    }
  }

  /// Opens a recorded video or file using the OS native hardware player.
  Future<bool> openMediaFile(String path) async {
    try {
      if (!File(path).existsSync()) return false;
      if (Platform.isWindows) {
        await Process.start('cmd', ['/c', 'start', '', path], runInShell: true);
        return true;
      }
      if (Platform.isMacOS) {
        await Process.start('open', [path]);
        return true;
      }
      if (Platform.isLinux) {
        await Process.start('xdg-open', [path]);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> dispose() async {
    await _player.dispose();
    await _recorder.dispose();
  }
}
