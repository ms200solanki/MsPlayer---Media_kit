

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'DbHelper.dart';
import 'main.dart';


class Splashscreen extends StatefulWidget
{
  const Splashscreen({super.key});

 // static Database? myDB;

  @override
  State<Splashscreen> createState() => _SplashscreenState();
}

class _SplashscreenState extends State<Splashscreen>
{

  @override
  void initState()
  {
    // TODO: implement initState
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((timeStamp)
    {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future.delayed(Duration(milliseconds: 200)); // Allow system time to apply insets

        final navBarHeight = MediaQuery.of(context).padding.bottom;
        print("🔻 Navigation Bar Height: $navBarHeight");

        Preferences.preferences?.setDouble('hights', navBarHeight);
        print('Preferences = ${Preferences.preferences?.getDouble('hights')}');

        final BarHeight = MediaQuery.of(context).size.height/6.6;
        print("🔻 Navigation Bar Height: $BarHeight");

        Preferences.preferences?.setDouble('bars', BarHeight);
        print('Preferences = ${Preferences.preferences?.getDouble('bars')}');

      });

    },);

    Future.delayed(Duration(milliseconds: 700)).then((value)
    {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    },);

    Future.delayed(Duration(milliseconds: 700)).then((value) {
      Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => MainPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
          transitionDuration: Duration(milliseconds: 700), // Adjust as needed
        ),
      );

    },);

    initdata();

  }


  @override
  Widget build(BuildContext context)
  {
    return PopScope(
        canPop: false,
        child: SafeArea(
            child: Scaffold(
             backgroundColor: Colors.black,
            )));
  }

  initdata()
  async {

    Future.delayed(Duration(milliseconds: 200)).then((value) async {

      // && Preferences.preferences?.getBool('switch') == true
      if(Preferences.preferences?.getString('str') == 'added')
      {
        MainPage.videoFiles = await DbHelper.getAllVideos();
        MainPage.audioFiles = await DbHelper.getAllAudios();
        print('SplashScreen VideoFiles Length = ${MainPage.videoFiles.length}');
        print('SplashScreen AudioFiles Length = ${MainPage.audioFiles.length}');
      }

    },);

  }

}
