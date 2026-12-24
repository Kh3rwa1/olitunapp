import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'appwrite_auth_service.dart';
import '../network/network_info.dart';
import 'auth_repository.dart';
import 'user_entity.dart';
import 'auth_remote_datasource.dart';
import 'auth_repository_impl.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final authService = ref.watch(appwriteAuthServiceProvider);
  return AuthRemoteDataSourceImpl(authService);
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final remote = ref.watch(authRemoteDataSourceProvider);
  final network = ref.watch(networkInfoProvider);
  return AuthRepositoryImpl(remoteDataSource: remote, networkInfo: network);
});

final isAuthenticatedProvider = FutureProvider<bool>((ref) async {
  final repo = ref.watch(authRepositoryProvider);
  final result = await repo.isLoggedIn();
  return result.getOrElse((_) => false);
});

final currentUserProvider = FutureProvider<UserEntity?>((ref) async {
  final repo = ref.watch(authRepositoryProvider);
  final result = await repo.getCurrentUser();
  return result.getOrElse((_) => null);
});

/// Whether the learner is on a guest session. A guest counts as signed in
/// ([isAuthenticatedProvider] is true) but has no email on the account.
final isGuestUserProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  return user != null && user.email.trim().isEmpty;
});

/// Sign-in methods the Worker can serve right now (all shown while unknown).
final signInOptionsProvider = FutureProvider<WorkerAuthConfig>((ref) {
  return ref.watch(appwriteAuthServiceProvider).signInOptions();
});
