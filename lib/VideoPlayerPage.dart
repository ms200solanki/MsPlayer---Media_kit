// Video_Player:

/*
import 'dart:async';
import 'dart:io';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:video_player/video_player.dart';
import 'package:volume_controller/volume_controller.dart';

import 'main.dart';

class CustomVLCPlayer extends StatefulWidget
{

  int index;
  CustomVLCPlayer(this.index, {super.key});

  @override
  State<CustomVLCPlayer> createState() => _CustomVLCPlayerState();
}

class _CustomVLCPlayerState extends State<CustomVLCPlayer> with WidgetsBindingObserver
{
  late VideoPlayerController _controller;
  bool _showControls = true;

  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  bool _hasExited = false;

  bool _isFullscreen = true;
  bool fullscreendisable = true;

  bool showoverlaynext = false;
  bool showoverlayback = false;

  int sec = 0;
  int to = 0;

  double _currentVolume = 0.5;
  double _brightness = 0.5;

  Timer? _throttleTimer;
  Timer? _throttleBrightnessTimer;


  bool hideb = false;
  bool hidev = false;

  @override
  void initState()
  {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _showControls = false;

    _initializeAndPlay(widget.index);

    VolumeController().showSystemUI = false; // Optional: hides system volume UI
    VolumeController().getVolume().then((volume) {
      setState(() {
        _currentVolume = volume;
      });
    });

  }

  void _initializeAndPlay(int newIndex)
  {
    _controller = VideoPlayerController.file(File(MainPage.videoFiles[newIndex].path));

    _controller.initialize().then((_) {
      _controller.play();

      setState(() {
        _currentPosition = Duration.zero;
        _totalDuration = _controller.value.duration;
        _showControls = false; // ✅ Force controls visible when video starts
      });

      // ✅ Reset the hide timer cleanly
      _hideControlsAfterDelay();
      _ControlsAfterDelay();
    });

    _controller.addListener(() {
      if (_controller.value.isInitialized) {
        setState(() {
          _currentPosition = _controller.value.position;
          _totalDuration = _controller.value.duration;
        });

        if (_controller.value.position >= _controller.value.duration &&
            !_controller.value.isPlaying &&
            !_hasExited) {
          _hasExited = true;
          _isFullscreen = true;

          // ✅ Call the async handler
          _handleAutoBack();
        }
      }
    });
  }

  Future<void> _handleAutoBack() async
  {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);


    if (mounted) Navigator.of(context).pop();
  }

  bool isseak = false;
  Timer? _seekHideTimer;
  Timer? _controlHideTimer;

  void _hideControlsAfterDelay()
  async {

    _seekHideTimer?.cancel();
    _seekHideTimer = Timer(Duration(milliseconds: 800), () {
      _hideseek(); // For showing seek UI like <<10 or >>10
    });

    _controlHideTimer?.cancel();
    _controlHideTimer = Timer(Duration(seconds: 3), () async {
      if (mounted && _controller.value.isPlaying && isseak) {
        setState(() {
          _showControls = false;
        });
      }
    });

  }

  Timer? _hideTimer;
  void _ControlsAfterDelay()
  {
    _hideTimer?.cancel();
    _hideTimer = Timer(Duration(seconds: 3), () async {
      if (mounted && _controller.value.isPlaying) {
        setState(() {
          _showControls = false;
        });

      }
    });

  }

  void _hideseek()
  {
    if (showoverlaynext == true || showoverlayback == true)
    {
      setState(() {
        showoverlaynext = false;
        showoverlayback = false;
        to = 0;
      });
    }
  }

  @override
  void dispose()
  {
    ScreenBrightness().resetScreenBrightness();
    WidgetsBinding.instance.removeObserver(this);
    _seekHideTimer!.cancel();
    _controlHideTimer!.cancel();
    _controller.dispose();

    _isFullscreen = true;
    // Restore portrait & system UI
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    super.dispose();
  }

  Future<void> _toggleControls()
  async {

    setState(() => _showControls = !_showControls);
    if (_showControls)
    {
      _ControlsAfterDelay();
    }

  }

  String _formatDuration(Duration duration)
  {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    final twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return '${duration.inHours > 0 ? '${twoDigits(duration.inHours)}:' : ''}$twoDigitMinutes:$twoDigitSeconds';
  }

  // void _onVerticalDragUpdate(DragUpdateDetails details)
  // {
  //   final screenWidth = MediaQuery.of(context).size.width;
  //   final touchX = details.globalPosition.dx;
  //
  //   if (touchX > screenWidth * 0.3)
  //   {
  //     // 🐢 Limit delta speed
  //     double delta = details.delta.dy.clamp(-10.0, 10.0) * -0.0025;
  //
  //     // 🎚 Clamp and calculate new volume
  //     double newVolume = (_currentVolume + delta).clamp(0.0, 1.0);
  //
  //     // 🔄 Live UI update
  //     setState(() {
  //       _currentVolume = newVolume;
  //     });
  //
  //     // ⏱ Throttled system volume update
  //     if (_throttleTimer == null || !_throttleTimer!.isActive) {
  //       _throttleTimer = Timer(Duration(milliseconds: 100), () {
  //         VolumeController().setVolume(_currentVolume);
  //       });
  //     }
  //   }
  //
  // }


  void _onVerticalDragUpdate(DragUpdateDetails details)
  {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    final touchX = details.globalPosition.dx;
    final touchY = details.globalPosition.dy;

    final dx = details.delta.dx;
    final dy = details.delta.dy;


    if (dx.abs() > 2 || dy.abs() < 4) return;

    // ⛔ Ignore top/bottom 10% of screen
    if (touchY < screenHeight * 0.1 || touchY > screenHeight * 0.9) return;

    // 🎚 Clamp swipe delta
    double delta = dy.clamp(-10.0, 10.0) * -0.0025;

    // 👉 RIGHT SIDE — Volume
    if (touchX > screenWidth * 0.7)
    {
      double newVolume = (_currentVolume + delta).clamp(0.0, 1.0);
      setState(()
      {
        _currentVolume = newVolume;
        hidev = true;
        hideb = false;
      });



      if (_throttleTimer == null || !_throttleTimer!.isActive) {
        _throttleTimer = Timer(Duration(milliseconds: 100), () {
          VolumeController().setVolume(_currentVolume);
        });
      }
    }
    // 👈 LEFT SIDE — Brightness
    else if (touchX < screenWidth * 0.3)
    {
      double newBrightness = (_brightness + delta).clamp(0.0, 1.0);
      setState(() {
        _brightness = newBrightness;
        hideb = true;
        hidev = false;
      });

      if (_throttleBrightnessTimer == null || !_throttleBrightnessTimer!.isActive) {
        _throttleBrightnessTimer = Timer(Duration(milliseconds: 100), () {
          _setBrightness(_brightness);
        });
      }
    }

  }

  Future<void> _setBrightness(double value) async
  {
    await ScreenBrightness().setScreenBrightness(value);
    setState(() {
      _brightness = value;
    });
  }

  Duration _latestSeekPosition = Duration.zero;

  String st = '';

  bool _isSeekingGesture = false;
  bool _gestureLocked = false;

  Offset? _startDragOffset;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state)
  {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive)
    {
      // Direct and instant pause
      _controller.pause(); // ya audioPlayer.pause();
      if (mounted) {
        setState(() {}); // Force rebuild so that .value.isPlaying is reflected in UI
      }
    }
    else if (state == AppLifecycleState.resumed)
    {
      // App foreground me wapas aayi
      print("App is in foreground");
      _hideControlsAfterDelay();
    } else if (state == AppLifecycleState.inactive)
    {
      // Tab switch ya lock screen
      print("App is inactive");
      _controller.pause(); // ya audioPlayer.pause();
      if (mounted) {
        setState(() {}); // Force rebuild so that .value.isPlaying is reflected in UI
      }
    } else if (state == AppLifecycleState.detached)
    {
      // App destroy hone wali hai
      print("App is detached");

      _controller.pause(); // ya audioPlayer.pause();
      if (mounted) {
        setState(() {}); // Force rebuild so that .value.isPlaying is reflected in UI
      }
    }
  }

  @override
  Widget build(BuildContext context)
  {
    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;

    return WillPopScope(child: Scaffold(
      backgroundColor: Colors.black87,
      body: Stack(
        children: [
          Stack(children: [GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleControls,
            onDoubleTapDown: (details)
            {
              final screenWidth = MediaQuery.of(context).size.width;
              final dx = details.globalPosition.dx;

              if (dx < screenWidth / 2)
              {
                showoverlayback = true;
                sec = 10;
                to = to+sec;
                // Left side double tap: rewind 10 seconds
                final newPosition = _controller.value.position - const Duration(seconds: 10);
                _controller.seekTo(newPosition < Duration.zero ? Duration.zero : newPosition);

              }
              else
              {
                showoverlaynext = true;
                sec = 10;
                to = to+sec;
                // Right side double tap: forward 10 seconds
                final maxPosition = _controller.value.duration;
                final newPosition = _controller.value.position + const Duration(seconds: 10);
                _controller.seekTo(newPosition > maxPosition ? maxPosition : newPosition);

              }

              setState(() {
                _showControls = true;
                st = '';
              });

              isseak = true;
              _hideControlsAfterDelay();

            },
            onHorizontalDragStart: (details)
            {
              _startDragOffset = details.globalPosition;
              _isSeekingGesture = false;
              _gestureLocked = false;
            },
            onHorizontalDragUpdate: (details)
            {
              if (_gestureLocked) {
                if (!_isSeekingGesture) return; // Gesture locked to something else (non-horizontal)
              } else {
                final dx = (details.globalPosition.dx - _startDragOffset!.dx).abs();
                final dy = (details.globalPosition.dy - _startDragOffset!.dy).abs();

                if (dx > 10) {
                  if (dy < 5) {
                    // Horizontal swipe confirmed
                    _isSeekingGesture = true;
                  }
                  _gestureLocked = true; // Lock direction
                } else if (dy > 10) {
                  // Not a horizontal gesture, lock and ignore
                  _gestureLocked = true;
                  _isSeekingGesture = false;
                  return;
                } else {
                  return; // still not enough movement to judge
                }
              }

              // Only horizontal seeking allowed from here
              final dx = details.primaryDelta ?? 0.0;

              final currentPosition = _controller.value.position;
              final videoDuration = _controller.value.duration;

              final seekOffset = Duration(milliseconds: (dx * 200).toInt());
              var newPosition = currentPosition + seekOffset;

              if (newPosition < Duration.zero) {
                newPosition = Duration.zero;
              } else if (newPosition > videoDuration) {
                newPosition = videoDuration;
              }

              _latestSeekPosition = newPosition;
              isseak = true;

              if (seekOffset.inMilliseconds > 0) {
                showoverlaynext = true;
                showoverlayback = false;
              } else {
                showoverlayback = true;
                showoverlaynext = false;
              }

              _controller.seekTo(newPosition);
              _hideControlsAfterDelay();

              setState(() {
                st = 'seak';
              });
            },
            onHorizontalDragEnd: (details)
            {
              _isSeekingGesture = false;
              _gestureLocked = false;
              _startDragOffset = null;
            },
            onVerticalDragUpdate: _onVerticalDragUpdate,
            onVerticalDragEnd: (_)
            {
              setState(() {
                hidev = false;
                hideb = false;
              });
            },
            onVerticalDragCancel: ()
            {
              setState(() {
                hidev = false;
                hideb = false;
              });
            },
            child: OrientationBuilder(
              builder: (context, orientation) {
                return _controller.value.isInitialized
                    ? Center(
                  child: AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: VideoPlayer(_controller),
                  ),
                )
                    : const Center(child: Text(''));
              },
            ),
          ),isPortrait ? SizedBox() : Align(alignment: Alignment.bottomRight,child: Container(height: MediaQuery.of(context).size.height,width: Preferences.preferences!.getDouble('hights')!.toDouble()-15,color: Colors.transparent,),),Align(alignment: Alignment.topCenter,child: Container(height: Preferences.preferences!.getDouble('hights')!.toDouble()-15,width: MediaQuery.of(context).size.width,color: Colors.transparent,),),],),
          if (showoverlaynext)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.fast_forward, color: Colors.white, size: 28),
                    const SizedBox(width: 8),
                    st == 'seak' ? Text(
                      '+${_formatDuration(_latestSeekPosition)}',
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                    ) : Text(
                      '+$to sec',
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                    ),
                  ],
                ),
              ),
            ),
          if (showoverlayback)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.fast_rewind, color: Colors.white, size: 28),
                    const SizedBox(width: 8),
                    st == 'seak' ? Text(
                      '+${_formatDuration(_latestSeekPosition)}',
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                    ) : Text(
                      '+$to sec',
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                    ),
                  ],
                ),
              ),
            ),
          // Don't wrap this in OrientationBuilder unless necessary
          if (_showControls)
            _buildControlsOverlay(MediaQuery.of(context).orientation == Orientation.landscape),
          Center(child: Column(mainAxisAlignment: MainAxisAlignment.center,children: [Row(mainAxisAlignment: MainAxisAlignment.spaceAround,children: [hidev == false ? SizedBox() : Padding(padding: EdgeInsets.only(right: 15),child: Icon(Icons.volume_up,),),hideb == false ? SizedBox() : Padding(padding: EdgeInsets.only(left: 15),child: Icon(Icons.brightness_4),),],),SizedBox(height: 12,),Row(mainAxisAlignment: MainAxisAlignment.spaceAround,children: [hidev == false ? SizedBox() : RotatedBox(
            quarterTurns: 3, // 90 degrees clockwise
            child: SizedBox(
              height: 10,
              width: 120,
              child: LinearProgressIndicator(value: _currentVolume,borderRadius: BorderRadius.all(Radius.circular(10),),color: Colors.white,),
            ),
          ),hideb == false ? SizedBox() : RotatedBox(
            quarterTurns: 3, // 90 degrees clockwise
            child: SizedBox(height: 10,width: 120,child: LinearProgressIndicator(value: _brightness,borderRadius: BorderRadius.all(Radius.circular(10)),color: Colors.white,),),
          ),],),SizedBox(height: 10,),Row(mainAxisAlignment: MainAxisAlignment.spaceAround,children: [hidev == false ? SizedBox() : Text('${(_currentVolume * 100).toInt()}'),hideb == false ? SizedBox() : Text('${(_brightness * 100).toInt()}'),],),],),),
          isPortrait ? Align(alignment: Alignment.bottomCenter,child: Container(color: Colors.transparent,height: Preferences.preferences!.getDouble('hight')!.toDouble(),),) : Align(alignment: Alignment.bottomRight,child: Container(width: Preferences.preferences!.getDouble('hight')!.toDouble(),color: Colors.transparent,height: MediaQuery.of(context).size.height,alignment: Alignment.topCenter,child: Text(''),),),
        ],
      ),
    ), onWillPop: _onWillPop);
  }


  Widget _buildControlsOverlay(bool isLandscape)
  {
    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;

    return SafeArea(child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppBar(
          title: Text('${MainPage.videoFiles[widget.index].path.split('/').last}', style: TextStyle(color: Colors.white)),
          centerTitle: true,
          iconTheme: IconThemeData(color: Colors.white),
          backgroundColor: Colors.black12,actions: [Padding(padding: isPortrait ? EdgeInsets.only() : EdgeInsets.only(right: Preferences.preferences!.getDouble('hight')!.toDouble()),child: IconButton(onPressed: () {

          final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
          final Offset customOffset = Offset(overlay.size.width - 125, kToolbarHeight + 20); // adjust here
          showSpeedPopupMenu(context, customOffset);
          setState(() { });
        }, icon: Icon(Icons.speed,color: Colors.white,)),),],
        ),
        Column(
            children: [Padding(padding: isPortrait ? EdgeInsets.only(left: 15,right: 15) : EdgeInsets.only(left: 45,right: 45),child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(_formatDuration(_currentPosition), style: TextStyle(color: Colors.white, fontSize: 12),),Text(_formatDuration(_totalDuration), style: TextStyle(color: Colors.white, fontSize: 12),),],),),SliderTheme(data: SliderTheme.of(context).copyWith(
              trackHeight: 0.5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
            ),child: Padding(padding: isPortrait ? EdgeInsets.only() : EdgeInsets.only(left: 30,right: 30),child: Slider(
              activeColor: Colors.orange,
              inactiveColor: Colors.white38,
              min: 0,
              max: _totalDuration.inMilliseconds > 0
                  ? _totalDuration.inMilliseconds.toDouble()
                  : 1.0,
              value: _currentPosition.inMilliseconds.clamp(
                0,
                _totalDuration.inMilliseconds > 0
                    ? _totalDuration.inMilliseconds
                    : 1,
              ).toDouble(),
              onChanged: (value) {
                _controller.seekTo(Duration(milliseconds: value.toInt()));
                _ControlsAfterDelay();
              },
            ),)
            ),Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  onPressed: () {

                    setState(() {
                      if(fullscreendisable == true)
                      {
                        fullscreendisable = false;
                      }
                      else
                      {
                        fullscreendisable = true;
                      }

                      _ControlsAfterDelay();
                    });

                  },
                  icon: Icon( fullscreendisable == true ? Icons.screen_lock_rotation : Icons.screen_lock_portrait_rounded, color: Colors.white),
                ),
                IconButton(
                  icon: Icon(Icons.skip_previous, color: Colors.white, size: 30),
                  onPressed: _playPrevious,
                ),
                IconButton(
                  icon: Icon(
                    _controller.value.isPlaying ? Icons.pause_circle_outline : Icons.play_circle_outline,
                    color: Colors.white,
                    size: 50,
                  ),
                  onPressed: () {
                    setState(() {
                      _controller.value.isPlaying ? _controller.pause() : _controller.play();
                      _ControlsAfterDelay();
                    });
                  },
                ),
                IconButton(
                  icon: Icon(Icons.skip_next, color: Colors.white, size: 30),
                  onPressed: _playNext,
                ),
                IconButton(
                  onPressed: () {

                    if(fullscreendisable == false)
                    {

                    }
                    else
                    {
                      _toggleFullscreen();
                    }
                    setState(() {
                      _ControlsAfterDelay();
                    });

                  },
                  icon: Icon(_isFullscreen ? Icons.fullscreen : Icons.fullscreen_exit, color: Colors.white),
                ),
              ],
            ),Container(height: !isPortrait ? 0 : Preferences.preferences?.getDouble('hights'),),]
        ),
      ],
    ),);
  }

  Future<bool> _onWillPop() async
  {
    // Restore portrait first
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    return true; // allow pop
  }

  void _playPrevious()
  {
    if (widget.index > 0) {
      _controller.pause();
      _controller.dispose().then((_) {
        setState(() {
          widget.index--;
          _initializeAndPlay(widget.index);
        });
      });
    }
  }

  void _playNext()
  {
    if (widget.index < MainPage.videoFiles.length - 1) {
      _controller.pause();
      _controller.dispose().then((_) {
        setState(() {
          widget.index++;
          _initializeAndPlay(widget.index);
        });
      });
    }
  }

  void _toggleFullscreen()
  {
    setState(() {
      if (_isFullscreen) {
        _isFullscreen = false;
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      } else {
        _isFullscreen = true;
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
      }

    });
  }

  void showSpeedPopupMenu(BuildContext context, Offset position) async
  {
    final result = await showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx + 1,
        position.dy + 1,
      ),
      items: [
        PopupMenuItem<int>(value: 0, child: Text("0.5"),onTap: () {
          _controller.setPlaybackSpeed(0.5);
        },),
        PopupMenuItem<int>(value: 1, child: Text("Default"),onTap: () {
          _controller.setPlaybackSpeed(1.0);
        },),
        PopupMenuItem<int>(value: 2, child: Text("1.5"),onTap: () {
          _controller.setPlaybackSpeed(1.5);
        },),
        PopupMenuItem<int>(value: 3, child: Text("2.0"),onTap: () {
          _controller.setPlaybackSpeed(2.0);
        },),
        PopupMenuItem<int>(value: 4, child: Text("2.5"),onTap: () {
          _controller.setPlaybackSpeed(2.5);
        },),
        PopupMenuItem<int>(value: 5, child: Text("3.0"),onTap: () {
          _controller.setPlaybackSpeed(3.0);
        },)
      ],
    );

    if (result != null) {
      print("Selected option: $result");
    }
  }

}


*/

