import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:video_player/video_player.dart';
import 'l10n/app_localizations.dart';
import 'auth/auth_service.dart';
import 'locale_notifier.dart';
import 'utils/media_url.dart';
import 'widgets/paper.dart';

final String baseUrl = apiBaseUrl;

class NewPage extends StatefulWidget {
  const NewPage({
    super.key,
    required this.onUnauthorized,
    this.onPostCreated,
    this.initialChallenge,
  });

  final VoidCallback onUnauthorized;
  final VoidCallback? onPostCreated;
  // Défi présélectionné (ex. depuis la carte) à la place du défi global.
  final Map<String, dynamic>? initialChallenge;

  @override
  State<NewPage> createState() => _NewPageState();
}

class _NewPageState extends State<NewPage> {
  CameraController? _controller;
  Future<void>? _initializeControllerFuture;
  // Défis réalisables : global courant + défis de mes groupes actifs.
  List<Map<String, dynamic>> _challenges = [];
  int? _selectedChallengeId;
  bool _showingGlobalChallenges = true;
  String? challengeError;
  bool isUploading = false;
  bool isRecording = false;
  List<CameraDescription> _cameras = [];
  int _currentCameraIndex = 0;
  FlashMode _currentFlashMode = FlashMode.off;
  Timer? _challengeTimer;
  Duration? _remainingChallengeTime;
  Timer? _recordingTimer;
  Duration _recordingDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    fetchChallenges();
    _challengeTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateChallengeTimer(),
    );
  }

  Future<bool> _ensureCapturePermissions({bool needsMicrophone = false}) async {
    final cameraStatus = await Permission.camera.request();
    if (!cameraStatus.isGranted) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.cameraPermissionRequired),
            action: cameraStatus.isPermanentlyDenied
                ? SnackBarAction(
                    label: 'Réglages',
                    onPressed: openAppSettings,
                  )
                : null,
          ),
        );
      }
      return false;
    }

    if (needsMicrophone) {
      final microphoneStatus = await Permission.microphone.request();
      if (!microphoneStatus.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                  'Microphone permission is required to record video'),
              action: microphoneStatus.isPermanentlyDenied
                  ? SnackBarAction(
                      label: 'Réglages',
                      onPressed: openAppSettings,
                    )
                  : null,
            ),
          );
        }
        return false;
      }
    }

    return true;
  }

  Future<void> _initializeCamera() async {
    if (!await _ensureCapturePermissions()) return;

    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        await _setupCameraController(_currentCameraIndex);
      }
    } catch (e) {
      print('Camera not available on this platform: $e');
    }
  }

  Future<void> _setupCameraController(int cameraIndex) async {
    await _controller?.dispose();
    _controller = CameraController(
      _cameras[cameraIndex],
      ResolutionPreset.veryHigh,
      enableAudio: true,
    );
    _initializeControllerFuture = _controller!.initialize();
    if (_currentFlashMode != FlashMode.off) {
      try {
        await _initializeControllerFuture;
        await _controller!.setFlashMode(_currentFlashMode);
      } catch (_) {}
    }
    if (mounted) setState(() {});
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || isRecording) {
      if (_cameras.length < 2) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.onlyOneCamera)),
        );
      }
      return;
    }

    _currentCameraIndex = (_currentCameraIndex + 1) % _cameras.length;
    await _setupCameraController(_currentCameraIndex);
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || isRecording) return;

    try {
      switch (_currentFlashMode) {
        case FlashMode.off:
          _currentFlashMode = FlashMode.auto;
          break;
        case FlashMode.auto:
          _currentFlashMode = FlashMode.always;
          break;
        case FlashMode.always:
          _currentFlashMode = FlashMode.torch;
          break;
        case FlashMode.torch:
          _currentFlashMode = FlashMode.off;
          break;
      }
      await _controller!.setFlashMode(_currentFlashMode);
      setState(() {});
    } catch (e) {
      print('Erreur lors du changement de flash: $e');
    }
  }

  IconData _getFlashIcon() {
    switch (_currentFlashMode) {
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.torch:
        return Icons.flashlight_on;
    }
  }

  Future<void> fetchChallenges() async {
    try {
      final authService = AuthService();
      final token = await authService.getAccessToken();

      if (token == null) {
        if (mounted) {
          widget.onUnauthorized();
        }
        return;
      }

      final response = await http.get(
        Uri.parse('$baseUrl/challenges/available'),
        headers: {'Authorization': 'Bearer $token', ...localeHeaders()},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List<dynamic>;
        if (!mounted) return;
        setState(() {
          _challenges =
              data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          final scopedChallenges = _challenges
              .where((challenge) => _isGlobalChallenge(challenge))
              .toList();
          _selectedChallengeId = scopedChallenges.isNotEmpty
              ? scopedChallenges.first['id'] as int
              : (_challenges.isNotEmpty
                  ? _challenges.first['id'] as int
                  : null);
          final initial = widget.initialChallenge;
          if (initial != null) {
            // Les défis de la carte ne sont pas dans /challenges/available.
            _challenges.removeWhere((c) => c['id'] == initial['id']);
            _challenges.insert(0, {...initial, 'group': null});
            _selectedChallengeId = initial['id'] as int;
            _showingGlobalChallenges = true;
          }
          challengeError = null;
        });
        _updateChallengeTimer();
      } else if (response.statusCode == 401) {
        if (mounted) {
          widget.onUnauthorized();
        }
      } else {
        if (mounted) {
          final l10n = AppLocalizations.of(context)!;
          setState(() => challengeError = l10n
              .serverError('${response.statusCode}')
              .replaceAll('{code}', '${response.statusCode}'));
        }
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        setState(() => challengeError = l10n.connectionError('$e'));
      }
    }
  }

  String _challengeLabel(Map<String, dynamic> c, AppLocalizations l10n) {
    final title = c['title']?.toString() ?? '';
    final group = c['group'];
    if (group is Map && group['name'] != null) {
      return '${l10n.feedFriendChallenge} · ${group['name']} · $title';
    }
    return '${l10n.feedGlobalChallenge} · $title';
  }

  bool _isGlobalChallenge(Map<String, dynamic> challenge) {
    return challenge['group'] == null;
  }

  bool get _selectedChallengeCompleted {
    final selected = _challenges.where(
      (challenge) => challenge['id'] == _selectedChallengeId,
    );
    return selected.isNotEmpty && selected.first['completed'] == true;
  }

  List<Map<String, dynamic>> _challengesForCurrentScope() {
    return _challenges
        .where((challenge) =>
            _isGlobalChallenge(challenge) == _showingGlobalChallenges)
        .toList();
  }

  bool get _hasFriendChallenges =>
      _challenges.any((challenge) => !_isGlobalChallenge(challenge));

  Future<void> _selectChallengeScope(
    BuildContext context,
    AppLocalizations l10n,
    bool showGlobal,
  ) async {
    if (!showGlobal && !_hasFriendChallenges) return;

    if (_showingGlobalChallenges == showGlobal) {
      await _openChallengeMenu(context, l10n);
      return;
    }

    final scopedChallenges = _challenges
        .where((challenge) => _isGlobalChallenge(challenge) == showGlobal)
        .toList();
    setState(() {
      _showingGlobalChallenges = showGlobal;
      _selectedChallengeId = scopedChallenges.isNotEmpty
          ? scopedChallenges.first['id'] as int
          : null;
    });
    _updateChallengeTimer();
  }

  Future<void> _openChallengeMenu(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final selectedId = await showMenu<int>(
      context: context,
      color: const Color(0xFFF3D7B2),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      position: RelativeRect.fromLTRB(
        offset.dx,
        offset.dy + renderBox.size.height,
        offset.dx + renderBox.size.width,
        0,
      ),
      items: _challengesForCurrentScope()
          .map(
            (challenge) => PopupMenuItem<int>(
              value: challenge['id'] as int,
              child: Text(
                _challengeLabel(challenge, l10n),
                style: const TextStyle(color: Color(0xFF3B2A21)),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
    );

    if (selectedId != null) {
      setState(() => _selectedChallengeId = selectedId);
      _updateChallengeTimer();
    }
  }

  void _updateChallengeTimer() {
    final selected = _challenges.where(
      (challenge) => challenge['id'] == _selectedChallengeId,
    );
    final endsAt = selected.isEmpty
        ? null
        : DateTime.tryParse(selected.first['endsAt']?.toString() ?? '')
            ?.toLocal();
    final remaining = endsAt?.difference(DateTime.now());
    if (!mounted) return;
    setState(() {
      _remainingChallengeTime =
          remaining != null && !remaining.isNegative ? remaining : null;
    });
  }

  String _formatRemaining(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${hours}h ${minutes}m ${seconds}s';
  }

  Future<void> _uploadMedia(String filePath, {required bool isVideo}) async {
    final l10n = AppLocalizations.of(context)!;

    try {
      setState(() => isUploading = true);

      final mediaFile = File(filePath);
      if (!await mediaFile.exists() || await mediaFile.length() == 0) {
        throw StateError('The captured media file is missing or empty');
      }

      final authService = AuthService();
      final token = await authService.getAccessToken();

      if (token == null) {
        if (!mounted) return;
        widget.onUnauthorized();
        return;
      }

      final request =
          http.MultipartRequest('POST', Uri.parse('$baseUrl/posts'));

      request.headers['Authorization'] = 'Bearer $token';
      request.headers.addAll(localeHeaders());
      request.files.add(await http.MultipartFile.fromPath(
        'file',
        filePath,
        filename: filePath.split(Platform.pathSeparator).last,
      ));
      if (_selectedChallengeId != null) {
        request.fields['challengeId'] = _selectedChallengeId.toString();
      }

      final response = await request.send().timeout(const Duration(minutes: 5));
      final responseBody = await response.stream.bytesToString();

      print('Upload response status: ${response.statusCode}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (mounted) {
          setState(() {
            _challenges = _challenges.map((challenge) {
              if (challenge['id'] == _selectedChallengeId) {
                return {...challenge, 'completed': true};
              }
              return challenge;
            }).toList();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isVideo ? l10n.videoSentToFeed : l10n.photoSentToFeed,
              ),
            ),
          );
          widget.onPostCreated?.call();
        }
      } else if (response.statusCode == 401) {
        if (mounted) {
          widget.onUnauthorized();
        }
      } else {
        final serverMessage = _serverErrorMessage(responseBody);
        print('Error uploading media: ${response.statusCode} - $responseBody');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(serverMessage ??
                  (isVideo ? l10n.errorSendingVideo : l10n.errorSendingPhoto)),
            ),
          );
        }
      }
    } catch (e) {
      print('Exception during upload: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isVideo ? l10n.errorSendingVideo : l10n.errorSendingPhoto,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isUploading = false);
      }
    }
  }

  String? _serverErrorMessage(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['message'];
        if (message is List) return message.join(', ');
        if (message is String && message.isNotEmpty) return message;
      }
    } catch (_) {}
    return null;
  }

  Future<void> takeAndUploadPicture() async {
    final l10n = AppLocalizations.of(context)!;

    if (_selectedChallengeCompleted) {
      _showChallengeAlreadyCompletedBanner(l10n);
      return;
    }

    if (_controller == null) {
      if (!await _ensureCapturePermissions()) return;
      await _initializeCamera();
      if (!mounted) return;
      if (_controller == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.cameraNotAvailable)),
        );
        return;
      }
    }

    try {
      await _initializeControllerFuture;
      final image = await _controller!.takePicture();
      if (await _showMediaPreview(image.path, isVideo: false)) {
        await _uploadMedia(image.path, isVideo: false);
      }
    } catch (e) {
      print('Exception during photo capture: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorSendingPhoto)),
        );
      }
    }
  }

  void _startRecordingTimer() {
    _recordingDuration = Duration.zero;
    _recordingTimer?.cancel();
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _recordingDuration += const Duration(seconds: 1);
        });
      }
    });
  }

  void _stopRecordingTimer() {
    _recordingTimer?.cancel();
    _recordingTimer = null;
    _recordingDuration = Duration.zero;
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _startVideoRecording() async {
    final l10n = AppLocalizations.of(context)!;

    if (isUploading || isRecording || _selectedChallengeCompleted) return;

    if (!await _ensureCapturePermissions(needsMicrophone: true)) return;

    if (_controller == null || !_controller!.value.isInitialized) {
      await _initializeCamera();
    }

    if (!mounted) return;
    if (_controller == null || !_controller!.value.isInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cameraNotAvailable)),
      );
      return;
    }

    try {
      await _controller!.startVideoRecording();
      _startRecordingTimer();
      if (mounted) setState(() => isRecording = true);
    } catch (e) {
      print('Exception during video recording: $e');
      _stopRecordingTimer();
      if (mounted) {
        setState(() => isRecording = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorSendingVideo)),
        );
      }
    }
  }

  Future<void> _stopVideoRecording() async {
    if (!isRecording || _controller == null) return;

    try {
      final video = await _controller!.stopVideoRecording();
      _stopRecordingTimer();
      if (mounted) setState(() => isRecording = false);
      if (await _showMediaPreview(video.path, isVideo: true)) {
        await _uploadMedia(video.path, isVideo: true);
      }
    } catch (e) {
      print('Exception while stopping video recording: $e');
      _stopRecordingTimer();
      if (mounted) {
        setState(() => isRecording = false);
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorSendingVideo)),
        );
      }
    }
  }

  Future<bool> _showMediaPreview(String filePath,
      {required bool isVideo}) async {
    if (!mounted) return false;
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => _MediaPreviewDialog(
            filePath: filePath,
            isVideo: isVideo,
          ),
        ) ??
        false;
  }

  @override
  void dispose() {
    _challengeTimer?.cancel();
    _recordingTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Widget _buildChallengePicker(AppLocalizations l10n) {
    if (challengeError != null) {
      return Text(
        challengeError!,
        style: TextStyle(fontSize: 14, color: context.paper.danger),
        textAlign: TextAlign.center,
      );
    }
    if (_challenges.isEmpty) {
      return Text(
        l10n.loadingChallenge,
        style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: context.paper.ink),
        textAlign: TextAlign.center,
      );
    }

    final selected = _challenges.firstWhere(
      (c) => c['id'] == _selectedChallengeId,
      orElse: () => _challenges.first,
    );
    final title = selected['title']?.toString() ?? '';
    final description = selected['description']?.toString() ?? '';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Builder(
          builder: (filterContext) {
            Widget scopeButton({
              required String label,
              required bool selected,
              required bool enabled,
              required bool isGlobal,
            }) {
              return OutlinedButton(
                onPressed: enabled
                    ? () => _selectChallengeScope(
                          filterContext,
                          l10n,
                          isGlobal,
                        )
                    : null,
                style: ButtonStyle(
                  minimumSize: const WidgetStatePropertyAll(Size(0, 34)),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 16),
                  ),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (states) {
                      if (states.contains(WidgetState.disabled)) {
                        return Colors.grey;
                      }
                      return selected ? Colors.white : const Color(0xFF3B2A21);
                    },
                  ),
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) {
                      if (states.contains(WidgetState.disabled)) {
                        return Colors.grey.shade300;
                      }
                      return selected ? const Color(0xFF3B2A21) : null;
                    },
                  ),
                  side: WidgetStateProperty.resolveWith(
                    (states) {
                      if (states.contains(WidgetState.disabled)) {
                        return BorderSide(color: Colors.grey.shade400);
                      }
                      return const BorderSide(color: Color(0xFF3B2A21));
                    },
                  ),
                ),
                child: Text(label, style: const TextStyle(fontSize: 13)),
              );
            }

            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                scopeButton(
                  label: l10n.feedGlobalChallenge,
                  selected: _showingGlobalChallenges,
                  enabled: true,
                  isGlobal: true,
                ),
                const SizedBox(width: 4),
                scopeButton(
                  label: l10n.feedFriendChallenge,
                  selected: !_showingGlobalChallenges,
                  enabled: _hasFriendChallenges,
                  isGlobal: false,
                ),
              ],
            );
          },
        ),
        if (title.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF3B2A21),
            ),
            textAlign: TextAlign.center,
          ),
        ],
        if (description.isNotEmpty)
          Text(
            description,
            style: TextStyle(fontSize: 14, color: context.paper.inkMuted),
            textAlign: TextAlign.center,
          ),
        if (_remainingChallengeTime != null) ...[
          const SizedBox(height: 8),
          Text(
            'Temps restant : ${_formatRemaining(_remainingChallengeTime!)}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: context.paper.accent,
            ),
          ),
        ],
        if (_selectedChallengeCompleted) ...[
          const SizedBox(height: 8),
          Text(
            l10n.challengeAlreadyCompleted,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFFB85C38),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * 0.42,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: _buildChallengePicker(l10n),
                ),
              );
            },
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                color: Colors.black,
              ),
              clipBehavior: Clip.hardEdge,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _controller == null
                      ? Center(
                          child: Text(
                            l10n.cameraOnlyMobile,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        )
                      : FutureBuilder<void>(
                          future: _initializeControllerFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.done) {
                              return CameraPreview(_controller!);
                            }
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          },
                        ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        FloatingActionButton(
                          heroTag: 'flash',
                          onPressed: _toggleFlash,
                          backgroundColor: const Color(0xFF195A3B),
                          foregroundColor: Colors.white,
                          child: Icon(_getFlashIcon()),
                        ),
                        SizedBox(
                          width: 88,
                          height: 88,
                          child: GestureDetector(
                            onTap: isUploading
                                ? null
                                : _selectedChallengeCompleted
                                    ? () =>
                                        _showChallengeAlreadyCompletedBanner(
                                            l10n)
                                    : takeAndUploadPicture,
                            onLongPressStart: isUploading
                                ? null
                                : _selectedChallengeCompleted
                                    ? (_) =>
                                        _showChallengeAlreadyCompletedBanner(
                                            l10n)
                                    : (_) => _startVideoRecording(),
                            onLongPressEnd: isUploading
                                ? null
                                : (_) => _stopVideoRecording(),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                      isRecording ? Colors.red : Colors.white,
                                  width: 4,
                                ),
                              ),
                              child: Center(
                                child: isUploading
                                    ? const CircularProgressIndicator(
                                        color: Color(0xFFFFE500),
                                        strokeWidth: 3,
                                      )
                                    : AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        width: isRecording ? 34 : 62,
                                        height: isRecording ? 34 : 62,
                                        decoration: BoxDecoration(
                                          color: isRecording
                                              ? Colors.red
                                              : Colors.white,
                                          shape: isRecording
                                              ? BoxShape.rectangle
                                              : BoxShape.circle,
                                          borderRadius: isRecording
                                              ? BorderRadius.circular(8)
                                              : null,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        FloatingActionButton(
                          heroTag: 'flip',
                          onPressed: _cameras.length > 1 ? _switchCamera : null,
                          backgroundColor: const Color(0xFF195A3B),
                          foregroundColor: Colors.white,
                          child: const Icon(Icons.flip_camera_ios),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showChallengeAlreadyCompletedBanner(AppLocalizations l10n) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.block, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.challengeAlreadyCompleted,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFC62828),
          behavior: SnackBarBehavior.fixed,
          duration: const Duration(seconds: 3),
        ),
      );
  }
}

