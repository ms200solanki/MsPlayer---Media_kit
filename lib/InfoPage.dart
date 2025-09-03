import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class Infopage extends StatefulWidget {
  int duration;
  int bitrate;
  String filepath;
  String quality;
  String filesize;
  String mimeType;

  String VAtype;

  Infopage(
      {super.key,
      required this.duration,
      required this.bitrate,
      required this.filepath,required this.quality,required this.filesize,required this.mimeType,required this.VAtype});

  @override
  State<Infopage> createState() => _InfopageState();
}

class _InfopageState extends State<Infopage>
{

  @override
  void initState() 
  {
    // TODO: implement initState
    super.initState();

  }

  String _formatDuration(Duration duration)
  {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    final twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return '${duration.inHours > 0 ? '${twoDigits(duration.inHours)}:' : ''}$twoDigitMinutes:$twoDigitSeconds';
  }

  String formatBitrate(int? bps)
  {
    if (bps == null) return "Unknown";

    if (bps >= 1000000) {
      // Convert to Mbps
      double mbps = bps / 1000000;
      return "${mbps.toStringAsFixed(2)} Mbps";
    } else {
      // Convert to Kbps
      double kbps = bps / 1000;
      return "${kbps.toStringAsFixed(0)} Kbps";
    }
  }

  @override
  Widget build(BuildContext context)
  {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text('Info'),
      ),backgroundColor: Colors.black,
      body: Center(
        child: Column(
          children: [
           Align(alignment: Alignment.topLeft,child: Container(height: MediaQuery.of(context).size.height*0.2,width: MediaQuery.of(context).size.width*0.5,child: widget.VAtype=='video' ? Icon(Icons.video_collection_outlined,size: MediaQuery.of(context).size.width/3.0,) : Icon(Icons.audio_file_outlined,size: MediaQuery.of(context).size.width/3.0,),),),
           Container(height: MediaQuery.of(context).size.width*0.1,width: MediaQuery.of(context).size.width*0.9,child: Text('${widget.filepath.split('/').last}',overflow: TextOverflow.ellipsis,),),
           Container(height: 2,color: Colors.white,),
           SingleChildScrollView(child: Column(children: [
             SizedBox(height: 10,),
             Container(width: MediaQuery.of(context).size.width*0.9,child: Text('\n${widget.filepath}'),),
             SizedBox(height: 20,),
             Container(width: MediaQuery.of(context).size.width*0.9,child: Align(alignment: Alignment.topLeft,child: Row(children: [Icon(CupertinoIcons.time_solid,size: 18,),SizedBox(width: 20,),Text('Length:\n ${_formatDuration(Duration(milliseconds: widget.duration))}'),],),),),
             SizedBox(height: 20,),
             Container(width: MediaQuery.of(context).size.width*0.9,child: Align(alignment: Alignment.topLeft,child: Row(children: [Icon(CupertinoIcons.square_list,size: 18,),SizedBox(width: 20,),Text('Size:\n ${widget.filesize}'),],),),),
             SizedBox(height: 20,),
             Container(width: MediaQuery.of(context).size.width*0.9,child: Align(alignment: Alignment.topLeft,child: Text('BitRate: ${formatBitrate(widget.bitrate)}'),),),
             SizedBox(height: widget.VAtype == 'video' ? 10 : 0,),
             widget.VAtype == 'video' ? Container(width: MediaQuery.of(context).size.width*0.9,child: Align(alignment: Alignment.topLeft,child: Text('Resolution: ${widget.quality}'),),) : SizedBox(),
             SizedBox(height: 10,),
             Container(width: MediaQuery.of(context).size.width*0.9,child: Align(alignment: Alignment.topLeft,child: Text('mimeType: ${widget.mimeType.split('/').last}'),),),
           ],),),
          ],
        ),
      ),
    );
  }
}
