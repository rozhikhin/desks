import 'package:flutter/material.dart';
import 'package:trello_clone/app.dart';
import 'package:trello_clone/core/di/injection.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  runApp(const TrelloApp());
}
