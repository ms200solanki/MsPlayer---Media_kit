
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_media_metadata/flutter_media_metadata.dart';
import 'package:just_audio/just_audio.dart';
import 'package:media_kit/media_kit.dart';
import 'package:miniplayer/miniplayer.dart';
import 'package:msplayers/VideoPlayerPage.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_compress/video_compress.dart';

import 'DbHelper.dart';
import 'InfoPage.dart';
import 'Setting/AboutPage.dart';
import 'SplashScreen.dart';

class Preferences
{
  static SharedPreferences? preferences;

  static prefinit() async {
    preferences = await SharedPreferences.getInstance();
  }
}

void main()
async
{

  WidgetsFlutterBinding.ensureInitialized();

  Preferences.prefinit();

  // MediaKit initialization (required before using Player)
  MediaKit.ensureInitialized();

  if(Preferences.preferences?.getString('str') != 'added')
  {
    print('One Time Print edgeToEdge:');
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  runApp(MaterialApp(home: Splashscreen(),debugShowCheckedModeBanner: false,theme: ThemeData.dark().copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.black, // Fix background color
      elevation: 0, // Shadow remove (optional)
      scrolledUnderElevation: 0, // Material 3 में scroll पर color shift रोकने के लिए
    ),textSelectionTheme: TextSelectionThemeData(
    selectionHandleColor: Colors.white, // 👈 ye purple drop ka color badlega
  ),
    useMaterial3: true, // अगर Material 3 यूज़ कर रहे हैं
  ),),);

}

class MainPage extends StatefulWidget
{
  MainPage({super.key});

  static List<FileSystemEntity> videoFiles = [];
  static List<FileSystemEntity> audioFiles = []; // Size in bytes

  static final List<String> audioExtensions = [
    '.mp3',
    '.m4a',
    '.aac',
    '.flac',
    '.wav'
  ];