// Media_kit:

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:slide_to_act/slide_to_act.dart';
import 'package:volume_controller/volume_controller.dart';

import 'main.dart';

class VideoPlayerScreen extends StatefulWidget
{
  final String filePath;

  const VideoPlayerScreen({super.key, required this.filePath});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> with WidgetsBindingObserver
{
  late Player _player;
  late VideoController _controller;

  bool isplay = true;
  bool _showControls = true;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  double _sliderValue = 0;

  bool isDragging = false;


  bool playing = true;

  AudioTrack? _currentAudioTrack;

  bool disableaudio = false;


  @override
  void initState()
  {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _showControls = false;

    _player = Player();
    _controller = VideoController(_player);

    final uri = Uri.file(widget.filePath).toString();
    _player.setSubtitleTrack(SubtitleTrack.no());
    _player.open(Media(uri));

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // थोड़ा delay ताकि tracks load हो जाएं
      await Future.delayed(Duration(milliseconds: 500));

      final audioTracks = _player.state.tracks.audio
          .where((track) => track.id != 'auto' && track.id != 'no')
          .toList();

      if (audioTracks.isNotEmpty) {
        _currentAudioTrack = audioTracks.first;
        await _player.setAudioTrack(_currentAudioTrack!);
        print("Init selected track:\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n ${_currentAudioTrack?.id}");
        setState(() {}); // UI refresh
      } else
      {
        print("No audio tracks found at init.\n\n\n\n\n\n\n");
      }
    });

