import 'dart:io';

import 'package:desks/app.dart';
import 'package:desks/core/database/app_database.dart';
import 'package:desks/core/database/database_bootstrap.dart';
import 'package:desks/core/database/database_fatal_error_app.dart';
import 'package:desks/core/di/injection.dart';
import 'package:desks/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:desks/features/auth/presentation/bloc/auth_event.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:fpdart/fpdart.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await buildRootApp());
}

/// Prepares storage, opens the database, wires DI, and builds the root widget.
///
/// Any failure (including [Error] / [StateError] during directory lookup,
/// bootstrap, database open, or `onUpgrade`) closes an opened handle and
/// returns [DatabaseFatalErrorApp] instead of throwing or mounting `GoRouter`.
Future<Widget> buildRootApp({
  Future<Directory> Function()? getSupportDirectory,
  DatabaseBootstrap? bootstrap,
  AppDatabase Function(String dbPath)? openDatabase,
  void Function(AppDatabase database)? registerDependencies,
  void Function()? onDependenciesReady,
  Widget Function()? buildApp,
}) async {
  final resolveDir = getSupportDirectory ?? getApplicationSupportDirectory;
  final bootstrapper = bootstrap ?? DatabaseBootstrap();
  final openDb = openDatabase ?? _defaultOpenDatabase;
  final wireDependencies =
      registerDependencies ?? ((db) => configureDependencies(database: db));
  final onReady =
      onDependenciesReady ??
      (() => sl<AuthBloc>().add(const AuthEvent.started()));
  final appBuilder = buildApp ?? (() => const DesksApp());

  AppDatabase? database;
  try {
    final supportDirectory = await resolveDir();
    final dbPath = path.join(supportDirectory.path, 'app.db');
    // Integrity check and pre-migration backup finish before any router exists.
    final prepared = await bootstrapper.prepare(dbPath);
    if (prepared is Left<Object, Object>) {
      return const DatabaseFatalErrorApp();
    }

    database = openDb(dbPath);
    await database.customSelect('SELECT 1').get();
    wireDependencies(database);
    onReady();
    return appBuilder();
  } on Object {
    if (database != null) {
      await _closeQuietly(database);
    }
    return const DatabaseFatalErrorApp();
  }
}

AppDatabase _defaultOpenDatabase(String dbPath) {
  return AppDatabase(NativeDatabase(File(dbPath)));
}

Future<void> _closeQuietly(AppDatabase database) async {
  try {
    await database.close();
  } on Object {
    // Opening already failed. Still show the fatal screen.
  }
}
