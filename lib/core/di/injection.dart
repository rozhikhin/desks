import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:trello_clone/core/router/app_router.dart';

final GetIt sl = GetIt.instance;

void configureDependencies() {
  sl.registerSingletonIfAbsent<GoRouter>(() => router);
}
