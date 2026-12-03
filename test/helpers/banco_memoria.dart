import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:vaquinha_facil/core/database/app_database.dart';

/// Banco SQLite em memória, novo a cada teste.
AppDatabase bancoEmMemoria() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}
