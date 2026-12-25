import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Handles microphone voice note recording and playback safely.
/// Both recorder and player are lazily initialized on first interaction so
/// app startup is faster and unit tests run without platform channels.
class VoiceService {
  AudioRecorder? _recorder;
  AudioPlayer? _player;

  final StreamController<PlayerState> _stateController =
      StreamController<PlayerState>.broadcast();
  final StreamController<Duration> _positionController =
      StreamController<Duration>.broadcast();
  final StreamController<Duration> _durationController =
      StreamController<Duration>.broadcast();

  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _playerPosSub;
  StreamSubscription<Duration>? _playerDurSub;

  bool _isRecording = false;
  String? _currentRecordingPath;
  DateTime? _recordingStartedAt;
  String? _playingPath;

  bool get isRecording => _isRecording;
  String? get playingPath => _playingPath;

  Stream<PlayerState> get playerStateStream => _stateController.stream;
  Stream<Duration> get positionStream => _positionController.stream;
  Stream<Duration> get durationStream => _durationController.stream;

  AudioRecorder _ensureRecorder() {
    return _recorder ??= AudioRecorder();
  }

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final created = AudioPlayer();
    _player = created;
    _playerStateSub = created.onPlayerStateChanged.listen((s) {
      if (!_stateController.isClosed) _stateController.add(s);
    });
    _playerPosSub = created.onPositionChanged.listen((p) {
      if (!_positionController.isClosed) _positionController.add(p);
    });
    _playerDurSub = created.onDurationChanged.listen((d) {
      if (!_durationController.isClosed) _durationController.add(d);
    });
    return created;
  }

  Future<bool> hasPermission() async {
    try {
      return await _ensureRecorder().hasPermission();
    } catch (_) {
      return false;
    }
  }

  Future<String?> startRecording() async {
    try {
      final recorder = _ensureRecorder();
      final allowed = await recorder.hasPermission();
      if (!allowed) return null;

      final dir = await getApplicationDocumentsDirectory();
      final notesDir = Directory('${dir.path}/voice_notes');
      if (!await notesDir.exists()) {
        await notesDir.create(recursive: true);
      }

      final filePath =
          '${notesDir.path}/note_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 96000,
          sampleRate: 44100,
        ),
        path: filePath,
      );
      _isRecording = true;
      _currentRecordingPath = filePath;
      _recordingStartedAt = DateTime.now();
      return filePath;
    } catch (_) {
      _isRecording = false;
      _currentRecordingPath = null;
      return null;
    }
  }

  Future<({String path, int durationSeconds})?> stopRecording() async {
    if (!_isRecording) return null;
    try {
      final recordedPath = await _recorder?.stop() ?? _currentRecordingPath;
      final elapsed = _recordingStartedAt == null
          ? 0
          : DateTime.now().difference(_recordingStartedAt!).inSeconds;
      _isRecording = false;
      _currentRecordingPath = null;
      _recordingStartedAt = null;
      if (recordedPath == null || recordedPath.isEmpty) return null;
      return (
        path: recordedPath,
        durationSeconds: elapsed < 1 ? 1 : elapsed,
      );
    } catch (_) {
      _isRecording = false;
      _currentRecordingPath = null;
      _recordingStartedAt = null;
      return null;
    }
  }

  Future<void> cancelRecording() async {
    if (!_isRecording) return;
    final path = _currentRecordingPath;
    try {
      await _recorder?.cancel();
    } catch (_) {}
    _isRecording = false;
    _currentRecordingPath = null;
    _recordingStartedAt = null;
    if (path != null) {
      await deleteFile(path);
    }
  }

  Future<void> togglePlay(String filePath) async {
    try {
      final player = _ensurePlayer();
      if (_playingPath == filePath && player.state == PlayerState.playing) {
        await player.pause();
        return;
      }
      if (_playingPath == filePath && player.state == PlayerState.paused) {
        await player.resume();
        return;
      }
      await player.stop();
      _playingPath = filePath;
      await player.play(DeviceFileSource(filePath));
    } catch (_) {}
  }

  Future<void> stopPlayback() async {
    try {
      await _player?.stop();
      _playingPath = null;
    } catch (_) {}
  }

  Future<void> seek(Duration position) async {
    try {
      await _player?.seek(position);
    } catch (_) {}
  }

  Future<void> deleteFile(String filePath) async {
    try {
      if (_playingPath == filePath) {
        await stopPlayback();
      }
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _playerStateSub?.cancel();
    await _playerPosSub?.cancel();
    await _playerDurSub?.cancel();
    await _stateController.close();
    await _positionController.close();
    await _durationController.close();
    try {
      await _recorder?.dispose();
    } catch (_) {}
    try {
      await _player?.dispose();
    } catch (_) {}
  }
}
