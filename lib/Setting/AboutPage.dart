import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class Aboutpage extends StatefulWidget
{
  const Aboutpage({super.key});

  @override
  State<Aboutpage> createState() => _AboutpageState();
}

class _AboutpageState extends State<Aboutpage>
{
  @override
  Widget build(BuildContext context)
  {
      return SafeArea(child: Scaffold(backgroundColor: Colors.black,body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [Container(height: kBottomNavigationBarHeight,width: MediaQuery.of(context).size.width,alignment: Alignment.center,child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,children: [IconButton(onPressed: () {
        Navigator.pop(context);
      }, icon: Icon(CupertinoIcons.left_chevron,color: Colors.white,)),Text('About',style: TextStyle(color: Colors.white,fontSize: 20),),IconButton(onPressed: () {

      }, icon: Icon(CupertinoIcons.right_chevron,color: Colors.black,)),],),decoration: BoxDecoration(borderRadius: BorderRadius.only(bottomLeft: Radius.circular(5),bottomRight: Radius.circular(5)),border: Border(bottom: BorderSide(color: Colors.white54,width: 0.5))),),Column(children: [CircleAvatar(backgroundImage: AssetImage('assets/vlc.png',),radius: 50,),SizedBox(height: 30,),Padding(padding: EdgeInsets.only(left: 15,right: 15),child: Text(
        "This app is a lightweight video & music player built with Android & IOS. "
            "It supports all popular video and audio formats, offers subtitle support, "
            "multiple audio tracks, gesture controls, and background playback for both "
            "music and videos.",
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 16,
          height: 1.4,
        ),
      ),),SizedBox(height: 30,),Row(mainAxisAlignment: MainAxisAlignment.center,children: [Text('version: ',style: TextStyle(color: Colors.orange,fontSize: 16),),Text('1.0.0',style: TextStyle(color: Colors.white),)],),],),SizedBox()],),),),);
  }
}
