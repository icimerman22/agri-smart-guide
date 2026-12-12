import 'package:agri_smart_guide/app/routes.dart';
import 'package:agri_smart_guide/features/auth/domain/auth_service.dart';
import 'package:agri_smart_guide/features/auth/presentation/auth_keys.dart';
import 'package:agri_smart_guide/features/auth/presentation/login_screen.dart';
import 'package:agri_smart_guide/features/home/presentation/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/auth_test_helpers.dart';
import '../../../support/fake_auth_service.dart';

void main() {
  testWidgets('neuspjela odjava prikazuje razumljivu poruku i ne prekriva '
      'gumb za ponovni pokušaj', (tester) async {
    const user = AuthUser(uid: 'user-1', email: 'user@example.com');
    final auth = FakeAuthService(currentUser: user)
      ..signOutError = const AuthException('network-request-failed');
    await pumpAuthApp(tester, auth, AppRoutes.home);

    await tapAuthButton(tester, AuthKeys.logout);
    await tester.pumpAndSettle();

    expect(find.text(HomeScreen.logoutErrorMessage), findsOneWidget);
    expect(find.textContaining('network-request-failed'), findsNothing);

    // The SnackBar stays visible; the user retries without dismissing it.
    auth.signOutError = null;
    await tapAuthButton(tester, AuthKeys.logout);
    await tester.pumpAndSettle();

    expect(auth.signOutCalls, 2);
    expect(auth.currentUser, isNull);
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
