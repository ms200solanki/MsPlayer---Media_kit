
import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';


class DbHelper
{
  static Future<Database> createdb()
  async {

    var databasesPath = await getDatabasesPath();
    String path = join(databasesPath,"vlc.db");

   // await deleteDatabase(path);

    Database database = await openDatabase(path, version: 1, onCreate: (Database db, int version) async
    {
      await db.execute('create table video (id integer primary key,path text)');
      await db.execute('create table audio (id integer primary key,path text)');
    });

    return database;
  }

  static Future<void> insertAllVideos(List<FileSystemEntity> files) async
  {
    Database db = await createdb();

    await db.delete("video");

    Batch batch = db.batch();

    for (var file in files)
    {
      batch.insert("video", {"path": file.path});
    }

    await batch.commit(noResult: true);
  }

  static Future<List<FileSystemEntity>> getAllVideos() async
  {
    Database db = await createdb();
    List<Map<String, dynamic>> result = await db.query("video");

    print('Video Result List length (Database) = ${result.length}');

    return result
        .map((row) => File(row['path']) as FileSystemEntity)
        .toList();

  }

  static Future<void> insertAllAudios(List<FileSystemEntity> files) async
  {
    Database db = await createdb();

    await db.delete("audio");

    Batch batch = db.batch();

    for (var file in files)
    {
      batch.insert("audio", {"path": file.path});
    }

    await batch.commit(noResult: true);
  }

  static Future<List<FileSystemEntity>> getAllAudios() async
  {
    Database db = await createdb();
    List<Map<String, dynamic>> result = await db.query("audio");

    print('Audio Result List length (Database) = ${result.length}');

    return result
        .map((row) => File(row['path']) as FileSystemEntity)
        .toList();

  }

}