    _player.stream.position.listen((pos)
    {
      if (mounted) {
        if (!isDragging) {
          setState(() {
            _position = pos;
            _sliderValue = pos.inMilliseconds.toDouble();

          });
        }
      }
    });

    // Listen for duration updates
    _player.stream.duration.listen((dur)
    {
      setState(() {
        _duration = dur;
      });
    });


    _player.stream.completed.listen((completed)
    {
      if (completed) {
        print("Video finished playing!");

        _handleAutoBack();
        // Yahan aap next video play kar sakte ho ya UI update
      }
    });

  }

  bool back = false;
  // Future<void> _handleAutoBack() async
  // {
  //   await SystemChrome.setPreferredOrientations([
  //     DeviceOrientation.portraitUp,
  //     DeviceOrientation.portraitDown,
  //   ]);
  //
  //   if (mounted) Navigator.of(context).pop();
  // }

  Future<void> _handleAutoBack() async
  {
    if (back) return; // agar pehle se trigger ho chuka hai to exit
    back = true;

    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    if (mounted) Navigator.of(context).pop();
  }

  String _formatDuration(Duration duration)
  {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    final twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return '${duration.inHours > 0 ? '${twoDigits(duration.inHours)}:' : ''}$twoDigitMinutes:$twoDigitSeconds';
  }


  bool isseak = false;
  Timer? _seekHideTimer;
  Timer? _controlHideTimer;

  void _hideseek()
  {
    if (showoverlaynext == true || showoverlayback == true)
    {
      if(mounted)
      {
        setState(() {
          showoverlaynext = false;
          showoverlayback = false;
          to = 0;
        });
      }
    }
  }

  void _hideControlsAfterDelay()
  async
  {

    if(mounted)
      {
        _seekHideTimer?.cancel();
        _seekHideTimer = Timer(Duration(milliseconds: 800), () {
          _hideseek(); // For showing seek UI like <<10 or >>10
        });

        _controlHideTimer?.cancel();
        _controlHideTimer = Timer(Duration(seconds: 3), () async {
          if (mounted && isplay == true && isseak) {
            setState(() {
              _showControls = false;
            });
          }
        });
      }

  }

  Timer? _hideTimer;
  void _ControlsAfterDelay()
  {
    _hideTimer?.cancel();
    _hideTimer = Timer(Duration(seconds: 3), () async {
      if (mounted && isplay == true) {
        setState(() {
          _showControls = false;
        });

      }
    });

  }

  Timer? time;
  void delays()
  {
      time?.cancel();
      time = Timer(Duration(milliseconds: 800), () {
        if(mounted)
          {
            setState(() {
              _player.play();
              isplay = true;
            });
          }
      },);
  }

  Future<void> _toggleControls()
  async
  {

    setState(() => _showControls = !_showControls);
    if (_showControls)
    {
      _ControlsAfterDelay();
    }

  }

  double _currentVolume = 0.5;
  double _brightness = 0.5;

  Timer? _throttleTimer;
  Timer? _throttleBrightnessTimer;


  bool hideb = false;
  bool hidev = false;

  void _onVerticalDragUpdate(DragUpdateDetails details)
  {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    final touchX = details.globalPosition.dx;
    final touchY = details.globalPosition.dy;

    final dx = details.delta.dx;
    final dy = details.delta.dy;


   // if (dx.abs() > 2 || dy.abs() < 4) return;

    // ⛔ Ignore top/bottom 10% of screen
    if (touchY < screenHeight * 0.1 || touchY > screenHeight * 0.9) return;

    // 🎚 Clamp swipe delta
    double delta = dy.clamp(-10.0, 10.0) * -0.0025;

    // 👉 RIGHT SIDE — Volume
    if (touchX > screenWidth * 0.7)
    {
      double newVolume = (_currentVolume + delta).clamp(0.0, 1.0);
      setState(()
      {
        _currentVolume = newVolume;
        hidev = true;
        hideb = false;
      });

      if (_throttleTimer == null || !_throttleTimer!.isActive) {
        _throttleTimer = Timer(Duration(milliseconds: 100), () {
          VolumeController().setVolume(_currentVolume);
        });
      }
    }
    // 👈 LEFT SIDE — Brightness
    else if (touchX < screenWidth * 0.3)
    {
      double newBrightness = (_brightness + delta).clamp(0.0, 1.0);
      setState(() {
        _brightness = newBrightness;
        hideb = true;
        hidev = false;
      });

      if (_throttleBrightnessTimer == null || !_throttleBrightnessTimer!.isActive) {
        _throttleBrightnessTimer = Timer(Duration(milliseconds: 100), () {
          _setBrightness(_brightness);
        });
      }
    }

  }

  Future<void> _setBrightness(double value) async
  {
    await ScreenBrightness().setScreenBrightness(value);
    setState(() {
      _brightness = value;
    });
  }

  Duration _latestSeekPosition = Duration.zero;

  String st = '';

  // bool _isSeekingGesture = false;
  // bool _gestureLocked = false;
  //
  // Offset? _startDragOffset;

  @override
  void dispose()
  {
    ScreenBrightness().resetScreenBrightness();
    WidgetsBinding.instance.removeObserver(this);
    _player.dispose();
    super.dispose();
  }

  bool _isFullscreen = true;
  bool fullscreendisable = true;

  bool showoverlaynext = false;
  bool showoverlayback = false;

  int sec = 0;
  int to = 0;

  void _toggleFullscreen()
  {
    setState(() {
      if (_isFullscreen) {
        _isFullscreen = false;
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      } else {
        _isFullscreen = true;
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
      }

    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state)
  {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive)
    {
      // Direct and instant pause
      _player.pause(); // ya audioPlayer.pause();
      if (mounted) {
        isplay = false;
        print('isPlay = ${isplay}');
        print("App is in background\n\n\n\n\n\n\n\n\n");
        setState(() {}); // Force rebuild so that .value.isPlaying is reflected in UI
      }
    }
    else if (state == AppLifecycleState.resumed)
    {
      // App foreground me wapas aayi
      print('isPlay = ${isplay}');
      print("App is in foreground\n\n\n\n\n\n\n\n");
      _hideControlsAfterDelay();
    } else if (state == AppLifecycleState.inactive)
    {
      // Tab switch ya lock screen
      print("App is inactive");
      _player.pause(); // ya audioPlayer.pause();
      if (mounted) {
        isplay = false;
        setState(() {}); // Force rebuild so that .value.isPlaying is reflected in UI
      }
    } else if (state == AppLifecycleState.detached)
    {
      // App destroy hone wali hai
      print("App is detached");

      _player.pause(); // ya audioPlayer.pause();
      if (mounted) {
        isplay = false;
        setState(() {}); // Force rebuild so that .value.isPlaying is reflected in UI
      }
    }
  }

  String str = '';

  bool islook = false;
  double _speed = 1.0;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  PersistentBottomSheetController? _bottomSheetController;

  // void _jumpTo(Duration position)
  // {
  //   _player.seek(position);
  // }

  String jump = '';
  String format = '';

  void addValue(String value)
  {
    setState(() {
      if (jump.length < 4)
      {
        jump += value; // append new character
      }
      if(jump.length == 1)
        {
            format = 'S';
        }
      else if(jump.length == 2)
        {
          format = 'S';
        }
      else if(jump.length == 3)
      {
        format = 'M';
      }
      else if(jump.length == 4)
      {
        format = 'H';
      }
    });
  }

  void removeLastChar()
  {
    setState(() {
      if (jump.isNotEmpty) {
        jump = jump.substring(0, jump.length - 1);
      }
      if(jump.isEmpty)
        {
            format = '';
        }

      if(jump.length == 1)
      {
        format = 'S';
      }
      else if(jump.length == 2)
      {
        format = 'S';
      }
      else if(jump.length == 3)
      {
        format = 'M';
      }
      else if(jump.length == 4)
      {
        format = 'H';
      }
    });
  }

  @override
  Widget build(BuildContext context)
  {

    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;

    return WillPopScope(child: Scaffold(key: _scaffoldKey,
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: ()
            {
                setState(() {
                  _toggleControls();
                  if (_bottomSheetController != null)
                  {
                    _bottomSheetController!.close();
                    jump ='';
                  }
                });

            },
            onDoubleTapDown: (details)
            async {

              final screenWidth = MediaQuery.of(context).size.width;
              final dx = details.globalPosition.dx;

              final currentPosition = _player.state.position;
              final maxPosition = _player.state.duration;

              if (dx < screenWidth * 0.4)
              {
                // BACK SEEK
                // var newPosition = currentPosition - const Duration(seconds: 10);
                //
                //
                // // clamp to minimum 0
                // if (newPosition < Duration.zero) {
                //   newPosition = Duration.zero;
                // }

                // normally 10 sec, lekin agar position < 10 ho to jitna bacha utna hi
                final backStep = currentPosition.inSeconds >= 10
                    ? const Duration(seconds: 10)
                    : currentPosition;

                var newPosition = currentPosition - backStep;

                setState(() {
                  showoverlayback = true;
                  sec = backStep.inSeconds;
                  to = to + sec;
                  _player.pause();
                  isplay = false;
                  delays();
                });

               // _controller.player.seek(newPosition);
                  _player.seek(newPosition);
              }
              else if (dx > screenWidth * 0.6)
              {
                // FORWARD SEEK
                // var newPosition = currentPosition + const Duration(seconds: 10);
                //
                // // clamp to maximum duration
                // if (newPosition > maxPosition)
                // {
                //   newPosition = maxPosition;
                // }

                final remaining = maxPosition - currentPosition;

                // normally 10 sec, lekin agar kam bacha hai to jitna bacha hai utna hi
                final forwardStep = remaining.inSeconds >= 10
                    ? const Duration(seconds: 10)
                    : remaining;

                var newPosition = currentPosition + forwardStep;

                setState(() {
                  showoverlaynext = true;
                  sec = forwardStep.inSeconds;
                  to = to + sec;
                  _player.pause();
                  isplay = false;
                  delays();
                });

              //  _controller.player.seek(newPosition);
                _player.seek(newPosition);
                if (newPosition >= maxPosition && mounted)
                {
                  Future.delayed(const Duration(milliseconds: 500), () async {
                    if (mounted)
                    {
                      _handleAutoBack();
                      back = true;
                    }
                  });
                  return;
                }
              }
              else
              {
                // TOGGLE PLAY/PAUSE
                setState(() {
                  _showControls = false;
                  if (isplay) {
                    _player.pause();
                    isplay = false;
                  } else {
                    _player.play();
                    isplay = true;
                  }
                });
              }

              setState(() {
                st = '';
              });

              isseak = true;
              _hideControlsAfterDelay();
            },
            onVerticalDragEnd: (_)
            {
              setState(() {
                hidev = false;
                hideb = false;
              });
            },
            onVerticalDragCancel: ()
            {
              setState(() {
                hidev = false;
                hideb = false;
              });
            },onHorizontalDragUpdate: (details)
            {

            },
            onVerticalDragUpdate: _onVerticalDragUpdate,
            child: SizedBox.expand(
              child: Video(
                controls: null,
                controller: _controller,
                fit: BoxFit.contain,
                subtitleViewConfiguration: SubtitleViewConfiguration(style: TextStyle(color: Colors.white,
                  fontSize: 30,
                  backgroundColor: Colors.black54,),textAlign: TextAlign.center,
                  padding: EdgeInsets.only(bottom: isPortrait ? MediaQuery.of(context).size.height*0.4-20 : MediaQuery.of(context).size.height*0.1 )),
              ),
            ),
          ),
          if(_showControls)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  islook==false ? AppBar(
                    backgroundColor: Colors.transparent,centerTitle: true,
                    title: Text('${widget.filePath.split('/').last}'),
                  ) : Text(''),
                  Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.only(left: isPortrait ? 15 : Preferences.preferences!.getDouble('hights')!.toDouble()+16, right: isPortrait ? 15 : Preferences.preferences!.getDouble('hights')!.toDouble()+16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${_formatDuration(_position)}'),
                            Text('${_formatDuration(_duration)}'),
                          ],
                        ),
                      ),
                      SliderTheme(data: SliderTheme.of(context).copyWith(
                        trackHeight: 0.5,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
                      ),child: IgnorePointer(ignoring: islook == true,child: Slider(
                        activeColor: Colors.orange,
                        inactiveColor: Colors.white38,
                        min: 0,
                        max: _duration.inMilliseconds.toDouble(),
                        value: _sliderValue,
                        onChangeStart: (value) async {
                          if (isplay) {
                            await _player.pause();
                            isplay = false;
                          }
                          setState(() {
                            isDragging = true;
                          });
                        },
                        onChanged: (value) {
                          setState(() {
                            _sliderValue = value;
                            _position = Duration(milliseconds: value.toInt());
                          });
                        },
                        onChangeEnd: (value) async {
                          setState(() {
                            isDragging = false;
                            _sliderValue = value; // Force jump to the exact value
                          });
                          await _player.seek(Duration(milliseconds: value.toInt()));
                          if(playing == true)
                          {
                            await _player.play();
                            isplay = true;
                          }
                          _ControlsAfterDelay();
                        },
                      ),),
                      ),
                      Stack(children: [Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          islook==false ?  IconButton(onPressed: () {

                            final subtitleTracks = _player.state.tracks.subtitle;

                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.black87,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                              ),
                              builder: (context) {
                                return StatefulBuilder(builder: (context, setModemState) {

                                  return SafeArea(
                                    child: Container(
                                      height: isPortrait ? MediaQuery.of(context).size.height * 0.5 : MediaQuery.of(context).size.height * 0.8,
                                      padding: EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Header
                                          Center(
                                            child: Container(
                                              width: 50,
                                              height: 4,
                                              decoration: BoxDecoration(
                                                color: Colors.grey,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                          SizedBox(height: 10),
                                          Text('Audio Track & Subtitle', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                          SizedBox(height: 10),
                                          Expanded(
                                            child: DefaultTabController(
                                              length: 2,
                                              child: Column(
                                                children: [
                                                  // Tab Bar
                                                  TabBar(
                                                    indicatorColor: Colors.orange,
                                                    labelColor: Colors.orange,
                                                    unselectedLabelColor: Colors.white,
                                                    tabs: [
                                                      Tab(text: 'Audio'),
                                                      Tab(text: 'Subtitle'),
                                                    ],
                                                  ),

                                                  // TabBarView for lists
                                                  Expanded(
                                                    child: TabBarView(
                                                      children: [
                                                        // AUDIO TAB
                                                        Builder(
                                                          builder: (context) {


                                                            final audioTracks = _player.state.tracks.audio
                                                                .where((track) => track.id != 'auto' && track.id != 'no')
                                                                .toList();

                                                            if (audioTracks.isEmpty) {
                                                              return Center(child: Text('No Audio Tracks', style: TextStyle(color: Colors.white)));
                                                            }

                                                            return Column(children: [Expanded(child: ListView.builder(
                                                              itemCount: audioTracks.length,
                                                              itemBuilder: (context, index) {
                                                                final track = audioTracks[index];
                                                                final audioName = (track.language?.isNotEmpty ?? false)
                                                                    ? track.language!
                                                                    : 'Unknown Audio';

                                                                final _currentAudioTrack = _player.state.track.audio;

                                                                return ListTile(
                                                                  title: Text('Track ${index+1} - [${audioName}]', style: TextStyle(color: Colors.white)),
                                                                  // subtitle: Text('Codec: ${track.codec ?? 'Unknown'}', style: TextStyle(color: Colors.grey)),
                                                                  onTap: () {
                                                                    _player.setAudioTrack(track);
                                                                    disableaudio = false;
                                                                    setModemState((){});
                                                                    setState(() {

                                                                    });
                                                                    Navigator.pop(context);
                                                                    print('Selected Audio Track: ID=${track.id}, Language=${track.language}');
                                                                  }, // _currentAudioTrack?.id
                                                                  trailing: (track.id == _currentAudioTrack?.id)
                                                                      ? Icon(Icons.check, color: Colors.greenAccent) // Show only if selected
                                                                      : null,
                                                                );
                                                              },
                                                            ),),],);

                                                          },
                                                        ),
                                                        // SUBTITLE TAB
                                                        Builder(
                                                          builder: (context) {

                                                            final filteredTracks = subtitleTracks.where((track) =>
                                                            (track.codec?.contains('subrip') == true) ||
                                                                (track.codec?.contains('ass') == true) ||
                                                                (track.codec?.contains('webvtt') == true)).toList();

                                                            if (filteredTracks.isEmpty)
                                                            {
                                                              return Center(child: Text('No Subtitle', style: TextStyle(color: Colors.white)));
                                                            }

                                                            return Column(children: [InkWell(onTap: () {

                                                              _player.setSubtitleTrack(SubtitleTrack.no());
                                                              str = '';
                                                              Navigator.pop(context);

                                                            },child: ListTile(title: Text('Disable Subtitle:'),trailing: str == '' ? Icon(Icons.check) : null,),),Expanded(child: ListView.builder(itemCount: filteredTracks.length,itemBuilder: (context, index) {

                                                              final track = filteredTracks[index];

                                                              // Title/Language fallback logic
                                                              final subtitleName = (track.title?.isNotEmpty ?? false)
                                                                  ? track.title!
                                                                  : (track.language?.isNotEmpty ?? false
                                                                  ? track.language!
                                                                  : 'Unknown Subtitle');

                                                              return InkWell(onTap: () {

                                                                str = track.title.toString();
                                                                setModemState(() {
                                                                  _player.setSubtitleTrack(track);
                                                                });
                                                                print("Track Title = ${track.title}");
                                                                print("Track Codec = ${track.codec}");
                                                                print("Track Id = ${track.id}");
                                                                Navigator.pop(context);

                                                              },child: ListTile(title: Text("${subtitleName}", style: TextStyle(color: Colors.white)),
                                                                trailing: str == track.title.toString() ? Icon(Icons.check,color: Colors.greenAccent,) : null,),);

                                                            },),)],);
                                                          },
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
                                    ),
                                  );

                                },);
                              },
                            );



                          }, icon: Icon(Icons.subtitles,color: Colors.white,)) : SizedBox(),
                          islook==false ?  IconButton(
                              onPressed: () {
                                setState(() {
                                  if(fullscreendisable == true)
                                  {
                                    fullscreendisable = false;
                                  }
                                  else
                                  {
                                    fullscreendisable = true;
                                  }

                                  _ControlsAfterDelay();
                                });
                              },
                              icon: Icon(fullscreendisable == true ? Icons.screen_lock_rotation : Icons.screen_lock_portrait_sharp ,color: Colors.white,size: 30,)) : SizedBox(),
                          islook==false ?  IconButton(
                            onPressed: () {
                              if (isplay) {
                                setState(() {
                                  _player.pause();
                                  playing = false;
                                  isplay = false;
                                  _showControls = true;
                                });
                              } else {
                                setState(() {
                                  _player.play();
                                  isplay = true;
                                  playing = true;
                                });
                              }
                              _ControlsAfterDelay();
                            },
                            icon: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 400), // Animation duration
                              transitionBuilder: (Widget child, Animation<double> animation) {
                                // VLC-like effect: Fade + Scale
                                return ScaleTransition(
                                  scale: animation,
                                  child: FadeTransition(opacity: animation, child: child),
                                );
                              },
                              child: Icon(
                                isplay ? Icons.pause_circle_outlined : Icons.play_circle_outline,
                                key: ValueKey<bool>(isplay), // Important for animation
                                size: 50,
                                color: Colors.white,
                              ),
                            ),
                          ) : SizedBox(),
                          islook==false ?  IconButton(
                              onPressed: () {

                                if(fullscreendisable == false)
                                {

                                }
                                else
                                {
                                  _toggleFullscreen();
                                }
                                setState(() {
                                  _ControlsAfterDelay();
                                });

                              },
                              icon: Icon(isPortrait ? Icons.fullscreen_outlined : Icons.fullscreen_exit,color: Colors.white,size: 30,)) : SizedBox(),
                          islook==false ? PopupMenuButton<String>(onOpened: () {
                            setState(() {
                              _showControls = false; // Ab UI update hoga
                            });
                          },color: Colors.white24,
                            position: PopupMenuPosition.over, // Forces the menu to appear above the button
                            offset: isPortrait ? const Offset(0, -150) : const Offset(60, -100), // Negative Y moves it upward
                            onSelected: (value) {
                              print(value);
                            },
                            itemBuilder: (contextt) => [
                              PopupMenuItem(
                                child: Row(children: [Icon(Icons.lock),SizedBox(width: 10,),Text('Lock'),],),
                                onTap: () {
                                  setState(() {
                                    islook = true;
                                    _showControls = false;
                                  });
                                },
                              ),
                              PopupMenuItem(
                                child: Row(children: [Icon(Icons.speed),SizedBox(width: 10,),Text('Speed'),],),onTap: () async {

                                await showModalBottomSheet(isScrollControlled: true,
                                backgroundColor: Colors.black87,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                                ),context: context, builder: (context)
                                {
                                  return StatefulBuilder(builder: (context, setModelState) {
                                    return Container(
                                      height: isPortrait ? MediaQuery.of(context).size.height*0.2 : MediaQuery.of(context).size.height*0.4,
                                      decoration: BoxDecoration(color: Colors.black54,border: Border(top: BorderSide(width: 1,color: Colors.white70))),
                                      child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly,children: [Text('Speed'),Slider(
                                        value: _speed,
                                        min: 0.25,
                                        max: 3.0,
                                        divisions: 11,
                                        label: '${_speed.toStringAsFixed(1)}',
                                        onChanged: (value) {
                                          setModelState((){
                                            _speed = value;
                                          });
                                          _player.setRate(_speed);
                                        },
                                      ),],),),
                                    );
                                  },);
                                },);

                                setState(() {

                                });

                                },
                              ),
                              PopupMenuItem(
                                child: Row(children: [Icon(Icons.redo_rounded),SizedBox(width: 10,),Text('Jump To Time'),],),
                                onTap: () async {

                                  await showModalBottomSheet(isScrollControlled: true,
                                  backgroundColor: Colors.black87,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                                  ),context: context, builder: (context) {
                                    return StatefulBuilder(builder: (context, setModelState) {
                                      return Container(
                                        height: isPortrait ? MediaQuery.of(context).size.height*0.3 : MediaQuery.of(context).size.height*0.5,
                                        decoration: BoxDecoration(color: Colors.black54,border: Border(top: BorderSide(width: 1,color: Colors.white70))),
                                        child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.start,children: [
                                          Container(height: 50,child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly,children: [SizedBox(),Padding(padding: EdgeInsets.only(left: 40),child: Container(width: 130,alignment: Alignment.center,child: Text('${jump}${format}',),),),IconButton(onPressed: () {
                                            setModelState((){
                                              removeLastChar();
                                            });
                                          }, icon: Icon(Icons.backspace_outlined)),],)),
                                          Expanded(child:
                                          Container(width: MediaQuery.of(context).size.width,
                                            child: GridView.builder(itemCount: 10,gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5,mainAxisSpacing: 2,mainAxisExtent: 50), itemBuilder: (context, index) {
                                              return ElevatedButton(onPressed: () {
                                                setModelState((){
                                                  addValue('${index}');
                                                });
                                              }, child: Text('${index}'));
                                            },),),),
                                          Container(height: 40,child:
                                          Padding(padding: EdgeInsets.only(right: 20),
                                            child: Row(mainAxisAlignment: MainAxisAlignment.end,
                                              children: [ElevatedButton(onPressed: () {
                                                Navigator.pop(context);
                                                format = '';
                                                jump = '';
                                              }, child: Text('Cancel')),ElevatedButton(onPressed: jump == '' ? null : () {
                                                  setModelState(() {
                                                    final currentPosition = _player.state.position;
                                                    final newPos = currentPosition + Duration(seconds: int.parse(jump));
                                                    _player.seek(newPos);

                                                    Navigator.pop(context);
                                                    format = '';
                                                    jump = '';
                                                  });
                                              }, child: Text('Ok')),],),),),Container(height: Preferences.preferences!.getDouble('hights')!.toDouble(),)],),),
                                      );
                                    },);
                                  },);

                                  if ((_duration.inSeconds - _position.inSeconds) <= 2)
                                  {
                                    if (Navigator.canPop(context)) { // safe check
                                      Navigator.pop(context);
                                    }
                                  }

                                  setState(() {

                                  });
                                },
                              ),
                            ],
                          ) : SizedBox(),
                        ],
                      ),islook == true ? Center(child: Padding(padding: EdgeInsets.only(left: isPortrait ? 40 : 120,right: isPortrait ? 40 : 120,bottom: isPortrait ? 15 : 16),child: SlideAction(
                        text: "SWIPE TO UNLOCK",
                        textStyle: TextStyle(color: Colors.white, fontSize: 15),
                        innerColor: Colors.white70,
                        outerColor: Colors.white10,height: 50,
                        sliderButtonIcon: Icon(Icons.lock, color: Colors.black,size: 15,),
                        onSubmit: () {
                          setState(() {
                            islook = false;
                            _ControlsAfterDelay();
                          });
                        },sliderRotate: false,
                      ),),) : SizedBox(),],),
                      SizedBox(
                        height: isPortrait ? Preferences.preferences!.getDouble('hights')!.toDouble() : 5,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          Center(child: Column(mainAxisAlignment: MainAxisAlignment.center,children: [Row(mainAxisAlignment: MainAxisAlignment.spaceAround,children: [hidev == false ? SizedBox() : Padding(padding: EdgeInsets.only(right: 15),child: Icon(Icons.volume_up,),),hideb == false ? SizedBox() : Padding(padding: EdgeInsets.only(left: 15),child: Icon(Icons.brightness_4),),],),SizedBox(height: 12,),Row(mainAxisAlignment: MainAxisAlignment.spaceAround,children: [hidev == false ? SizedBox() : RotatedBox(
            quarterTurns: 3, // 90 degrees clockwise
            child: SizedBox(
              height: 10,
              width: 120,
              child: LinearProgressIndicator(value: _currentVolume,borderRadius: BorderRadius.all(Radius.circular(10),),color: Colors.white,),
            ),
          ),hideb == false ? SizedBox() : RotatedBox(
            quarterTurns: 3, // 90 degrees clockwise
            child: SizedBox(height: 10,width: 120,child: LinearProgressIndicator(value: _brightness,borderRadius: BorderRadius.all(Radius.circular(10)),color: Colors.white,),),
          ),],),SizedBox(height: 10,),Row(mainAxisAlignment: MainAxisAlignment.spaceAround,children: [hidev == false ? SizedBox() : Text('${(_currentVolume * 100).toInt()}'),hideb == false ? SizedBox() : Text('${(_brightness * 100).toInt()}'),],),],),),
          if (showoverlaynext)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.fast_forward, color: Colors.white, size: 28),
                    const SizedBox(width: 8),
                    st == 'seak' ? Text(
                      '+${_formatDuration(_latestSeekPosition)}',
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                    ) : Text(
                      '+$to sec',
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                    ),
                  ],
                ),
              ),
            ),
          if (showoverlayback)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.fast_rewind, color: Colors.white, size: 28),
                    const SizedBox(width: 8),
                    st == 'seak' ? Text(
                      '-${_formatDuration(_latestSeekPosition)}',
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                    ) : Text(
                      '-$to sec',
                      style: const TextStyle(color: Colors.white, fontSize: 24),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ), onWillPop: _onWillPop);
  }

  Future<bool> _onWillPop() async
  {
    setState(() {
      if(mounted)
        {
          _player.stop();
        }
    });
    // Restore portrait first
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    return true; // allow pop
  }

  void showSpeedPopupMenu(BuildContext context, Offset position) async
  {
    final result = await showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx + 1,
        position.dy + 1,
      ),
      items: [
        PopupMenuItem<int>(value: 0, child: Text("0.5"),onTap: () {
          _player.setRate(0.5);
        },),
        PopupMenuItem<int>(value: 1, child: Text("Default"),onTap: () {
          _player.setRate(1.0);
        },),
        PopupMenuItem<int>(value: 2, child: Text("1.5"),onTap: () {
          _player.setRate(1.6);
        },),
        PopupMenuItem<int>(value: 3, child: Text("2.0"),onTap: () {
          _player.setRate(2.0);
        },),
        PopupMenuItem<int>(value: 4, child: Text("2.5"),onTap: () {
          _player.setRate(2.5);
        },),
        PopupMenuItem<int>(value: 5, child: Text("3.0"),onTap: () {
          _player.setRate(3.0);
        },)
      ],
    );

    if (result != null) {
      print("Selected option: $result");
    }
  }


}



/* Column(
            children: [
              Slider(
                activeColor: Colors.red,
                value: _position.inSeconds.toDouble(),
                max: _duration.inSeconds.toDouble() > 0
                    ? _duration.inSeconds.toDouble()
                    : 1,
                onChanged: (value) {
                  _player.seek(Duration(seconds: value.toInt()));
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_formatDuration(_position)),
                    Text(_formatDuration(_duration)),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.play_arrow, size: 40),
                    onPressed: () => _player.play(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.pause, size: 40),
                    onPressed: () => _player.pause(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.stop, size: 40),
                    onPressed: () => _player.stop(),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),*/

