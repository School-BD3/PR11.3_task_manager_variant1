// Flutter 3.50 marks the Material library as deprecated during its migration.
// Keep the stable Flutter Material API for compatibility with this project.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'core/network/dio_client.dart';
import 'core/storage/cache_service.dart';
import 'core/storage/secure_storage_service.dart';
import 'features/auth/data/auth_repository_impl.dart';
import 'features/auth/presentation/auth_provider.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/tasks/data/task_repository_impl.dart';
import 'features/tasks/presentation/task_provider.dart';
import 'features/tasks/presentation/tasks_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final cacheBox = await Hive.openBox<String>('api_cache');
  final secureStorage = SecureStorageService();
  final dioClient = DioClient(secureStorage);
  final cacheService = CacheService(cacheBox);
  final authRepository = AuthRepositoryImpl(dioClient, secureStorage);
  final taskRepository = TaskRepositoryImpl(dioClient, cacheService);

  runApp(TaskManagerApp(
    authRepository: authRepository,
    taskRepository: taskRepository,
  ));
}

class TaskManagerApp extends StatelessWidget {
  const TaskManagerApp({
    super.key,
    required this.authRepository,
    required this.taskRepository,
  });

  final AuthRepositoryImpl authRepository;
  final TaskRepositoryImpl taskRepository;

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider(authRepository)..initialize()),
          ChangeNotifierProvider(create: (_) => TaskProvider(taskRepository)),
        ],
        child: MaterialApp(
          title: 'Task Manager',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
            useMaterial3: true,
            inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
          ),
          home: const AppGate(),
        ),
      );
}

class AppGate extends StatelessWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return auth.isAuthenticated ? const TasksScreen() : const LoginScreen();
  }
}
