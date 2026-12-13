import 'package:sqflite/sqflite.dart';

Future<void> configureDatabaseFactory() async {
  throw UnsupportedError('Bu platformda veritabanı desteklenmiyor.');
}

Future<Database> openInMemoryDatabase(
  Future<void> Function(Database db, int version) onCreate,
) async {
  throw UnsupportedError('Bellek içi veritabanı bu platformda kullanılamaz.');
}