  static final List<String> videoExtensions = [
    '.mp4',
    '.mkv',
    '.avi',
    '.mov',
    '.flv',
    '.wmv',
    '.webm',
    '.m4v',
    '.ts',
    '.hevc',
  ];

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> with TickerProviderStateMixin
{

  late TabController _tabController;

  final player = AudioPlayer();

  int currentAudioIndex = 0;
  bool isPlaying = false;
  bool isCompleted = false;

  Duration totalDuration = Duration.zero;
  Duration currentPosition = Duration.zero;

  int delay = 0;

  String deletename = '';

  bool isvisible = false;

  int _selectedIndex = 0;

  bool seekstope = false;

  bool stopseek = false;

  MiniplayerController _controller = MiniplayerController();

  double hi = 0;

  int? indexin;

  bool isLoad = false;

  String str = '';

  List<FileSystemEntity> filteredVideos = [];
  List<FileSystemEntity> filteredAudios = [];

  TextEditingController searchController = TextEditingController();

  initdata()
  async {

    Future.delayed(Duration(milliseconds: 200)).then((value) async {

      // && Preferences.preferences?.getBool('switch') == true
      if(Preferences.preferences?.getString('str') == 'added')
      {
        MainPage.videoFiles = await DbHelper.getAllVideos();
        MainPage.audioFiles = await DbHelper.getAllAudios();
        print('Filtered VideoFiles Length = ${MainPage.videoFiles.length}');
        print('Filtered AudioFiles Length = ${MainPage.audioFiles.length}');
      }

    },);

  }

  @override
  void initState()
  {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    if(Preferences.preferences?.getBool('switch') == false)
    {
      initdata();
    }

    if (Preferences.preferences?.getString('str') == 'added' && Preferences.preferences?.getBool('switch') == true)
    {
      requestMediaPermissionsAndScan();
      print('requestMediaPermissionsAndScan is allowed');
    }

    player.processingStateStream.listen((state)
    {
      if (state == ProcessingState.completed) {
        if (mounted) {
          setState(() {
            isCompleted = true;
            isPlaying = false;
            hideBottomBar = false;
            indexin = null;
          });

          // Animate Miniplayer close
          _controller.animateToHeight(state: PanelState.MIN);
          str = '';
          print('str\n\n\n\n\n\n\n\n = ${str}');

          // Wait and hide completely after collapse
          Future.delayed(Duration(milliseconds: 300), () {
            if (mounted) {
              setState(() {
                isvisible = false;
                audioname = '';
                print('AudioName = ${audioname}');
                indexin = null;
                player.setSpeed(1.0);
                hideBottomBar = false;
              });
            }
          });
        }
      }
    });

    player.durationStream.listen((duration)
    {
      setState(() {
        totalDuration = duration!;
      });
    });

    player.positionStream.listen((position)
    {
      setState(() {
        currentPosition = position;
      });
    });

    Future.delayed(Duration(seconds: 1));

    filteredVideos = List.from(MainPage.videoFiles); // initially sab show hoga
    filteredAudios = List.from(MainPage.audioFiles);

    searchController.addListener(() {
      if(type == 'video')
      {
        print('Video selected');
        filterVideos(searchController.text);
      }
      else
      {
        print('Audio selected');
        filterAudios(searchController.text);
      }
    });

  }

  void filterVideos(String query)
  {
    setState(() {
      if (query.isEmpty)
      {
        setState(() {
          filteredVideos = List.from(MainPage.videoFiles);
        });
      }
      else
      {
        setState(() {
          filteredVideos = MainPage.audioFiles.where((file) {
            String fileName = file.path.split('/').last.toLowerCase();
            return fileName.contains(query.toLowerCase());
          }).toList();
        });
      }
    });
  }

  void filterAudios(String query)
  {
    setState(() {
      if (query.isEmpty) {
        filteredVideos = List.from(MainPage.audioFiles);
      } else {
        filteredVideos = MainPage.audioFiles.where((file) {
          String fileName = file.path.split('/').last.toLowerCase();
          return fileName.contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  Future<void> requestMediaPermissionsAndScan() async
  {
    await Permission.videos.request();
    await Permission.storage.request();
    var manageResult = await Permission.manageExternalStorage.request();

    if (manageResult.isGranted)
    {

      setState(() {
        isLoad = true;
      }); // ✅ yeh "Allow All Files" ke tap hone par true hoga

      Future.delayed(Duration(seconds: 3)).then(
            (value) {
          delay = 1;
        },
      );

      Preferences.preferences?.setString('str', 'added');
      print('Preferencess = ${Preferences.preferences?.getString('str')}');
      double navBarHeight = MediaQuery.of(context).viewPadding.bottom;
      Preferences.preferences?.setDouble('hight', navBarHeight);


    }

    bool hasPermission = await Permission.storage.isGranted ||
        await Permission.audio.isGranted ||
        await Permission.videos.isGranted;

    if (hasPermission)
    {
      setState(() {
        MainPage.audioFiles.clear();
        MainPage.videoFiles.clear();
        filteredVideos.clear();
        filteredAudios.clear();
      });

      Directory rootDir = Directory('/storage/emulated/0/');
      await searchAudioFilesRecursive(rootDir);
      await searchVideoFilesRecursive(rootDir);
      await DbHelper.insertAllVideos(MainPage.videoFiles);
      await DbHelper.insertAllAudios(MainPage.audioFiles);
      print('Mainpage VideoList Length = ${MainPage.videoFiles.length}');
      print('Mainpage AudioList Length = ${MainPage.audioFiles.length}');

      await DbHelper.getAllVideos();
      await DbHelper.getAllAudios();

    }
    else
    {
      print("Permissions denied.");
    }


    // Debug: check karo value
    print('All files allowed: $isLoad');
  }

  Future<void> searchVideoFilesRecursive(Directory dir) async
  {
    final List<FileSystemEntity> collectedFiles = [];

    try {
      final entities = dir.listSync();
      for (var entity in entities)
      {
        if (entity is Directory)
        {
          if (!entity.path.contains("/Android")) {
            await searchVideoFilesRecursive(entity);
          }
        } else if (entity is File &&
            MainPage.videoExtensions.any((ext) => entity.path.toLowerCase().endsWith(ext))) {


          collectedFiles.add(entity);

        }
      }
    } catch (_) {}

    setState(() {
      MainPage.videoFiles.addAll(collectedFiles);

      filteredVideos.addAll(collectedFiles);
      print('FilteredVideos List Length: ${filteredVideos.length}');
    });


  }

  Future<void> searchAudioFilesRecursive(Directory dir) async
  {
    final List<FileSystemEntity> collectedFiles = [];

    try {
      final entities = dir.listSync();
      for (var entity in entities) {
        if (entity is Directory) {
          if (!entity.path.contains("/Android")) {
            await searchAudioFilesRecursive(entity);
          }
        } else if (entity is File &&
            MainPage.audioExtensions
                .any((ext) => entity.path.toLowerCase().endsWith(ext))) {
          collectedFiles.add(entity);
        }
      }
    } catch (_) {}

    setState(() {
      MainPage.audioFiles.addAll(collectedFiles);
      filteredAudios.addAll(collectedFiles);
      print('FiltredAudios List Length: ${filteredAudios.length}');
    });

  }

  String formatDuration(Duration duration)
  {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }


  @override
  void dispose()
  {
    _tabController.dispose();
    player.dispose();

    super.dispose();
  }

  // only list Video Rename
  /* Future<void> renameVideoFile(originalFile, String newName) async
  {
    try {
      // Get the directory path
      String directoryPath = originalFile.parent.path;
      // Create new file path
      String newPath = '$directoryPath/$newName';

      // Check if new name is different
      if (originalFile.path != newPath) {
        // Rename the file
        await originalFile.rename(newPath);

        // Update the videoFiles list
       // int index = MainPage.videoFiles.indexOf(originalFile);
        int index = filteredVideos.indexOf(originalFile);
        if (index != -1)
        {
          filteredVideos[index] = File(newPath);
          MainPage.videoFiles[index] = File(newPath);
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to rename: $e')),
      );
      rethrow;
    }
  } */

  // List + Search Video Rename
  Future<void> renameVideoFile(File originalFile, String newName) async
  {
    try {
      String directoryPath = originalFile.parent.path;
      String extension = originalFile.path.split('.').last;
      String newPath = '$directoryPath/$newName.$extension';

      if (originalFile.path != newPath) {
        File renamedFile = await originalFile.rename(newPath);

        // 🔄 Update filteredVideos (object match se)
        int filteredIndex = filteredVideos.indexWhere((f) => f.path == originalFile.path);
        if (filteredIndex != -1) {
          filteredVideos[filteredIndex] = renamedFile;
        }

        // 🔄 Update MainPage.videoFiles (object match se)
        int mainIndex = MainPage.videoFiles.indexWhere((f) => f.path == originalFile.path);
        if (mainIndex != -1) {
          MainPage.videoFiles[mainIndex] = renamedFile;
        }
      }
    }
    catch (e)
    {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to rename: $e')),
        );
      }
      rethrow;
    }
  }

  // only list Audio Rename
  /* Future<void> renameAudioFile(originalFile, String newName) async
  {
    try {
      // Get the directory path
      String directoryPath = originalFile.parent.path;
      // Create new file path
      String newPath = '$directoryPath/$newName';

      // Check if new name is different
      if (originalFile.path != newPath) {
        // Rename the file
        await originalFile.rename(newPath);

        // Update the videoFiles list
        int index = MainPage.audioFiles.indexOf(originalFile);
        if (index != -1) {
          MainPage.audioFiles[index] = File(newPath);
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to rename: $e')),
      );
      rethrow;
    }
  } */

  // List + Search Audio Rename
  Future<void> renameAudioFile(File originalFile, String newName) async
  {
    try {
      String directoryPath = originalFile.parent.path;
      String extension = originalFile.path.split('.').last;
      String newPath = '$directoryPath/$newName.$extension';

      if (originalFile.path != newPath) {
        File renamedFile = await originalFile.rename(newPath);

        // 🔄 Update filteredVideos (object match se)
        int filteredIndex = filteredAudios.indexWhere((f) => f.path == originalFile.path);
        if (filteredIndex != -1) {
          filteredAudios[filteredIndex] = renamedFile;
        }

        // 🔄 Update MainPage.videoFiles (object match se)
        int mainIndex = MainPage.audioFiles.indexWhere((f) => f.path == originalFile.path);
        if (mainIndex != -1) {
          MainPage.audioFiles[mainIndex] = renamedFile;
        }
      }
    }
    catch (e)
    {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to rename: $e')),
        );
      }
      rethrow;
    }
  }

  bool hideBottomBar = false;

  double sheetPercentage = 0.0;
  bool isexpanded = false;

  PageController pageController = PageController();

  bool switche = true;

  List<String> selectedpath = []; // Store selected items
  bool selectionMode = false;

  String deletetype = '';

  String type = 'video';

  String audioname = '';

  bool keyboard = true;

  // media info ke liye
  int _duration = 0;
  int bitrate = 0;
  int hight = 0;
  int wight = 0;
  String quality = "";
  String filesize = '';
  String mimeType='';

  String VAtype = '';

  Future<void> getMeta(String path) async
  {
    final metadata = await MetadataRetriever.fromFile(File(path));
    print("Duration getMeta: ${metadata.trackDuration}");
    _duration = metadata.trackDuration!;

    print('MimeType = ${metadata.mimeType}');
    print("bitrate: ${metadata.bitrate}");
    print('mimeType = ${metadata.mimeType}');
    mimeType = metadata.mimeType!;
    bitrate = metadata.bitrate!;

  }

  Future<void> getVideoResolution(String path) async
  {
    final info = await VideoCompress.getMediaInfo(path);

    print("Width: ${info.width}");
    wight = info.width!;
    print("Height: ${info.height}");
    hight = info.height!;

    if(hight==1280 && wight==720)
    {
      quality = '720P/HD (${wight}x${hight})';
    }
    else if(hight==720 && wight==1280)
    {
      quality = '720P/HD (${wight}x${hight})';
    }
    else if(hight==720 && wight==1278)
    {
      quality = '720P/HD (${wight}x${hight})';
    }
    else if(hight==1278 && wight==720)
    {
      quality = '720P/HD (${wight}x${hight})';
    }
    else if(hight==1280 && wight==718)
    {
      quality = '720P/HD (${wight}x${hight})';
    }
    else if(hight==718 && wight==1280)
    {
      quality = '720P/HD (${wight}x${hight})';
    }
    else if(hight==720 && wight==960)
    {
      quality = '720P (${wight}x${hight})';
    }
    else if(hight==960 && wight==720)
    {
      quality = '720P (${wight}x${hight})';
    }
    else if(hight==720 && wight==800)
    {
      quality = '720P (${wight}x${hight})';
    }
    else if(hight==800 && wight==720)
    {
      quality = '720P (${wight}x${hight})';
    }
    else if(hight==1080 && wight==1920)
    {
      quality = '1080P/FULL HD (${wight}x${hight})';
    }
    else if(hight==1920 && wight==1080)
    {
      quality = '1080P/FULL HD (${wight}x${hight})';
    }
    else if(hight==1906 && wight==1080)
    {
      quality = '1080P/FULL HD (${wight}x${hight})';
    }
    else if(hight==1080 && wight==1906)
    {
      quality = '1080P/FULL HD (${wight}x${hight})';
    }
    else if(hight==1080 && wight==1440)
    {
      quality = '1080P (${wight}x${hight})';
    }
    else if(hight==1440 && wight==1080)
    {
      quality = '1080P (${wight}x${hight})';
    }
    else if(hight==1080 && wight==2048)
    {
      quality = '2k (${wight}x${hight})';
    }
    else if(hight==2048 && wight==1080)
    {
      quality = '2k (${wight}x${hight})';
    }
    else if(hight==2560 && wight==1440)
    {
      quality = '1440P/QHD (${wight}x${hight})';
    }
    else if(hight==1440 && wight==2560)
    {
      quality = '1440P/QHD (${wight}x${hight})';
    }
    else if(hight==3840 && wight==2160)
    {
      quality = '4k/UHD (${wight}x${hight})';
    }
    else if(hight==2160 && wight==3840)
    {
      quality = '4k/UHD (${wight}x${hight})';
    }
    else if(hight==2160 && wight==4096)
    {
      quality = '4k/DCI (${wight}x${hight})';
    }
    else if(hight==4096 && wight==2160)
    {
      quality = '4k/DCI (${wight}x${hight})';
    }
    else if(hight==2880 && wight==5120)
    {
      quality = '5k (${wight}x${hight})';
    }
    else if(hight==5120 && wight==2880)
    {
      quality = '5k (${wight}x${hight})';
    }
    else if(hight==4320 && wight==7680)
    {
      quality = '8k/UHD (${wight}x${hight})';
    }
    else if(hight==7680 && wight==4320)
    {
      quality = '8k/UHD (${wight}x${hight})';
    }
    else if(hight==8640 && wight==15360)
    {
      quality = '16k (${wight}x${hight})';
    }
    else if(hight==15360 && wight==8640)
    {
      quality = '16k (${wight}x${hight})';
    }
    else if(hight==480 && wight==640)
    {
      quality = '480P (${wight}x${hight})';
    }
    else if(hight==640 && wight==480)
    {
      quality = '480P (${wight}x${hight})';
    }
    else if(hight==480 && wight==854)
    {
      quality = '480P/SD (${wight}x${hight})';
    }
    else if(hight==854 && wight==480)
    {
      quality = '480P/SD (${wight}x${hight})';
    }
    else if(hight==480 && wight==480)
    {
      quality = '480P/SD (${wight}x${hight})';
    }
    else if(hight==144 && wight==256)
    {
      quality = '144P/LOW SD (${wight}x${hight})';
    }
    else if(hight==256 && wight==144)
    {
      quality = '144P/LOW SD (${wight}x${hight})';
    }
    else if(hight==240 && wight==426)
    {
      quality = '240P/SD (${wight}x${hight})';
    }
    else if(hight==426 && wight==240)
    {
      quality = '240P/SD (${wight}x${hight})';
    }
    else if(hight==360 && wight==640)
    {
      quality = '360P/SD (${wight}x${hight})';
    }
    else if(hight==640 && wight==360)
    {
      quality = '360P/SD (${wight}x${hight})';
    }
    else if(hight==424 && wight==240)
    {
      quality = '240P (${wight}x${hight})';
    }
    else if(hight==240 && wight==424)
    {
      quality = '360P/SD (${wight}x${hight})';
    }
    else
    {
      quality = '(${wight}x${hight})';
    }

  }

  Future<void> getFileSize(String path) async
  {
    final file = File(path);
    int bytes = await file.length(); // File ka size in Bytes

    double kb = bytes / 1024;
    double mb = kb / 1024;
    double gb = mb / 1024;
    double tb = gb / 1024;

    String sizeText = "";

    if (kb < 1000)
    {
      sizeText = "${kb.toStringAsFixed(2)} KB";
      filesize = sizeText;
    }
    else if(bytes < 1000)
    {
      sizeText = "${bytes.toStringAsFixed(2)} Bytes";
      filesize = sizeText;
    }
    else if (mb < 1000)
    {
      sizeText = "${mb.toStringAsFixed(2)} MB";
      filesize = sizeText;
    }
    else if(gb < 1000)
    {
      sizeText = "${gb.toStringAsFixed(2)} GB";
      filesize = sizeText;
    }
    else if(tb < 1000)
    {
      sizeText = "${tb.toStringAsFixed(2)} TB";
      filesize = sizeText;
    }

    print("File size: $sizeText");
  }

  bool isSearch = false;

  @override
  Widget build(BuildContext context)
  {

    final List<Widget> _pages = [
      Preferences.preferences?.getString('str') == 'added' ? Center(child: filteredVideos.length == 0 ? Center(
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            delay == 1
                ? Text(
              'No Video Found!',
              style: TextStyle(
                  color: Colors.white),
            )
                : Text(
              'Loading...',
              style: TextStyle(
                  color: Colors.white),
            ),
          ],
        ),
      ) : RefreshIndicator(backgroundColor: Colors.black87,color: Colors.orange,child: CustomScrollView(
        slivers: [
          SliverGrid(
            delegate: SliverChildBuilderDelegate(
                  (context, index) {

                // final file = MainPage.videoFiles[index].path;

                final file = filteredVideos[index].path;

                bool isSelected = selectedpath.contains(file);

                return GestureDetector(
                  onTap: () async
                  {

                    if(selectionMode == true)
                    {
                      setState(() {
                        if (isSelected)
                        {
                          selectedpath.remove(file);
                          if (selectedpath.isEmpty) selectionMode = false;
                        }
                        else
                        {
                          selectedpath.add(file);
                          print('list = ${selectedpath}');
                        }
                      });
                    }
                    else
                    {
                      await player.stop();
                      Navigator.push(context,
                          MaterialPageRoute(
                            builder: (context) {
                              return VideoPlayerScreen(filePath: file);
                            },
                          ));

                      setState(() {
                        isvisible = false;
                        keyboard = true;
                        audioname = '';
                        isPlaying = false;
                        isCompleted = true;
                        indexin = null;
                        str = '';
                      });

                    }

                  },
                  onLongPress: ()
                  {
                    setState(() {
                      print('SelectedMode On:');
                      selectionMode = true;
                      selectedpath.add(file);
                      print('list = ${selectedpath}');
                      deletetype = 'video';
                      print('Delete type: = ${deletetype}');
                    });
                  },
                  child: Stack(children: [Container(
                    child: Center(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Card(
                            color: Colors.black12,
                            child: SizedBox(
                              height: 120,
                              child: Stack(
                                children: [
                                  Container(height: 120,decoration: BoxDecoration(color: Colors.black54,borderRadius: BorderRadius.all(Radius.circular(5),),border: Border.all(width: 0.1,color: Colors.white70),),clipBehavior: Clip.antiAlias,alignment: Alignment.center,child: Icon(Icons.video_collection,color: Colors.white70,size: MediaQuery.of(context).size.height/11,),),
                                  selectionMode ? SizedBox() : Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment
                                        .end,
                                    children: [
                                      PopupMenuButton(onOpened: () async {
                                        setState(() {
                                          keyboard = true;
                                        });

                                        print('getMeta: \n\n\n');
                                        getMeta(file);

                                        getVideoResolution(file);

                                        getFileSize(file);

                                      },
                                        color: Colors
                                            .black87,
                                        iconColor:
                                        Colors.white,
                                        itemBuilder:
                                            (context) {
                                          return [
                                            PopupMenuItem(
                                              child: Text(
                                                'info',
                                                style: TextStyle(
                                                    color:
                                                    Colors.white),
                                              ),
                                              onTap: () async {

                                                VAtype = 'video';

                                                Navigator.of(context).push(
                                                  PageRouteBuilder(
                                                    transitionDuration: Duration(milliseconds: 300),
                                                    pageBuilder: (context, animation, secondaryAnimation) => Infopage(duration: _duration,bitrate: bitrate,filepath: file,quality: quality,filesize: filesize,mimeType: mimeType,VAtype: VAtype,),
                                                    transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                                      const begin = Offset(1.0, 0.0); // Start from right
                                                      const end = Offset.zero;
                                                      const curve = Curves.ease;

                                                      final tween =
                                                      Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                                                      final offsetAnimation = animation.drive(tween);

                                                      return SlideTransition(
                                                        position: offsetAnimation,
                                                        child: child,
                                                      );
                                                    },
                                                  ),
                                                );

                                                /* showModalBottomSheet(
                                                  context:
                                                  context,
                                                  isScrollControlled:
                                                  true, // important!
                                                  backgroundColor:
                                                  Colors.black87,
                                                  builder: (context) {
                                                    return SafeArea(child: Container(height: kBottomNavigationBarHeight*3,
                                                        width: MediaQuery.of(context).size.width,
                                                        decoration: BoxDecoration(
                                                            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
                                                        ),
                                                        child: Center(
                                                          child: Padding(padding: EdgeInsets.only(left: 10,right: 10),child: Container(width: MediaQuery.of(context).size.width,alignment: Alignment.center,child: SingleChildScrollView(
                                                            child: Text(
                                                              '${str} == ${_formatDuration(Duration(milliseconds: _duration))}',
                                                              style: TextStyle(color: Colors.white),
                                                              overflow: TextOverflow.fade,
                                                            ),
                                                          ),),),
                                                        )));
                                                  },
                                                ); */
                                              },
                                            ),
                                            PopupMenuItem(child: Text('Share'),onTap: () async {
                                              setState(() {
                                                shareVideo(file);
                                              });
                                            },),
                                            PopupMenuItem(
                                              child: Text(
                                                  'delete',
                                                  style: TextStyle(
                                                      color:
                                                      Colors.white)),
                                              onTap: () {
                                                String str = file
                                                    .split(
                                                    '/')
                                                    .last;
                                                setState(() {
                                                  FocusScope.of(context).unfocus();
                                                });

                                                showModalBottomSheet(
                                                  context:
                                                  context,
                                                  isScrollControlled:
                                                  true, // important!
                                                  backgroundColor:
                                                  Colors.black87,
                                                  builder: (context) {
                                                    return SafeArea(child: Container(height: kBottomNavigationBarHeight*3-12,
                                                      width: MediaQuery.of(context).size.width,
                                                      decoration: BoxDecoration(
                                                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
                                                      ),
                                                      child: Column(
                                                        mainAxisAlignment: MainAxisAlignment.start,
                                                        children: [
                                                          Padding(padding: EdgeInsets.only(left: 10,right: 10),child: Container(
                                                            width: MediaQuery.of(context).size.width*0.9,height: 60,
                                                            alignment: Alignment.center,
                                                            child: SingleChildScrollView(
                                                              child: Text(
                                                                '${str}',
                                                                style: TextStyle(color: Colors.white),
                                                              ),
                                                            ),
                                                          ),),
                                                          Padding(padding: EdgeInsets.only(right: 20),child: Row(
                                                            mainAxisAlignment: MainAxisAlignment.end,
                                                            children: [
                                                              ElevatedButton(onPressed: () {
                                                                Navigator.pop(context);
                                                              }, child: Text('Cancel'),style: ElevatedButton.styleFrom(
                                                                backgroundColor: Colors.black26, // 🔵 Button background color
                                                                foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                                                shadowColor: Colors.black,     // Shadow color
                                                                elevation: 5,                  // Button elevation
                                                              )),
                                                              SizedBox(
                                                                width: 10,
                                                              ),
                                                              ElevatedButton(onPressed: () async {
                                                                try {
                                                                  final filePath = file;
                                                                  final fileExists = await File(filePath).exists();

                                                                  if (fileExists) {
                                                                    await File(filePath).delete();
                                                                    setState(() {
                                                                      MainPage.videoFiles.removeWhere((element) => element.path == filePath);
                                                                      filteredVideos.removeWhere((_element) => _element.path == filePath);
                                                                    });
                                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                                      SnackBar(backgroundColor: Colors.black45,
                                                                          content: Text('Deleted: ${filePath.split('/').last}',style: TextStyle(color: Colors.white),),
                                                                          behavior: SnackBarBehavior.floating,
                                                                          margin: EdgeInsets.only(
                                                                            bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                                                            left: 16,
                                                                            right: 16,
                                                                          ),shape: RoundedRectangleBorder(
                                                                            borderRadius: BorderRadius.circular(12),
                                                                            side: BorderSide(
                                                                              color: Colors.white70, // ✅ Border color
                                                                              width: 0.5,            // ✅ Border width
                                                                            ),
                                                                          )
                                                                      ),
                                                                    );
                                                                  } else {
                                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                                      SnackBar(backgroundColor: Colors.black45,
                                                                          content: Text('⌛ Video deleting process,Swipe Down to Refresh Now: ${filePath.split('/').last}',style: TextStyle(color: Colors.white),),
                                                                          behavior: SnackBarBehavior.floating,
                                                                          margin: EdgeInsets.only(
                                                                            bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                                                            left: 16,
                                                                            right: 16,
                                                                          ),shape: RoundedRectangleBorder(
                                                                            borderRadius: BorderRadius.circular(12),
                                                                            side: BorderSide(
                                                                              color: Colors.white70, // ✅ Border color
                                                                              width: 0.5,            // ✅ Border width
                                                                            ),
                                                                          )
                                                                      ),
                                                                    );
                                                                  }
                                                                } catch (e) {
                                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                                    SnackBar(backgroundColor: Colors.black45,
                                                                        content: Text('Video Not Deleted!',style: TextStyle(color: Colors.white),),
                                                                        behavior: SnackBarBehavior.floating,
                                                                        margin: EdgeInsets.only(
                                                                          bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                                                          left: 16,
                                                                          right: 16,
                                                                        ),shape: RoundedRectangleBorder(
                                                                          borderRadius: BorderRadius.circular(12),
                                                                          side: BorderSide(
                                                                            color: Colors.white70, // ✅ Border color
                                                                            width: 0.5,            // ✅ Border width
                                                                          ),
                                                                        )
                                                                    ),
                                                                  );
                                                                }
                                                                Navigator.pop(context);
                                                              }, child: Text('Delete'),style: ElevatedButton.styleFrom(
                                                                backgroundColor: Colors.black26, // 🔵 Button background color
                                                                foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                                                shadowColor: Colors.black,     // Shadow color
                                                                elevation: 5,                  // Button elevation
                                                              )),
                                                            ],
                                                          ),),
                                                        ],
                                                      ),
                                                    ));
                                                  },
                                                );
                                              },
                                            ),
                                            PopupMenuItem(
                                              child: Text(
                                                  'Rename',
                                                  style: TextStyle(
                                                      color:
                                                      Colors.white)),
                                              onTap: () {
                                                String str = file
                                                    .split(
                                                    '/')
                                                    .last;
                                                TextEditingController controller = TextEditingController();
                                                controller.text = str;

                                                showModalBottomSheet(
                                                  context:
                                                  context,
                                                  isScrollControlled:
                                                  true, // important!
                                                  backgroundColor:
                                                  Colors.black87,
                                                  builder: (context) {
                                                    return StatefulBuilder(builder: (context, setmodemState) {

                                                      controller.addListener(() {
                                                        setmodemState((){});
                                                      },);

                                                      return SafeArea(child: Container(height: MediaQuery.of(context).viewInsets.bottom > 0 ? kBottomNavigationBarHeight*8+17 : kBottomNavigationBarHeight*3,
                                                        width: MediaQuery.of(context).size.width,
                                                        decoration: BoxDecoration(
                                                            border: Border(top: BorderSide(width: 0.7,color: Colors.white))
                                                        ),
                                                        child: Padding(padding: EdgeInsets.only(top: 10),child: Column(
                                                          mainAxisAlignment: MainAxisAlignment.start,
                                                          children: [
                                                            Container(
                                                              width: MediaQuery.of(context).size.width*0.9,
                                                              height: 60,
                                                              alignment: Alignment.center,
                                                              child: TextField(
                                                                controller: controller,
                                                                style: TextStyle(color: Colors.white), // Input text color
                                                                decoration: InputDecoration(
                                                                  hintText: '$str',
                                                                  hintStyle: TextStyle(color: Colors.white70), // Hint text color
                                                                  filled: true,
                                                                  fillColor: Colors.black, // Background color
                                                                  border: OutlineInputBorder( // Optional: Add border
                                                                    borderRadius: BorderRadius.circular(10),
                                                                    borderSide: BorderSide.none,
                                                                  ),
                                                                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                                                  focusedBorder: OutlineInputBorder(          // Border when focused
                                                                    borderSide: BorderSide(color: Colors.orangeAccent.shade200, width: 2),
                                                                  ),
                                                                  enabledBorder: OutlineInputBorder(          // Border when enabled but not focused
                                                                    borderSide: BorderSide(color: Colors.orangeAccent.shade100),
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                            Padding(padding: EdgeInsets.only(right: 20),child:  Row(
                                                              mainAxisAlignment: MainAxisAlignment.end,
                                                              children: [
                                                                ElevatedButton(onPressed: () {
                                                                  Navigator.pop(context);
                                                                }, child: Text('Cancel'),style: ElevatedButton.styleFrom(
                                                                  backgroundColor: Colors.black26, // 🔵 Button background color
                                                                  foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                                                  shadowColor: Colors.black,     // Shadow color
                                                                  elevation: 5,                  // Button elevation
                                                                ),),
                                                                SizedBox(
                                                                  width: 10,
                                                                ),
                                                                ElevatedButton(onPressed: controller.text == file.split ('/').last ? null : () async
                                                                {
                                                                  try {
                                                                    // await renameVideoFile(MainPage.videoFiles[index], controller.text);
                                                                    await renameVideoFile(File(filteredVideos[index].path), controller.text);
                                                                    setState(() {

                                                                    });
                                                                    setmodemState((){});
                                                                    Navigator.pop(context);

                                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                                      SnackBar(backgroundColor: Colors.black54,
                                                                        content: Text('Renamed successfully',style: TextStyle(color: Colors.white),),
                                                                        behavior: SnackBarBehavior.floating,
                                                                        margin: EdgeInsets.only(
                                                                          bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                                                          left: 16,
                                                                          right: 16,
                                                                        ),shape: RoundedRectangleBorder(
                                                                          borderRadius: BorderRadius.circular(12),
                                                                          side: BorderSide(
                                                                            color: Colors.white70, // ✅ Border color
                                                                            width: 0.5,            // ✅ Border width
                                                                          ),
                                                                        ),
                                                                      ),
                                                                    );

                                                                  } catch (e) {
                                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                                      SnackBar(backgroundColor: Colors.black45,
                                                                          content: Text('Error Renaming!'),
                                                                          behavior: SnackBarBehavior.floating,
                                                                          margin: EdgeInsets.only(
                                                                            bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                                                            left: 16,
                                                                            right: 16,
                                                                          ),shape: RoundedRectangleBorder(
                                                                            borderRadius: BorderRadius.circular(12),
                                                                            side: BorderSide(
                                                                              color: Colors.white70, // ✅ Border color
                                                                              width: 0.5,            // ✅ Border width
                                                                            ),
                                                                          )
                                                                      ),
                                                                    );
                                                                  }

                                                                }, child: Text('Rename'),style: ElevatedButton.styleFrom(
                                                                  backgroundColor: Colors.black26, // 🔵 Button background color
                                                                  foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                                                  shadowColor: Colors.black,     // Shadow color
                                                                  elevation: 5,                  // Button elevation
                                                                ),),
                                                              ],
                                                            ),),
                                                          ],
                                                        ),),
                                                      ),);
                                                    },);
                                                  },
                                                );
                                              },
                                            ),
                                          ];
                                        },
                                      )
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(height: 17,child: Padding(padding: EdgeInsets.only(left: 9,right: 9),child: Text(
                            file.split('/').last,
                            overflow: TextOverflow
                                .ellipsis,
                            style: TextStyle(
                                color:
                                Colors.white),
                          ),),),
                        ],
                      ),
                    ),decoration: BoxDecoration(borderRadius: BorderRadius.all(Radius.circular(10))),
                  ),isSelected ? Stack(children: [Container(decoration: BoxDecoration(color: Colors.white24,borderRadius: BorderRadius.all(Radius.circular(10))),),Padding(padding: EdgeInsets.only(right: 10,top: 10),child: Row(mainAxisAlignment: MainAxisAlignment.end,children: [Icon(Icons.check_circle,color: Colors.orangeAccent[200],),],),),],) : SizedBox(),],),
                );

              },
              childCount: filteredVideos.length,
            ),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,mainAxisExtent: 150,
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
                  (context, index) => Container(height: isvisible == true ? kBottomNavigationBarHeight+20+Preferences.preferences!.getDouble('hights')!.toDouble()+kBottomNavigationBarHeight : kBottomNavigationBarHeight+13+Preferences.preferences!.getDouble('hights')!.toDouble()),
              childCount: 1,
            ),
          ),
        ],
      ), onRefresh: () async {
        await Future.delayed(Duration(seconds: 2));
        await requestMediaPermissionsAndScan();

      },),) : Center(
        child: Visibility(visible: isLoad == false,child: ElevatedButton(onPressed: () {

          setState(() {
            Preferences.preferences?.setBool('switch', true);
            print('Preferencess bool = ${Preferences.preferences?.getBool('switch')}');
            requestMediaPermissionsAndScan();
          });

        },style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueGrey,
          shadowColor: Colors.greenAccent[400],
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ), child: Text('access device permission',style: TextStyle(color: Colors.white),)),),
      ),
      Preferences.preferences?.getString('str') == 'added' ? Center(child: filteredAudios.length == 0 ? Center(
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            delay == 1
                ? Text(
              'No Audio Found!',
              style: TextStyle(
                  color: Colors.white),
            )
                : Text(
              'Loading...',
              style: TextStyle(
                  color: Colors.white),
            ),
          ],
        ),
      ) :  RefreshIndicator(backgroundColor: Colors.black87,color: Colors.orange,child: Column(children: [Expanded(child: Padding(padding: EdgeInsets.only(left: 12,right: 12),child: CustomScrollView(
        slivers: [
          SliverGrid(
            delegate: SliverChildBuilderDelegate(
                  (context, index) {

                // final file = MainPage.audioFiles[index].path;

                final file = filteredAudios[index].path;

                bool isSelected = selectedpath.contains(file);

                return InkWell(onTap: () async
                {

                  if(selectionMode == true)
                  {
                    setState(() {
                      if (isSelected)
                      {
                        selectedpath.remove(file);
                        if (selectedpath.isEmpty) selectionMode = false;
                      }
                      else
                      {
                        selectedpath.add(file);
                        print('list = ${selectedpath}');
                      }
                    });
                  }
                  else
                  {
                    if(str != '${file}' || str == '')
                    {
                      await player.setFilePath(file);
                      str = '${file}';
                      player.play();

                      player.setSpeed(1.0);

                      indexin = index;

                      print('Visible = ${isvisible}');

                      setState(() {
                        currentAudioIndex = index;
                        isvisible = true;
                        isPlaying = true;
                        isCompleted = false;
                        audioname = file.split('/').last;
                        stopseek = false;
                      });
                    }
                  }

                },
                  onLongPress: () {
                    setState(() {
                      print('SelectedMode On:');
                      selectionMode = true;
                      selectedpath.add(file);
                      print('list = ${selectedpath}');
                      deletetype = 'audio';
                      print('Delete type: = ${deletetype}');
                    });
                  },
                  child: Stack(children: [Container(decoration: BoxDecoration(color: Colors.black12,borderRadius: BorderRadius.all(Radius.circular(10)),),child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center,children: [Stack(children: [Container(height: 140,width: 150,decoration: BoxDecoration(color: Colors.black26,borderRadius: BorderRadius.all(Radius.circular(5),),border: Border.all(width: 0.1,color: Colors.white70),),alignment: Alignment.center,child: Icon(Icons.audio_file,size: 60,color: Colors.white70,),),selectionMode ? SizedBox() : PopupMenuButton(color: Colors
                      .black87,onOpened: () {
                    setState(() {
                      keyboard = true;
                    });

                    getMeta(file);

                    getFileSize(file);

                  },
                    iconColor:
                    Colors.white,itemBuilder: (context) {
                      return [PopupMenuItem(
                        child: Text(
                          'info',
                          style: TextStyle(
                              color:
                              Colors.white),
                        ),
                        onTap: () {

                          VAtype = 'audio';

                          Navigator.of(context).push(
                            PageRouteBuilder(
                              transitionDuration: Duration(milliseconds: 300),
                              pageBuilder: (context, animation, secondaryAnimation) => Infopage(duration: _duration,bitrate: bitrate,filepath: file,quality: quality,filesize: filesize,mimeType: mimeType,VAtype: VAtype,),
                              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                const begin = Offset(1.0, 0.0); // Start from right
                                const end = Offset.zero;
                                const curve = Curves.ease;

                                final tween =
                                Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                                final offsetAnimation = animation.drive(tween);

                                return SlideTransition(
                                  position: offsetAnimation,
                                  child: child,
                                );
                              },
                            ),
                          );

                          /* showModalBottomSheet(
                            context:
                            context,
                            isScrollControlled:
                            true, // important!
                            backgroundColor:
                            Colors.black87,
                            builder: (context) {
                              return SafeArea(child: Container(height: kBottomNavigationBarHeight*3,
                                  width: MediaQuery.of(context).size.width,
                                  decoration: BoxDecoration(
                                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
                                  ),alignment: Alignment.center,
                                  child: Center(
                                    child: Padding(padding: EdgeInsets.only(left: 10,right: 10),child: Container(width: MediaQuery.of(context).size.width,alignment: Alignment.center,child: SingleChildScrollView(
                                      child: Text(
                                        '${file.split('/').last}',
                                        style: TextStyle(color: Colors.white),
                                        overflow: TextOverflow.fade,
                                      ),
                                    ),),),
                                  )));
                            },
                          ); */

                        },
                      ),
                        PopupMenuItem(child: Text('Share'),onTap: () {
                          setState(() {
                            shareAudio(file);
                          });
                        },),
                        PopupMenuItem(
                          child: Text(
                            'Delete',
                            style: TextStyle(
                                color: Colors.white),
                          ),
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled:
                              true, // important!
                              backgroundColor:
                              Colors.black87,
                              builder: (context) {
                                return SafeArea(child: Container(height: kBottomNavigationBarHeight*3-12,
                                  width: MediaQuery.of(context).size.width,
                                  decoration: BoxDecoration(
                                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    children: [
                                      Padding(padding: EdgeInsets.only(left: 10,right: 10),child: Container(
                                        width: MediaQuery.of(context).size.width*0.9,height: 60,
                                        alignment: Alignment.center,
                                        child: SingleChildScrollView(
                                          child: Text(
                                            '${file.split('/').last}',
                                            style: TextStyle(color: Colors.white),
                                          ),
                                        ),
                                      ),),
                                      Padding(padding: EdgeInsets.only(right: 20),child: Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          ElevatedButton(onPressed: () {
                                            Navigator.pop(context);
                                          }, child: Text('Cancel'),style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.black26, // 🔵 Button background color
                                            foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                            shadowColor: Colors.black,     // Shadow color
                                            elevation: 5,                  // Button elevation
                                          )),
                                          SizedBox(
                                            width: 10,
                                          ),
                                          ElevatedButton(onPressed: () async {
                                            try {
                                              final filePath = file;
                                              final fileExists = await File(filePath).exists();

                                              if (fileExists) {
                                                await File(filePath).delete();
                                                setState(() {
                                                  MainPage.audioFiles.removeWhere((element) => element.path == filePath);
                                                  filteredAudios.removeWhere((element) => element.path == filePath);
                                                });
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(backgroundColor: Colors.black45,
                                                      content: Text('Deleted: ${filePath.split('/').last}',style: TextStyle(color: Colors.white),),
                                                      behavior: SnackBarBehavior.floating,
                                                      margin: EdgeInsets.only(
                                                        bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                                        left: 16,
                                                        right: 16,
                                                      ),shape: RoundedRectangleBorder(
                                                        borderRadius: BorderRadius.circular(12),
                                                        side: BorderSide(
                                                          color: Colors.white70, // ✅ Border color
                                                          width: 0.5,            // ✅ Border width
                                                        ),
                                                      )
                                                  ),
                                                );
                                              } else {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(backgroundColor: Colors.black45,
                                                      content: Text('Error Deleted: ${filePath.split('/').last}',style: TextStyle(color: Colors.white),),
                                                      behavior: SnackBarBehavior.floating,
                                                      margin: EdgeInsets.only(
                                                        bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                                        left: 16,
                                                        right: 16,
                                                      ),shape: RoundedRectangleBorder(
                                                        borderRadius: BorderRadius.circular(12),
                                                        side: BorderSide(
                                                          color: Colors.white70, // ✅ Border color
                                                          width: 0.5,            // ✅ Border width
                                                        ),
                                                      )
                                                  ),
                                                );
                                              }
                                            } catch (e) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(backgroundColor: Colors.black45,
                                                    content: Text('Video Not Deleted!',style: TextStyle(color: Colors.white),),
                                                    behavior: SnackBarBehavior.floating,
                                                    margin: EdgeInsets.only(
                                                      bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                                      left: 16,
                                                      right: 16,
                                                    ),shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(12),
                                                      side: BorderSide(
                                                        color: Colors.white70, // ✅ Border color
                                                        width: 0.5,            // ✅ Border width
                                                      ),
                                                    )
                                                ),
                                              );
                                            }
                                            Navigator.pop(context);
                                          }, child: Text('Delete'),style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.black26, // 🔵 Button background color
                                            foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                            shadowColor: Colors.black,     // Shadow color
                                            elevation: 5,                  // Button elevation
                                          )),
                                        ],
                                      ),),
                                    ],
                                  ),
                                ));
                              },
                            );
                          },
                        ),
                        PopupMenuItem(
                          child: Text(
                            'Rename',
                            style: TextStyle(
                                color: Colors.white),
                          ),
                          onTap: () {
                            String str = file
                                .split(
                                '/')
                                .last;

                            TextEditingController controller = TextEditingController();
                            controller.text = str;

                            showModalBottomSheet(
                              context: context,
                              isScrollControlled:
                              true, // important!
                              backgroundColor:
                              Colors.black87,
                              builder: (context) {
                                return StatefulBuilder(builder: (context, setmodemState) {

                                  controller.addListener(() {
                                    setmodemState((){});
                                  },);

                                  return SafeArea(child: Container(height: MediaQuery.of(context).viewInsets.bottom > 0 ? kBottomNavigationBarHeight*8+17 : kBottomNavigationBarHeight*3,
                                    width: MediaQuery.of(context).size.width,
                                    decoration: BoxDecoration(
                                        border: Border(top: BorderSide(width: 0.7,color: Colors.white))
                                    ),
                                    child: Padding(padding: EdgeInsets.only(top: 10),child: Column(
                                      mainAxisAlignment: MainAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: MediaQuery.of(context).size.width*0.9,
                                          height: 60,
                                          alignment: Alignment.center,
                                          child: TextField(
                                            controller: controller,
                                            style: TextStyle(color: Colors.white), // Input text color
                                            decoration: InputDecoration(
                                              hintText: '$str',
                                              hintStyle: TextStyle(color: Colors.white70), // Hint text color
                                              filled: true,
                                              fillColor: Colors.black, // Background color
                                              border: OutlineInputBorder( // Optional: Add border
                                                borderRadius: BorderRadius.circular(10),
                                                borderSide: BorderSide.none,
                                              ),
                                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                              focusedBorder: OutlineInputBorder(          // Border when focused
                                                borderSide: BorderSide(color: Colors.orangeAccent.shade200, width: 2),
                                              ),
                                              enabledBorder: OutlineInputBorder(          // Border when enabled but not focused
                                                borderSide: BorderSide(color: Colors.orangeAccent.shade100),
                                              ),
                                            ),
                                          ),
                                        ),
                                        Padding(padding: EdgeInsets.only(right: 20),child:  Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            ElevatedButton(onPressed: () {
                                              Navigator.pop(context);
                                            }, child: Text('Cancel'),style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.black26, // 🔵 Button background color
                                              foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                              shadowColor: Colors.black,     // Shadow color
                                              elevation: 5,                  // Button elevation
                                            ),),
                                            SizedBox(
                                              width: 10,
                                            ),
                                            ElevatedButton(onPressed: controller.text == file.split ('/').last ? null : () async {
                                              try {
                                                // await renameAudioFile(MainPage.audioFiles[index], controller.text);
                                                await renameAudioFile(File(filteredAudios[index].path), controller.text);
                                                setState(() {
                                                }); // Refresh the UI
                                                Navigator.pop(context);
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(backgroundColor: Colors.black54,
                                                    content: Text('Renamed successfully',style: TextStyle(color: Colors.white),),
                                                    behavior: SnackBarBehavior.floating,
                                                    margin: EdgeInsets.only(
                                                      bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                                      left: 16,
                                                      right: 16,
                                                    ),shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(12),
                                                      side: BorderSide(
                                                        color: Colors.white70, // ✅ Border color
                                                        width: 0.5,            // ✅ Border width
                                                      ),
                                                    ),
                                                  ),
                                                );

                                              } catch (e) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(backgroundColor: Colors.black45,
                                                      content: Text('Error Renaming!'),
                                                      behavior: SnackBarBehavior.floating,
                                                      margin: EdgeInsets.only(
                                                        bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                                        left: 16,
                                                        right: 16,
                                                      ),shape: RoundedRectangleBorder(
                                                        borderRadius: BorderRadius.circular(12),
                                                        side: BorderSide(
                                                          color: Colors.white70, // ✅ Border color
                                                          width: 0.5,            // ✅ Border width
                                                        ),
                                                      )
                                                  ),
                                                );
                                              }

                                            }, child: Text('Rename'),style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.black26, // 🔵 Button background color
                                              foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                              shadowColor: Colors.black,     // Shadow color
                                              elevation: 5,                  // Button elevation
                                            ),),
                                          ],
                                        ),),
                                      ],
                                    ),),
                                  ),);
                                },);
                              },
                            );
                          },
                        ),];
                    },),filteredAudios[index].path.split('/').last == audioname ? Positioned(right: 5,bottom: 5,child: Icon(Icons.play_circle,color: Colors.white,),) : SizedBox(),],),SizedBox(height: 10,),SizedBox(width: 150,child: Text('${file.split('/').last}',style: TextStyle(color: Colors.white),maxLines: 1,overflow: TextOverflow.ellipsis,),),],),),),isSelected ? Stack(children: [Container(decoration: BoxDecoration(color: Colors.white24,borderRadius: BorderRadius.all(Radius.circular(10)),),),Row(mainAxisAlignment: MainAxisAlignment.end,children: [Icon(Icons.check_circle,color: Colors.orange[200],),],),],) : SizedBox()],),);

              },
              childCount: filteredAudios.length,
            ),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 3,
              crossAxisSpacing: 3,mainAxisExtent: 220,
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
                  (context, index) => Container(height: isvisible == true ? kBottomNavigationBarHeight+Preferences.preferences!.getDouble('hights')!.toDouble()+kBottomNavigationBarHeight+kBottomNavigationBarHeight-30 : kBottomNavigationBarHeight+13+Preferences.preferences!.getDouble('hights')!.toDouble()),
              childCount: 1,
            ),
          ),
        ],
      ),),),],), onRefresh: () async {
        await Future.delayed(Duration(seconds: 2));
        await requestMediaPermissionsAndScan();
      },),) : Center(
        child: Visibility(visible: isLoad == false,child: ElevatedButton(onPressed: () {

          setState(() {
            requestMediaPermissionsAndScan();
          });

        },style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blueGrey,
          shadowColor: Colors.greenAccent[400],
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ), child: Text('access device permission',style: TextStyle(color: Colors.white),)),),
      ),
      Column(children: [SizedBox(height: 20,),Expanded(child: ListView(children: [InkWell(onTap: () {

        setState(() {

          if(Preferences.preferences?.getBool('switch') == true)
          {
            Preferences.preferences?.setBool('switch', false);
            print('Preferencess bool = ${Preferences.preferences?.getBool('switch')}');
          }
          else
          {
            Preferences.preferences?.setBool('switch', true);
            print('Preferencess bool = ${Preferences.preferences?.getBool('switch')}');
          }

        });

      },child: ListTile(title: Text('Auto Refresh'),trailing: Switch(value: Preferences.preferences?.getBool('switch') == true, onChanged: (value) {
        setState(() {

          if(Preferences.preferences?.getBool('switch') == true)
          {
            Preferences.preferences?.setBool('switch', false);
            print('Preferencess bool = ${Preferences.preferences?.getBool('switch')}');
          }
          else
          {
            Preferences.preferences?.setBool('switch', true);
            print('Preferencess bool = ${Preferences.preferences?.getBool('switch')}');
          }

        });
      },),),),InkWell(onTap: () {
        setState(() {

        });
      },child: ListTile(title: Text('Terms of Service'),),),InkWell(onTap: () {

      },child: ListTile(title: Text('Privacy Policy'),),),InkWell(onTap: () {

        setState(() {
          Navigator.of(context).push(
            PageRouteBuilder(
              transitionDuration: Duration(milliseconds: 300),
              pageBuilder: (context, animation, secondaryAnimation) => Aboutpage(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                const begin = Offset(1.0, 0.0); // Start from right
                const end = Offset.zero;
                const curve = Curves.ease;

                final tween =
                Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                final offsetAnimation = animation.drive(tween);

                return SlideTransition(
                  position: offsetAnimation,
                  child: child,
                );
              },
            ),
          );
        });

      },child: ListTile(title: Text('About'),),),],),),],),
    ];

    return PopScope(child: Stack(children: [
      SafeArea(child: Scaffold(backgroundColor: Colors.black87,body: Column(children: [Preferences.preferences?.getString('str') == 'added' ? Stack(children: [selectionMode ? Container(height: kBottomNavigationBarHeight,width: MediaQuery.of(context).size.width,alignment: Alignment.center,child: AppBar(automaticallyImplyLeading: false,backgroundColor: Colors.black,title: Text('Selected: ${selectedpath.length}'),leading: IconButton(onPressed: () {
        setState(() {
          selectedpath.clear();
          if (selectedpath.isEmpty) selectionMode = false;
        });
      }, icon: Icon(Icons.cancel),),actions: [IconButton(
        icon: Icon(Icons.create_new_folder),
        onPressed: () async {

          print('object =${MainPage.videoFiles[1].path}');

        },
      ),IconButton(onPressed: () async {

        await showModalBottomSheet(
          context:
          context,
          isScrollControlled:
          true, // important!
          backgroundColor:
          Colors.black87,
          builder: (context) {
            return SafeArea(child: Container(height: kBottomNavigationBarHeight*3-12,
              width: MediaQuery.of(context).size.width,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Padding(padding: EdgeInsets.only(left: 10,right: 10),child: Container(
                    width: MediaQuery.of(context).size.width*0.9,height: 60,
                    alignment: Alignment.center,
                    child: SingleChildScrollView(
                      child: Text(
                        '🗑 Delete ${selectedpath.length == 1 ? selectedpath[0].split('/').last : selectedpath.length} ${deletetype == 'video' ? 'Video' : 'Audio'}:',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),),
                  Padding(padding: EdgeInsets.only(right: 20),child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton(onPressed: () {
                        selectionMode = false;
                        selectedpath.clear();
                        Navigator.pop(context);
                        setState(() {

                        });
                      }, child: Text('Cancel'),style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black26, // 🔵 Button background color
                        foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                        shadowColor: Colors.black,     // Shadow color
                        elevation: 5,                  // Button elevation
                      )),
                      SizedBox(
                        width: 10,
                      ),
                      ElevatedButton(onPressed: () async
                      {

                        if(deletetype == 'video')
                        {
                          try
                          {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(backgroundColor: Colors.black45,
                                  content: Text('${selectedpath.length == 1 ? '${selectedpath[0].split('/').last}' : selectedpath.length} Video Deleted',style: TextStyle(color: Colors.white),),
                                  behavior: SnackBarBehavior.floating,
                                  margin: EdgeInsets.only(
                                    bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                    left: 16,
                                    right: 16,
                                  ),shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: Colors.white70, // ✅ Border color
                                      width: 0.5,            // ✅ Border width
                                    ),
                                  )
                              ),
                            );
                            await deleteSelectedVideo(selectedpath);
                            selectedpath.clear();
                            // MainPage.videoFiles.length;
                            // print('total video length = ${MainPage.videoFiles.length}');

                            setState(() {

                            });
                            selectionMode = false;
                          }
                          catch (e)
                          {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(backgroundColor: Colors.black45,
                                  content: Text('Video Not Deleted,Please Refresh Now!',style: TextStyle(color: Colors.white),),
                                  behavior: SnackBarBehavior.floating,
                                  margin: EdgeInsets.only(
                                    bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                    left: 16,
                                    right: 16,
                                  ),shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: Colors.white70, // ✅ Border color
                                      width: 0.5,            // ✅ Border width
                                    ),
                                  )
                              ),
                            );
                          }
                        }
                        else if(deletetype == 'audio')
                        {
                          try
                          {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(backgroundColor: Colors.black45,
                                  content: Text('${selectedpath.length == 1 ? '${selectedpath[0].split('/').last}' : selectedpath.length} Audio Deleted',style: TextStyle(color: Colors.white),),
                                  behavior: SnackBarBehavior.floating,
                                  margin: EdgeInsets.only(
                                    bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                    left: 16,
                                    right: 16,
                                  ),shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: Colors.white70, // ✅ Border color
                                      width: 0.5,            // ✅ Border width
                                    ),
                                  )
                              ),
                            );
                            await deleteSelectedAudio(selectedpath);
                            selectedpath.clear();
                            setState(() {

                            });
                            selectionMode = false;
                          }
                          catch (e)
                          {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(backgroundColor: Colors.black45,
                                  content: Text('Audio Not Deleted!',style: TextStyle(color: Colors.white),),
                                  behavior: SnackBarBehavior.floating,
                                  margin: EdgeInsets.only(
                                    bottom: isvisible == true ? kBottomNavigationBarHeight*3 : kBottomNavigationBarHeight*2, // BottomNavBar के ऊपर थोड़ा space
                                    left: 16,
                                    right: 16,
                                  ),shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: Colors.white70, // ✅ Border color
                                      width: 0.5,            // ✅ Border width
                                    ),
                                  )
                              ),
                            );
                          }
                        }

                        Navigator.pop(context);
                      }, child: Text('Delete'),style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black26, // 🔵 Button background color
                        foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                        shadowColor: Colors.black,     // Shadow color
                        elevation: 5,                  // Button elevation
                      )),
                    ],
                  ),),
                ],
              ),
            ));
          },
        );

        setState(() {
          selectedpath.clear();
          selectionMode = false;
        });

      }, icon: Icon(Icons.delete_outline)),],),decoration: BoxDecoration(borderRadius: BorderRadius.only(bottomLeft: Radius.circular(5),bottomRight: Radius.circular(5)),border: Border(bottom: BorderSide(color: Colors.white54,width: 0.5)),color: Colors.black),) : Stack(children: [Container(height: kBottomNavigationBarHeight,width: MediaQuery.of(context).size.width,alignment: Alignment.center,child: Stack(children: [Align(alignment: Alignment.center,child: Text('My Media',style: TextStyle(fontSize: 20),),),_selectedIndex == 2 ? SizedBox() : Positioned(right: 10,child: Align(alignment: Alignment.centerRight,child: IconButton(onPressed: () {

        setState(() {
          if(type == 'audio')
          {
            filteredAudios = List.from(filteredAudios);

            print('Audio Search selected');
          }
          else if(type == 'video')
          {
            filteredVideos = List.from(filteredVideos);

            print('Video Search selected');

          }

          isSearch = true;

        });

        /*  print('Preferencess Reaload = ${Preferences.preferences?.getBool('switch')}');
         showModalBottomSheet(isScrollControlled: true,context: context, builder: (context)
        {
          return Container(height: MediaQuery.of(context).size.height,color: Colors.black,child: StatefulBuilder(builder: (context, setModemState) {

            return Material(color: Colors.black,child: Center(child: Column(
              children: [
                AppBar(title: type == 'video' ? Text('Search your video') : Text('Search your audio'),),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: TextField(readOnly: keyboard,
                    controller: searchController,
                    decoration: InputDecoration(
                      labelText: type == 'video' ? "Search Video" : "Search Audio",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.search),
                    ),onChanged: (value) {
                      // Yahan tum apni filtering logic lagao
                      if(type == 'video')
                      {
                        filteredVideos = MainPage.videoFiles
                            .where((video) => video.path
                            .toLowerCase()
                            .contains(value.toLowerCase()))
                            .toList();
                      }
                      else
                      {
                        filteredAudios = MainPage.audioFiles
                            .where((video) => video.path
                            .toLowerCase()
                            .contains(value.toLowerCase()))
                            .toList();
                      }

                      setModemState(() {});
                    },onTap: () {
                      setModemState((){
                        keyboard = false;
                      });
                    },
                  ),
                ),
                Expanded(child: ListView.builder(
                  itemCount: filteredVideos.length,
                  itemBuilder: (context, indexi)
                  {
                    String fileName =
                        filteredVideos[indexi].path.split('/').last;
                    return InkWell(onTap: () async {

                      if(type == 'video')
                      {
                        await player.stop();
                        Navigator.push(context,
                            MaterialPageRoute(
                              builder: (context) {
                                return VlcVideoScreen(videoUrl: filteredVideos[indexi].path);
                              },
                            ));

                        setState(() {
                          isvisible = false;
                          keyboard = true;
                          audioname = '';
                          isPlaying = false;
                          isCompleted = true;
                          indexin = null;
                          str = '';
                        });
                      }
                      else
                      {
                        if(str != '${filteredAudios[indexi].path}' || str == '')
                        {
                          await player.setFilePath(filteredAudios[indexi].path);
                          str = '${filteredAudios[indexi].path}';
                          player.play();

                          player.setSpeed(1.0);

                          indexin = indexi;

                          print('Visible = ${isvisible}');

                          setModemState(() {
                            currentAudioIndex = indexi;
                            isvisible = true;
                            isPlaying = true;
                            isCompleted = false;
                            audioname = filteredAudios[indexi].path.split('/').last;
                            stopseek = false;
                          });
                        }
                      }

                      setModemState((){
                        keyboard = true;
                        print('keybord = ${keyboard}');
                      });

                    },child: ListTile(
                      leading: type == 'video' ? Icon(Icons.video_library) : Icon(Icons.audiotrack),
                      trailing: audioname == fileName ? Icon(Icons.play_circle) : null,
                      title: Text(fileName),
                    ),);
                  },
                ),),
                Container(height: MediaQuery.of(context).viewInsets.bottom,),
                MediaQuery.of(context).viewInsets.bottom > 0 ? SizedBox() : Container(color: Colors.black54,height: Preferences.preferences?.getDouble('hights'),),
              ],
            ),),);

          },),);
        },).then((_) {
          // ✅ BottomSheet close hone ke baad reset
          searchController.clear();
          filteredVideos = MainPage.videoFiles;
        });

         */

      }, icon: Icon(Icons.search_outlined),),),),isSearch == true ? AppBar(title: Container(color: Colors.black,height: kBottomNavigationBarHeight,width: MediaQuery.of(context).size.width*0.7,child: TextField(readOnly: keyboard,
        controller: searchController,
        decoration: InputDecoration(
        ),onChanged: (value) {

          //  Yahan tum apni filtering logic lagao
          if(type == 'video')
          {
            filteredVideos = MainPage.videoFiles
                .where((video) => video.path
                .toLowerCase()
                .contains(value.toLowerCase()))
                .toList();
          }
          else
          {
            filteredAudios = MainPage.audioFiles
                .where((video) => video.path
                .toLowerCase()
                .contains(value.toLowerCase()))
                .toList();
          }

          if(searchController.text.isEmpty)
          {
            if(type == 'video')
            {
              filteredVideos = List.from(filteredVideos);
            }
            else
            {
              filteredAudios = List.from(MainPage.audioFiles);
            }
          }

          setState(() {});
        },onTap: () {
          setState((){
            keyboard = false;
          });
        },
      ),),) : SizedBox(),],),decoration: BoxDecoration(borderRadius: BorderRadius.only(bottomLeft: Radius.circular(5),bottomRight: Radius.circular(5)),border: Border(bottom: BorderSide(color: Colors.white54,width: 0.5))),),isSearch == true ? Container(height: kBottomNavigationBarHeight+10,width: MediaQuery.of(context).size.width,alignment: Alignment.center,child: AppBar(title: Padding(padding: EdgeInsets.only(top: 3),child: Container(color: Colors.black,height: kBottomNavigationBarHeight-5,width: MediaQuery.of(context).size.width*0.7,child: TextField(readOnly: keyboard,
        controller: searchController,cursorColor: Colors.white,maxLines: 1,
        decoration: InputDecoration(labelText: type == 'video' ? 'Search your video' : 'Search your audio',labelStyle: TextStyle(color: Colors.white,fontSize: 15),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.grey, width: 1.5),
            borderRadius: BorderRadius.circular(12),
          ),

          // Focus hone par border ka color
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.white, width: 2),
            borderRadius: BorderRadius.circular(12),
          ),

          // Error state border
          errorBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.red, width: 2),
            borderRadius: BorderRadius.circular(12),
          ),
        ),onChanged: (value) {

          //  Yahan tum apni filtering logic lagao
          if(type == 'video')
          {
            filteredVideos = MainPage.videoFiles
                .where((video) => video.path
                .toLowerCase()
                .contains(value.toLowerCase()))
                .toList();
          }
          else
          {
            filteredAudios = MainPage.audioFiles
                .where((video) => video.path
                .toLowerCase()
                .contains(value.toLowerCase()))
                .toList();
          }

          if(searchController.text.isEmpty)
          {
            if(type == 'video')
            {
              filteredVideos = List.from(filteredVideos);
            }
            else
            {
              filteredAudios = List.from(MainPage.audioFiles);
            }
          }

          setState(() {});
        },onTap: () {
          setState((){
            keyboard = false;
          });
        },
      ),),),),decoration: BoxDecoration(borderRadius: BorderRadius.only(bottomLeft: Radius.circular(5),bottomRight: Radius.circular(5)),border: Border(bottom: BorderSide(color: Colors.blueGrey,width: 0.5))),) : SizedBox(),],),],) : SizedBox(),Expanded(child: _pages[_selectedIndex],),],),),),
      Align(alignment: Alignment.bottomCenter,child: isvisible == true ? Miniplayer(controller: _controller,
        minHeight: Preferences.preferences!.getDouble('hights')==0.0 ? kBottomNavigationBarHeight+70 : kBottomNavigationBarHeight+kBottomNavigationBarHeight+Preferences.preferences!.getDouble('hights')!.toDouble()+13,
        curve: Curves.linear, // No easing for snappier swipe
        duration: Duration(milliseconds: 150), // Faster animation
        maxHeight: MediaQuery.of(context).size.height,
        builder: (height, percentage) {

          // Animatedslide Animation
          WidgetsBinding.instance.addPostFrameCallback((_)
          {
            if (!mounted) return;

            Future.microtask(() {
              final shouldHide = percentage > 0.2;
              if (hideBottomBar != shouldHide) {
                setState(() {
                  hideBottomBar = shouldHide;
                });

              }
            });
          });

          final isExpanded = percentage >= 0.95;
          return RepaintBoundary(child: Stack(children: [GestureDetector(behavior: HitTestBehavior.opaque,onTap: isExpanded ? () {

            if (isExpanded) {
              // maybe show/hide controls etc.
            }

          } : (){

            if (!isExpanded) {
              // maybe show/hide controls etc.
            }

          },child: Stack(children: [Container(color: Colors.black54,child: SingleChildScrollView(physics: NeverScrollableScrollPhysics(),child: Opacity(opacity: percentage.clamp(0.0, 1.0)
            ,child: Container(height: MediaQuery.of(context).size.height,child: Stack(children: [Center(child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
              Container(height: 70,),Container(height: MediaQuery.of(context).size.height*0.3,width: MediaQuery.of(context).size.width*0.6,child: Icon(Icons.music_note,color: Colors.white,size: 100,),decoration: BoxDecoration(color: Colors.white12,borderRadius: BorderRadius.all(Radius.circular(10)),border: Border.all(color: Colors.white70,width: 2)),),Column(children: [Padding(padding: EdgeInsets.only(left: 15,right: 15),child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [Text('${formatDuration(currentPosition)}',style: TextStyle(color: Colors.white)),Text('${formatDuration(totalDuration)}',style: TextStyle(color: Colors.white),),],),),
                SliderTheme(data: SliderTheme.of(context).copyWith(
                  trackHeight: 0.5,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
                ),child: Slider(
                  activeColor: Colors.orange,
                  inactiveColor: Colors.white38,
                  min: 0,
                  max: totalDuration.inMilliseconds.toDouble(),
                  value: currentPosition.inMilliseconds.clamp(0, totalDuration.inMilliseconds).toDouble(),
                  onChanged: (value)
                  {
                    final newPosition = Duration(milliseconds: value.toInt());
                    player.seek(newPosition);

                  },
                  onChangeStart: (value)
                  {
                    seekstope = true;
                    player.pause();
                    setState(() {

                    });
                  },
                  onChangeEnd: (value)
                  {

                    seekstope = false;
                    // isPlaying = true;

                    if(isPlaying)
                    {
                      player.play();
                    }

                    setState(() {

                    });
                  },
                ),
                ),Padding(padding: EdgeInsets.only(bottom: 40),child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: Icon(Icons.skip_previous, color: Colors.white, size: 30),
                      onPressed: () async {

                        if (currentAudioIndex > 0)
                        {
                          currentAudioIndex--;
                          player.stop();

                          await player.setFilePath(MainPage.audioFiles[currentAudioIndex].path);
                          str = '${MainPage.audioFiles[currentAudioIndex].path}';
                          player.setSpeed(1.0);

                          player.play();
                          indexin = currentAudioIndex;
                        }
                        setState(() {
                          currentAudioIndex = currentAudioIndex;
                          audioname = MainPage.audioFiles[currentAudioIndex].path.split('/').last;
                          isvisible = true;
                          isPlaying = true;
                          isCompleted = false;
                          stopseek= false;
                        });

                      },
                    ),
                    IconButton(
                      icon: Icon(
                        isPlaying && seekstope == false && stopseek == false  ? Icons.pause_circle_outline : Icons.play_circle_outline,
                        color: Colors.white,
                        size: 50,
                      ),
                      onPressed: () async {

                        if (isPlaying)
                        {

                          stopseek = true;
                          player.pause();
                          setState(() {
                            isPlaying = false;
                            isCompleted = false;
                          });
                        }
                        else
                        {
                          if (isCompleted)
                          {

                            await player.setFilePath(filteredAudios[currentAudioIndex].path);
                            player.play();

                            setState(() {
                              isPlaying = true;
                              isCompleted = false;
                            });
                            isvisible = true;
                          }
                          else
                          {
                            // Resume normal playback
                            stopseek = false;
                            player.play();
                            setState(() {
                              isPlaying = true;
                            });
                          }
                        }

                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.skip_next, color: Colors.white, size: 30),
                      onPressed: () async {

                        if (currentAudioIndex < MainPage.audioFiles.length-1)
                        {
                          currentAudioIndex++;
                          player.stop();
                          await player.setFilePath(MainPage.audioFiles[currentAudioIndex].path);
                          str = '${MainPage.audioFiles[currentAudioIndex].path}';
                          player.setSpeed(1.0);
                          player.play();
                          indexin = currentAudioIndex;
                        }
                        setState(() {
                          currentAudioIndex = currentAudioIndex;
                          audioname = MainPage.audioFiles[currentAudioIndex].path.split('/').last;
                          isvisible = true;
                          isPlaying = true;
                          isCompleted = false;
                          stopseek = false;
                        });

                      },
                    ),
                  ],
                ),),],),],),),Padding(padding: EdgeInsets.only(top: 70),child: Row(mainAxisAlignment: MainAxisAlignment.end,children: [IconButton(onPressed: () {
              final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
              final Offset customOffset = Offset(overlay.size.width - 125, kToolbarHeight + 20); // adjust here
              showSpeedPopupMenu(context, customOffset);
            }, icon: Icon(Icons.speed)),SizedBox(width: 10,)],),),],),),),),),],),),
            Stack(children: [ClipRect(child: Stack(children: [GestureDetector(behavior: HitTestBehavior.opaque,onTap: isExpanded ? () {

            } : null,child: Container(color: Colors.black,child: SingleChildScrollView(physics: NeverScrollableScrollPhysics(),child: Stack(children: [IgnorePointer(ignoring: percentage >= 0.95,child: Container(height: 70, alignment: Alignment.center, color: Colors.black54,child: ClipRect(child: Stack(children: [Opacity(opacity: (1.0 - percentage).clamp(0.0, 1.0),child: Transform.translate(offset: Offset(0, percentage * 70),child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                LinearProgressIndicator(
                  value: totalDuration.inMilliseconds > 0
                      ? currentPosition.inMilliseconds / totalDuration.inMilliseconds
                      : 0,
                  color: Colors.orange,
                  backgroundColor: Colors.grey.shade800,
                  minHeight: 2,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    SizedBox(width: 10),
                    Icon(Icons.music_note_outlined, color: Colors.white, size: 30),
                    SizedBox(width: 10),
                    Container(
                      width: MediaQuery.of(context).size.width * 0.7,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${audioname}',
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    SizedBox(height: 65),
                  ],
                ),
              ],
            ),),),],),),),),],),),),),GestureDetector(behavior: HitTestBehavior.opaque,onTap: isExpanded ? () {

            } : null,child: Opacity(opacity: percentage.clamp(0.0, 1.0),child: Transform.translate(
              offset: Offset(0, (percentage * 70) - 70), // slide from -70 to 0
              child: Container(height: 70,child: Padding(padding: EdgeInsets.only(top: 5),child: AppBar(backgroundColor: Colors.black,title: Text('${audioname}',style: TextStyle(fontSize: 17),),),),),
            ),),),],),)],),GestureDetector(onTap: () {
              // Just consume the tap if expanded — don't let it collapse
              if (isExpanded) {
                // maybe show/hide controls etc.
              }
            },child: Padding(padding: EdgeInsets.only(top: 2,),child: Row(mainAxisAlignment: MainAxisAlignment.end,children: [Opacity(opacity: (1.0 - percentage).clamp(0.0, 1.0),child: Container(width: MediaQuery.of(context).size.width*0.3,height: 68,color: Colors.black87,alignment: Alignment.center,child:ClipRect(child: Transform.translate(offset: Offset(0, percentage * 70),child: isExpanded ? Text('') : Row(mainAxisAlignment: MainAxisAlignment.center,children: [Text('-${formatDuration(totalDuration - currentPosition)}',style: TextStyle(color: Colors.white)),IconButton(
              icon: Icon(
                isPlaying && !seekstope && !stopseek
                    ? Icons.pause_circle_outline
                    : Icons.play_circle_outline,
                color: Colors.white70,
                size: 38,
              ),
              onPressed: () async {
                if (isPlaying) {
                  stopseek = true;
                  player.pause();
                  setState(() {
                    isPlaying = false;
                    isCompleted = false;
                  });
                } else {
                  if (isCompleted) {
                    final path = filteredAudios[currentAudioIndex].path;

                    await player.setFilePath('${path}');
                    player.play();
                    setState(() {
                      isPlaying = true;
                      isCompleted = false;
                    });
                    isvisible = true;
                  } else {
                    stopseek = false;
                    player.play();
                    setState(() {
                      isPlaying = true;
                    });
                  }
                }
              },
            ),],),),),),),],),),),],),);
        },
      ) : null,),
      Preferences.preferences?.getString('str') == 'added' ? Positioned(left: 0,right: 0,bottom: 0,child: AnimatedSlide(
        duration: Duration(milliseconds: 300),
        offset: hideBottomBar == true ? Offset(0, 1) : Offset(0, 0),
        child: AnimatedOpacity(
          opacity: hideBottomBar ? 0.1 : 1.0,
          duration: Duration(milliseconds: 300),
          child: Stack(children: [Column(children: [Container(alignment: Alignment.center,child: BottomNavigationBar(backgroundColor: Colors.black,
            currentIndex: _selectedIndex,selectedItemColor: Colors.white,unselectedItemColor: Colors.white54,
            onTap: (int index) {

              if(_selectedIndex != index)
              {
                selectedpath.clear();
                searchController.clear();
                selectionMode = false;
                isSearch = false;
                deletetype = '';
              }
              setState(() {
                _selectedIndex = index;
                if(_selectedIndex == 0)
                {
                  type = 'video';
                  filteredVideos = List.from(MainPage.videoFiles);

                  print('Video selected');

                }
                else if(_selectedIndex == 1)
                {
                  print('Audios');
                  type = 'audio';
                  filteredAudios = List.from(MainPage.audioFiles);

                  print('Audio selected');

                }
              });
            },
            items: [
              BottomNavigationBarItem(
                icon: Icon(Icons.video_collection_outlined,color: Colors.white54,),activeIcon: Icon(Icons.video_collection,color: Colors.white,),
                label: 'Video',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.audiotrack_outlined,color: Colors.white54,),activeIcon: Icon(Icons.audiotrack,color: Colors.white,),
                label: 'Audio',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings_applications_outlined,color: Colors.white54,),activeIcon: Icon(Icons.settings_applications,color: Colors.white,),
                label: 'Settings',
              ),
            ],
          ),decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.white54,width: 0.5),),),),Container(color: Colors.black,height: Preferences.preferences!.getDouble('hights')!.toDouble(),),],),Positioned(left: 0,right: 0,bottom: 1,child: Container(height: Preferences.preferences!.getDouble('hights')!.toDouble(),color: Colors.black,),),],),),
      ),) : SizedBox(),
    ],),canPop: false,onPopInvoked: (didPop) {
      if (selectionMode)
      {
        // Disable selection mode instead of exiting
        setState(() {
          selectionMode = false;
          selectedpath.clear();
          if (selectedpath.isEmpty) selectionMode = false;
        });
      }
      else if(isSearch == true)
      {
        setState(() {
          isSearch = false;
          searchController.clear();

          if(type == 'audio')
          {
            filteredAudios = List.from(MainPage.audioFiles);

            print('filteredAudios list length: ${filteredAudios.length}');

            print('Audio Backed');
          }
          else if(type == 'video')
          {
            filteredVideos = List.from(MainPage.videoFiles);

            print('filteredVideos list length: ${filteredVideos.length}');

            print('Video Backed');

          }
          else
          {
            filteredAudios = List.from(MainPage.audioFiles);

            print('Audio Backed');

            filteredVideos = List.from(MainPage.videoFiles);

            print('Video backed');

          }

        });
      }
      else
      {
        SystemNavigator.pop();
      }
    },);
  }

  Future<void> shareVideo(String filePath) async
  {
    try {
      await Share.shareXFiles([XFile(filePath)],
          text: '${filePath.split('/').last}');
    } catch (e) {
      print("Error sharing video: $e");
    }
  }

  Future<void> shareAudio(String filePath) async
  {
    try {
      await Share.shareXFiles([XFile(filePath)],
          text: '${filePath.split('/').last}');
    } catch (e) {
      print("Error sharing video: $e");
    }
  }

  Future<void> deleteSelectedVideo(List<String> selectedFiles) async
  {
    for (var file in selectedFiles)
    {
      final filePath = file;
      final exists = await File(filePath).exists();

      if (exists) {
        await File(filePath).delete();
      }
    }

    setState(() {
      MainPage.videoFiles.removeWhere((file) => selectedFiles.contains(file.path));
      filteredVideos.removeWhere((file) => selectedFiles.contains(file.path));

      selectedpath.removeWhere((file) => selectedFiles.contains(file));
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.black45,
        content: Text('${selectedFiles.length} files deleted successfully'),
      ),
    );
  }

  Future<void> deleteSelectedAudio(List<String> selectedFiles) async
  {
    for (var file in selectedFiles)
    {
      final filePath = file;
      final exists = await File(filePath).exists();

      if (exists) {
        await File(filePath).delete();
      }
    }

    setState(() {
      MainPage.audioFiles.removeWhere((file) => selectedFiles.contains(file.path));
      filteredAudios.removeWhere((file) => selectedFiles.contains(file.path));

      selectedpath.removeWhere((file) => selectedFiles.contains(file));
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.black45,
        content: Text('${selectedFiles.length} files deleted successfully'),
      ),
    );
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
          player.setSpeed(0.5);
        },),
        PopupMenuItem<int>(value: 1, child: Text("Default"),onTap: () {
          player.setSpeed(1.0);
        },),
        PopupMenuItem<int>(value: 2, child: Text("1.5"),onTap: () {
          player.setSpeed(1.5);
        },),
        PopupMenuItem<int>(value: 3, child: Text("2.0"),onTap: () {
          player.setSpeed(2.0);
        },),
        PopupMenuItem<int>(value: 4, child: Text("2.5"),onTap: () {
          player.setSpeed(2.5);
        },),
        PopupMenuItem<int>(value: 5, child: Text("3.0"),onTap: () {
          player.setSpeed(3.0);
        },)
      ],
    );

    if (result != null) {
      print("Selected option: $result");
    }
  }


}


