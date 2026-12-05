import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:fpdart/fpdart.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:trello_clone/app.dart';
import 'package:trello_clone/core/database/app_database.dart';
import 'package:trello_clone/core/database/database_bootstrap.dart';
import 'package:trello_clone/core/database/database_fatal_error_app.dart';
import 'package:trello_clone/core/di/injection.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:trello_clone/features/auth/presentation/bloc/auth_event.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final supportDirectory = await getApplicationSupportDirectory();
  final dbPath = path.join(supportDirectory.path, 'app.db');
  // Integrity check and pre-migration backup finish before any router exists.
  final prepared = await DatabaseBootstrap().prepare(dbPath);

  switch (prepared) {
    case Left():
      runApp(const DatabaseFatalErrorApp());
    case Right():
      await _openDatabase(dbPath);
  }
}

Future<void> _openDatabase(String dbPath) async {
  final database = AppDatabase(NativeDatabase(File(dbPath)));
  try {
    await database.customSelect('SELECT 1').get();
  } on Exception {
    await _closeQuietly(database);
    runApp(const DatabaseFatalErrorApp());
    return;
  }

  configureDependencies(database: database);
  sl<AuthBloc>().add(const AuthEvent.started());
  runApp(const TrelloApp());
}

Future<void> _closeQuietly(AppDatabase database) async {
  try {
    await database.close();
  } on Exception {
    // Opening already failed. Still show the fatal screen.
  }
}
