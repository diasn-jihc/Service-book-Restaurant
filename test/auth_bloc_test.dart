import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:service_book/blocs/auth_bloc.dart';
import 'package:service_book/data/app_repository.dart';
import 'package:service_book/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('login reports pending state and rejects invalid credentials', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = AppRepository(
      StorageService(await SharedPreferences.getInstance()),
    );
    await repository.registerGuest(
      name: 'Guest Test',
      phone: '+77011234567',
      password: 'secret123',
    );
    final bloc = AuthBloc(repository);
    final emitted = <AuthState>[];
    final subscription = bloc.stream.listen(emitted.add);

    bloc.add(LoginRequested('+77011234567', 'wrong-password'));
    final failed = await bloc.stream.firstWhere((state) => state.error != null);

    expect(emitted.any((state) => state.isLoading), isTrue);
    expect(failed.isLoading, isFalse);
    expect(failed.user, isNull);

    await subscription.cancel();
    await bloc.close();
  });
}