// GridView audio
/*
GridView.builder(itemCount: MainPage.audioFiles.length,gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2,mainAxisSpacing: 7,crossAxisSpacing: 7,mainAxisExtent: 220), itemBuilder: (context, index) {

        final file = MainPage.audioFiles[index].path;

        return InkWell(onTap: () async {

          await player.setFilePath(MainPage.audioFiles[index].path);
          player.play();

          indexin = index;

          print('Visible = ${isvisible}');

          setState(() {
            currentAudioIndex = index;
            isvisible = true;
            isPlaying = true;
            isCompleted = false;
            stopseek = false;
          });


        }, child: GestureDetector(child: Container(decoration: BoxDecoration(color: Colors.black12,borderRadius: BorderRadius.all(Radius.circular(10)),),child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center,children: [Stack(children: [Container(height: 140,width: 150,decoration: BoxDecoration(color: Colors.black26,borderRadius: BorderRadius.all(Radius.circular(5),),border: Border.all(width: 0.1,color: Colors.white70),),alignment: Alignment.center,child: Icon(Icons.audio_file,size: 60,color: Colors.white70,),),PopupMenuButton(color: Colors
            .black87,
          iconColor:
          Colors.white,itemBuilder: (context) {
          return [PopupMenuItem(
            child: Text(
              'info',
              style: TextStyle(
                  color:
                  Colors.white),
            ),
            onTap: () {

              showModalBottomSheet(
                context:
                context,
                isScrollControlled:
                true, // important!
                backgroundColor:
                Colors.black87,
                builder: (context) {
                  return SafeArea(child: Container(height: 150,
                      width: MediaQuery.of(context).size.width,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
                      ),alignment: Alignment.center,
                      child: Center(
                        child: Padding(padding: EdgeInsets.only(left: 10,right: 10),child: Container(width: MediaQuery.of(context).size.width,alignment: Alignment.center,child: SingleChildScrollView(
                          child: Text(
                            '${file.split('/').last}',
                            style: TextStyle(color: Colors.white),
                            overflow: TextOverflow.fade,
                          ),
                        ),),),
                      )));
                },
              );
            },
          ),
                  PopupMenuItem(
            child: Text(
              'Delete',
              style: TextStyle(
                  color: Colors.white),
            ),
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled:
                true, // important!
                backgroundColor:
                Colors.black87,
                builder: (context) {
                  return SafeArea(child: Container(height: 150,
                    width: MediaQuery.of(
                        context)
                        .size
                        .width,
                    decoration:
                    BoxDecoration(
                        borderRadius:
                        BorderRadius.vertical(
                            top: Radius
                                .circular(
                                20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
                    ),alignment: Alignment.center,
                    child: Center(child: Column(
                      mainAxisAlignment:
                      MainAxisAlignment
                          .spaceBetween,
                      children: [
                        Padding(padding: EdgeInsets.only(left: 10,right: 10,top: 13),child: Container(
                          width: MediaQuery.of(context).size.width,height: 60,
                          alignment: Alignment.center,
                          child: SingleChildScrollView(
                            child: Text(
                              '${file.split('/').last}',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),),
                        SizedBox(height: 20,),
                        Padding(padding: EdgeInsets.only(right: 20),child:  Row(
                          mainAxisAlignment:
                          MainAxisAlignment
                              .end,
                          children: [
                            ElevatedButton(onPressed: () {
                              Navigator.pop(context);
                            }, child: Text('Cancel'),style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black26, // 🔵 Button background color
                              foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                              shadowColor: Colors.black,     // Shadow color
                              elevation: 5,                  // Button elevation
                            )),
                            ElevatedButton(onPressed: () async {
                              try {
                                final filePath =
                                    file;
                                final fileExists =
                                await File(filePath).exists();

                                if (fileExists) {
                                  await File(filePath).delete();
                                  setState(() {
                                    MainPage.audioFiles.remove(file);
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Deleted: ${filePath.split('/').last}')),
                                  );
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('File not found.')),
                                  );
                                }
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Failed to delete file: $e')),
                                );
                              }
                              Navigator.pop(
                                  context);
                            }, child: Text('Delete'),style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black26, // 🔵 Button background color
                              foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                              shadowColor: Colors.black,     // Shadow color
                              elevation: 5,                  // Button elevation
                            )),
                          ],
                        ),),
                      ],
                    ),),
                  ),);
                },
              );
            },
          ),
                  PopupMenuItem(
            child: Text(
              'Rename',
              style: TextStyle(
                  color: Colors.white),
            ),
            onTap: () {

              TextEditingController controller = TextEditingController();
              controller.text = file.split('/').last;

              showModalBottomSheet(
                context: context,
                isScrollControlled:
                true, // important!
                backgroundColor:
                Colors.black87,
                builder: (context) {
                  return SafeArea(child: Container(height: MediaQuery.of(context).viewInsets.bottom > 0 ? 450 : 120,
                    width: MediaQuery.of(
                        context)
                        .size
                        .width,
                    decoration:
                    BoxDecoration(
                        borderRadius:
                        BorderRadius.vertical(
                            top: Radius
                                .circular(
                                20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisAlignment:
                        MainAxisAlignment
                            .start,
                        children: [
                          Container(
                            width: MediaQuery.of(context).size.width,
                            height: 60,
                            alignment:
                            Alignment
                                .center,
                            child:
                            SingleChildScrollView(
                              child: Padding(padding: EdgeInsets.only(left: 15,right: 15),child: TextField(
                                controller: controller,
                                style: TextStyle(color: Colors.white), // Input text color
                                decoration: InputDecoration(
                                  hintText: '${file.split('/').last}',
                                  hintStyle: TextStyle(color: Colors.white70), // Hint text color
                                  filled: true,
                                  fillColor: Colors.black, // Background color
                                  border: OutlineInputBorder( // Optional: Add border
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide.none,
                                  ),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                ),
                              ),),
                            ),
                          ),
                          SizedBox(
                            height: 10,
                          ),
                          Padding(padding: EdgeInsets.only(right: 10),child: Row(
                            mainAxisAlignment:
                            MainAxisAlignment
                                .end,
                            children: [
                              ElevatedButton(onPressed: () {
                                Navigator.pop(context);
                              }, child: Text('Cancel'),style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black26, // 🔵 Button background color
                                foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                shadowColor: Colors.black,     // Shadow color
                                elevation: 5,                  // Button elevation
                              )),
                              ElevatedButton(onPressed: () async {
                                try {
                                  await renameAudioFile(file, controller.text);
                                  setState(() {}); // Refresh the UI
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Renamed successfully')));
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Error renaming file: $e')));
                                }
                              }, child: Text('Rename'),style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black26, // 🔵 Button background color
                                foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                shadowColor: Colors.black,     // Shadow color
                                elevation: 5,                  // Button elevation
                              )),
                            ],
                          ),),
                        ],
                      ),
                    ),
                  ),);
                },
              );
            },
          ),];
        },),indexin == index ? Positioned(right: 5,bottom: 5,child: Icon(Icons.play_circle,color: Colors.white,),) : SizedBox(),],),SizedBox(height: 10,),SizedBox(width: 150,child: Text('${file.split('/').last}',style: TextStyle(color: Colors.white),maxLines: 1,overflow: TextOverflow.ellipsis,),),],),),),),);
      },)

 */