class _MediaPreviewDialog extends StatefulWidget {
  const _MediaPreviewDialog({required this.filePath, required this.isVideo});

  final String filePath;
  final bool isVideo;

  @override
  State<_MediaPreviewDialog> createState() => _MediaPreviewDialogState();
}

class _MediaPreviewDialogState extends State<_MediaPreviewDialog> {
  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    if (widget.isVideo) {
      _videoController = VideoPlayerController.file(File(widget.filePath))
        ..initialize().then((_) {
          if (!mounted) return;
          _videoController!
            ..setLooping(true)
            ..play();
          setState(() {});
        });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final videoController = _videoController;
    final videoReady = videoController?.value.isInitialized == true;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(l10n.previewMedia),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 600),
        child: widget.isVideo
            ? videoReady
                ? AspectRatio(
                    aspectRatio: videoController!.value.aspectRatio,
                    child: VideoPlayer(videoController),
                  )
                : const SizedBox(
                    height: 220,
                    child: Center(child: CircularProgressIndicator()),
                  )
            : Image.file(File(widget.filePath), fit: BoxFit.contain),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.retakeMedia),
        ),
        FilledButton(
          onPressed: videoReady || !widget.isVideo
              ? () => Navigator.pop(context, true)
              : null,
          child: Text(l10n.publishMedia),
        ),
      ],
    );
  }
}
