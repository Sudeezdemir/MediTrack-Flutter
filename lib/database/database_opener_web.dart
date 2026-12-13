import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

Future<void> configureDatabaseFactory() async {
  databaseFactory = databaseFactoryFfiWeb;
}

Future<Database> openInMemoryDatabase(
  Future<void> Function(Database db, int version) onCreate,
) async {
  throw UnsupportedError('Bellek içi veritabanı yalnızca testlerde kullanılır.');
}