// GridView video
/*
GridView.builder(
        itemCount: MainPage.videoFiles.length,
        gridDelegate:
        SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 3,
          mainAxisSpacing: 3,mainAxisExtent: 150,),
        itemBuilder: (context, index)
        {
          final file = MainPage.videoFiles[index];

          return GestureDetector(
            onTap: () async {
              await player.stop();
              Navigator.push(context,
                  MaterialPageRoute(
                    builder: (context) {
                      return CustomVLCPlayer(index);
                    },
                  ));

              setState(() {
                isvisible = false;
                isPlaying = false;
                isCompleted = true;
                indexin = null;
              });
            },
            child: Container(
              child: Center(
                child: Column(mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Card(
                      color: Colors.black12,
                      child: SizedBox(
                        height: 120,
                        child: Stack(
                          children: [
                            Container(height: 120,decoration: BoxDecoration(color: Colors.black26,borderRadius: BorderRadius.all(Radius.circular(5),),border: Border.all(width: 0.1,color: Colors.white70),),alignment: Alignment.center,child: Icon(Icons.video_collection,size: 60,color: Colors.white70,),),
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment
                                  .end,
                              children: [
                                PopupMenuButton(
                                  color: Colors
                                      .black87,
                                  iconColor:
                                  Colors.white,
                                  itemBuilder:
                                      (context) {
                                    return [
                                      PopupMenuItem(
                                        child: Text(
                                          'info',
                                          style: TextStyle(
                                              color:
                                              Colors.white),
                                        ),
                                        onTap: () {
                                          String str = file
                                              .path
                                              .split(
                                              '/')
                                              .last;

                                          showModalBottomSheet(
                                            context:
                                            context,
                                            isScrollControlled:
                                            true, // important!
                                            backgroundColor:
                                            Colors.black87,
                                            builder: (context) {
                                              return SafeArea(child: Container(height: 150,
                                                  width: MediaQuery.of(context).size.width,
                                                  decoration: BoxDecoration(
                                                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
                                                  ),
                                                  child: Center(
                                                    child: Padding(padding: EdgeInsets.only(left: 10,right: 10),child: Container(width: MediaQuery.of(context).size.width,alignment: Alignment.center,child: SingleChildScrollView(
                                                      child: Text(
                                                        '${str}',
                                                        style: TextStyle(color: Colors.white),
                                                        overflow: TextOverflow.fade,
                                                      ),
                                                    ),),),
                                                  )));
                                            },
                                          );
                                        },
                                      ),
                                      PopupMenuItem(
                                        child: Text(
                                            'delete',
                                            style: TextStyle(
                                                color:
                                                Colors.white)),
                                        onTap: () {
                                          String str = file
                                              .path
                                              .split(
                                              '/')
                                              .last;

                                          showModalBottomSheet(
                                            context:
                                            context,
                                            isScrollControlled:
                                            true, // important!
                                            backgroundColor:
                                            Colors.black87,
                                            builder: (context) {
                                              return SafeArea(child: Container(height: 150,
                                                width: MediaQuery.of(context).size.width,
                                                decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
                                                ),
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                                  children: [
                                                    Padding(padding: EdgeInsets.only(left: 10,right: 10),child: Container(
                                                      width: MediaQuery.of(context).size.width,height: 60,
                                                      alignment: Alignment.center,
                                                      child: SingleChildScrollView(
                                                        child: Text(
                                                          '${str}',
                                                          style: TextStyle(color: Colors.white),
                                                        ),
                                                      ),
                                                    ),),
                                                    Padding(padding: EdgeInsets.only(right: 20),child: Row(
                                                      mainAxisAlignment: MainAxisAlignment.end,
                                                      children: [
                                                        ElevatedButton(onPressed: () {
                                                          Navigator.pop(context);
                                                        }, child: Text('Cancel'),style: ElevatedButton.styleFrom(
                                                          backgroundColor: Colors.black26, // 🔵 Button background color
                                                          foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                                          shadowColor: Colors.black,     // Shadow color
                                                          elevation: 5,                  // Button elevation
                                                        )),
                                                        SizedBox(
                                                          width: 10,
                                                        ),
                                                        ElevatedButton(onPressed: () async {
                                                          try {
                                                            final filePath = file.path;
                                                            final fileExists = await File(filePath).exists();

                                                            if (fileExists) {
                                                              await File(filePath).delete();
                                                              setState(() {
                                                                MainPage.videoFiles.remove(file);
                                                              });
                                                              ScaffoldMessenger.of(context).showSnackBar(
                                                                SnackBar(content: Text('Deleted: ${filePath.split('/').last}')),
                                                              );
                                                            } else {
                                                              ScaffoldMessenger.of(context).showSnackBar(
                                                                SnackBar(content: Text('File not found.')),
                                                              );
                                                            }
                                                          } catch (e) {
                                                            ScaffoldMessenger.of(context).showSnackBar(
                                                              SnackBar(content: Text('Failed to delete file: $e')),
                                                            );
                                                          }
                                                          Navigator.pop(context);
                                                        }, child: Text('Delete'),style: ElevatedButton.styleFrom(
                                                          backgroundColor: Colors.black26, // 🔵 Button background color
                                                          foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                                          shadowColor: Colors.black,     // Shadow color
                                                          elevation: 5,                  // Button elevation
                                                        )),
                                                      ],
                                                    ),),
                                                  ],
                                                ),
                                              ));
                                            },
                                          );
                                        },
                                      ),
                                      PopupMenuItem(
                                        child: Text(
                                            'Rename',
                                            style: TextStyle(
                                                color:
                                                Colors.white)),
                                        onTap: () {
                                          String str = file
                                              .path
                                              .split(
                                              '/')
                                              .last;
                                          TextEditingController controller = TextEditingController();
                                          controller.text = str;

                                          showModalBottomSheet(
                                            context:
                                            context,
                                            isScrollControlled:
                                            true, // important!
                                            backgroundColor:
                                            Colors.black87,
                                            builder: (context) {
                                              return SafeArea(child: Container(height: MediaQuery.of(context).viewInsets.bottom > 0 ? 450 : 120,
                                                width: MediaQuery.of(context).size.width,
                                                decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),border: Border(top: BorderSide(width: 1,color: Colors.white))
                                                ),
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment.start,
                                                  children: [
                                                    Container(
                                                      width: 380,
                                                      height: 60,
                                                      alignment: Alignment.center,
                                                      child: TextField(
                                                        controller: controller,
                                                        style: TextStyle(color: Colors.white), // Input text color
                                                        decoration: InputDecoration(
                                                          hintText: '$str',
                                                          hintStyle: TextStyle(color: Colors.white70), // Hint text color
                                                          filled: true,
                                                          fillColor: Colors.black, // Background color
                                                          border: OutlineInputBorder( // Optional: Add border
                                                            borderRadius: BorderRadius.circular(10),
                                                            borderSide: BorderSide.none,
                                                          ),
                                                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                                        ),
                                                      ),
                                                    ),
                                                    Padding(padding: EdgeInsets.only(right: 20),child:  Row(
                                                      mainAxisAlignment: MainAxisAlignment.end,
                                                      children: [
                                                        ElevatedButton(onPressed: () {
                                                          Navigator.pop(context);
                                                        }, child: Text('Cancel'),style: ElevatedButton.styleFrom(
                                                          backgroundColor: Colors.black26, // 🔵 Button background color
                                                          foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                                          shadowColor: Colors.black,     // Shadow color
                                                          elevation: 5,                  // Button elevation
                                                        ),),
                                                        SizedBox(
                                                          width: 10,
                                                        ),
                                                        ElevatedButton(onPressed: () async {
                                                          try {
                                                            await renameVideoFile(file, controller.text);
                                                            setState(() {}); // Refresh the UI
                                                            Navigator.pop(context);
                                                            ScaffoldMessenger.of(context).showSnackBar(
                                                                SnackBar(content: Text('Renamed successfully')));
                                                          } catch (e) {
                                                            ScaffoldMessenger.of(context).showSnackBar(
                                                                SnackBar(content: Text('Error renaming file: $e')));
                                                          }

                                                        }, child: Text('Rename'),style: ElevatedButton.styleFrom(
                                                          backgroundColor: Colors.black26, // 🔵 Button background color
                                                          foregroundColor: Colors.orangeAccent, // ⚪ Text/Icon color
                                                          shadowColor: Colors.black,     // Shadow color
                                                          elevation: 5,                  // Button elevation
                                                        ),),
                                                      ],
                                                    ),),
                                                  ],
                                                ),
                                              ),);
                                            },
                                          );
                                        },
                                      ),
                                    ];
                                  },
                                )
                              ],
                            )
                          ],
                        ),
                      ),
                    ),
                    Container(height: 17,child: Padding(padding: EdgeInsets.only(left: 9,right: 9),child: Text(
                      file.path
                          .split('/')
                          .last,
                      overflow: TextOverflow
                          .ellipsis,
                      style: TextStyle(
                          color:
                          Colors.white),
                    ),),),
                  ],
                ),
              ),
            ),
          );
        },
      )

 */

// Miniplayer
/*
Miniplayer(controller: _controller,
        minHeight: 130 + MediaQuery.of(context).viewPadding.bottom,
        curve: Curves.linear, // No easing for snappier swipe
        duration: Duration(milliseconds: 150), // Faster animation
        maxHeight: MediaQuery.of(context).size.height,
        builder: (height, percentage) {

          // Animatedslide Animation
          WidgetsBinding.instance.addPostFrameCallback((_)
          {
            if (!mounted) return;

            Future.microtask(() {
              final shouldHide = percentage > 0.2;
              if (hideBottomBar != shouldHide) {
                setState(() {
                  hideBottomBar = shouldHide;
                });

              }
            });
          });

          final isExpanded = percentage >= 0.95;
          return RepaintBoundary(child: Stack(children: [GestureDetector(behavior: HitTestBehavior.opaque,onTap: isExpanded ? () {

          } : null,child: Container(color: Colors.black26,child: SingleChildScrollView(physics: NeverScrollableScrollPhysics(),child: Stack(children: [Opacity(opacity: (1.0 - percentage).clamp(0.0, 1.0),child: IgnorePointer(ignoring: percentage >= 0.95,child: Container(
            height: 70,
            alignment: Alignment.center,
            color: Colors.black, // Optional
            child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                LinearProgressIndicator(
                  value: totalDuration.inMilliseconds > 0
                      ? currentPosition.inMilliseconds / totalDuration.inMilliseconds
                      : 0,
                  color: Colors.orange,
                  backgroundColor: Colors.grey.shade800,
                  minHeight: 2,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,children: [
                  SizedBox(width: 10,),
                  Icon(Icons.music_note_outlined,color: Colors.white,size: 30,),
                  SizedBox(width: 10,),
                  Container(width: 250,child: Text(
                    '${MainPage.audioFiles[currentAudioIndex].path.split('/').last}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    style: const TextStyle(color: Colors.white),
                  ),),
                  SizedBox(height: 65,)
                ],
                ),
              ],
            ),
          ),),),Opacity(opacity: percentage.clamp(0.0, 1.0)
            ,child: Container(height: MediaQuery.of(context).size.height,child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [
              Padding(padding: EdgeInsets.only(top: 30),child: Container(child: AppBar(iconTheme: IconThemeData(color: Colors.white),backgroundColor: Colors.transparent,title: Text(
                MainPage.audioFiles[currentAudioIndex].path.split('/').last,
                style: TextStyle(color: Colors.white),
                overflow: TextOverflow.fade,
              ),),),),Container(height: 250,width: 250,child: Icon(Icons.music_note,color: Colors.white,size: 100,),decoration: BoxDecoration(color: Colors.white12,borderRadius: BorderRadius.all(Radius.circular(10)),border: Border.all(color: Colors.white70,width: 2)),),Column(children: [Padding(padding: EdgeInsets.only(left: 15,right: 15),child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [Text('${formatDuration(currentPosition)}',style: TextStyle(color: Colors.white)),Text('${formatDuration(totalDuration)}',style: TextStyle(color: Colors.white),),],),),
                SliderTheme(data: SliderTheme.of(context).copyWith(
                  trackHeight: 0.5,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
                ),child: Slider(
                  activeColor: Colors.orange,
                  inactiveColor: Colors.white38,
                  min: 0,
                  max: totalDuration.inMilliseconds.toDouble(),
                  value: currentPosition.inMilliseconds.clamp(0, totalDuration.inMilliseconds).toDouble(),
                  onChanged: (value)
                  {
                    final newPosition = Duration(milliseconds: value.toInt());
                    player.seek(newPosition);

                  },
                  onChangeStart: (value)
                  {
                    seekstope = true;
                    player.pause();
                    setState(() {

                    });
                  },
                  onChangeEnd: (value)
                  {

                    seekstope = false;
                    // isPlaying = true;

                    if(isPlaying)
                    {
                      player.play();
                    }

                    setState(() {

                    });
                  },
                ),
                ),Padding(padding: EdgeInsets.only(bottom: 40),child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: Icon(Icons.skip_previous, color: Colors.white, size: 30),
                      onPressed: () async {

                        if (currentAudioIndex > 0)
                        {
                          currentAudioIndex--;
                          await player.stop();

                          await player.setFilePath(MainPage.audioFiles[currentAudioIndex].path);

                          await player.play();
                          indexin = currentAudioIndex;
                        }
                        setState(() {
                          currentAudioIndex = currentAudioIndex;
                          isvisible = true;
                          isPlaying = true;
                          isCompleted = false;
                          stopseek= false;
                        });

                      },
                    ),
                    IconButton(
                      icon: Icon(
                        isPlaying && seekstope == false && stopseek == false  ? Icons.pause_circle_outline : Icons.play_circle_outline,
                        color: Colors.white,
                        size: 50,
                      ),
                      onPressed: () async {

                        if (isPlaying)
                        {

                          stopseek = true;
                          await player.pause();
                          setState(() {
                            isPlaying = false;
                            isCompleted = false;
                          });
                        }
                        else
                        {
                          if (isCompleted)
                          {
                            // Audio finished: set source again before replay
                            final path = MainPage.audioFiles[currentAudioIndex].path;
                            await player.setFilePath(MainPage.audioFiles[currentAudioIndex].path);
                            await player.play();

                            setState(() {
                              isPlaying = true;
                              isCompleted = false;
                            });
                            isvisible = true;
                          }
                          else
                          {
                            // Resume normal playback
                            stopseek = false;
                            await player.play();
                            setState(() {
                              isPlaying = true;
                            });
                          }
                        }

                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.skip_next, color: Colors.white, size: 30),
                      onPressed: () async {

                        if (currentAudioIndex < MainPage.audioFiles.length-1)
                        {
                          currentAudioIndex++;
                          await player.stop();
                          await player.setFilePath(MainPage.audioFiles[currentAudioIndex].path);
                          await player.play();
                          indexin = currentAudioIndex;
                        }
                        setState(() {
                          currentAudioIndex = currentAudioIndex;
                          isvisible = true;
                          isPlaying = true;
                          isCompleted = false;
                          stopseek = false;
                        });

                      },
                    ),
                  ],
                ),),],),],),),),),],),),),),GestureDetector(onTap: () {
            // Just consume the tap if expanded — don't let it collapse
            if (isExpanded) {
              // maybe show/hide controls etc.
            }
          },child: Opacity(opacity: (1.0 - percentage).clamp(0.0, 1.0),child: Padding(padding: EdgeInsets.only(top: 2),child: Row(mainAxisAlignment: MainAxisAlignment.end,children: [Container(width: 120,height: 68,color: Colors.black87,alignment: Alignment.center,child: isExpanded ? Text('') : Row(mainAxisAlignment: MainAxisAlignment.end,children: [Text('-${formatDuration(totalDuration - currentPosition)}',style: TextStyle(color: Colors.white)),IconButton(
            icon: Icon(
              isPlaying && !seekstope && !stopseek
                  ? Icons.pause_circle_outline
                  : Icons.play_circle_outline,
              color: Colors.white70,
              size: 40,
            ),
            onPressed: () async {
              if (isPlaying) {
                stopseek = true;
                await player.pause();
                setState(() {
                  isPlaying = false;
                  isCompleted = false;
                });
              } else {
                if (isCompleted) {
                  final path = MainPage.audioFiles[currentAudioIndex].path;

                  await player.setFilePath('${path}');
                  await player.play();
                  setState(() {
                    isPlaying = true;
                    isCompleted = false;
                  });
                  isvisible = true;
                } else {
                  stopseek = false;
                  await player.play();
                  setState(() {
                    isPlaying = true;
                  });
                }
              }
            },
          ),SizedBox(width: 5,)],),),],),),),),],),);
        },
      )

 */