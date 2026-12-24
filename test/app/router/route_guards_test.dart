import 'package:flutter_test/flutter_test.dart';
import 'package:itun/app/router/route_guards.dart';
import 'package:itun/core/auth/appwrite_auth_service.dart';

void main() {
  group('adminHostRedirectFor', () {
    test('never redirects for a non-admin host', () {
      expect(adminHostRedirectFor('olitun.in', '/privacy'), isNull);
      expect(adminHostRedirectFor('www.olitun.in', '/lessons'), isNull);
      expect(adminHostRedirectFor('', '/admin'), isNull);
    });

    test('keeps admin paths on the admin host', () {
      expect(adminHostRedirectFor('admin.olitun.in', '/admin'), isNull);
      expect(adminHostRedirectFor('admin.olitun.in', '/admin/login'), isNull);
      expect(adminHostRedirectFor('admin.olitun.in', '/admin/review'), isNull);
    });

    test('bounces non-admin paths to the admin shell', () {
      expect(adminHostRedirectFor('admin.olitun.in', '/'), '/admin');
      expect(adminHostRedirectFor('admin.olitun.in', '/privacy'), '/admin');
      expect(
        adminHostRedirectFor('admin.olitun.in', '/lessons/lesson_1'),
        '/admin',
      );
    });

    test('matches the admin host case-insensitively', () {
      expect(adminHostRedirectFor('Admin.Olitun.IN', '/privacy'), '/admin');
    });
  });

  group('webLoginCodeRedirectFor', () {
    Uri at(String location) => Uri.parse(location);

    test('sends a Google login code to /splash and keeps it', () {
      final target = webLoginCodeRedirectFor(
        isWeb: true,
        uri: at('/?olitun_code=abc-123'),
      );
      expect(target, '/splash?olitun_code=abc-123');
      expect(Uri.parse(target!).queryParameters[webLoginCodeParam], 'abc-123');
    });

    test('keeps a code that needs escaping intact', () {
      final target = webLoginCodeRedirectFor(
        isWeb: true,
        uri: Uri(path: '/welcome', queryParameters: {'olitun_code': 'a+b/c='}),
      );
      expect(Uri.parse(target!).queryParameters[webLoginCodeParam], 'a+b/c=');
    });

    test('leaves /splash itself alone (no redirect loop)', () {
      expect(
        webLoginCodeRedirectFor(
          isWeb: true,
          uri: at('/splash?olitun_code=abc'),
        ),
        isNull,
      );
    });

    test('ignores a missing or empty code and non-web platforms', () {
      expect(webLoginCodeRedirectFor(isWeb: true, uri: at('/')), isNull);
      expect(
        webLoginCodeRedirectFor(isWeb: true, uri: at('/?olitun_code=')),
        isNull,
      );
      expect(
        webLoginCodeRedirectFor(isWeb: false, uri: at('/?olitun_code=abc')),
        isNull,
      );
    });

    test('uses the same parameter the auth service reads', () {
      expect(webLoginCodeParam, AppwriteAuthService.webLoginCodeParam);
    });
  });

  group('fragmentRedirectFor', () {
    test('ignores fragments on non-web platforms', () {
      expect(
        fragmentRedirectFor(isWeb: false, path: '/', fragment: '/lessons'),
        isNull,
      );
    });

    test('ignores fragments on deep paths (only root uses them)', () {
      expect(
        fragmentRedirectFor(
          isWeb: true,
          path: '/privacy',
          fragment: '/lessons',
        ),
        isNull,
      );
    });

    test('redirects a rooted fragment at the root path', () {
      expect(
        fragmentRedirectFor(isWeb: true, path: '/', fragment: '/lessons'),
        '/lessons',
      );
    });

    test(
      'redirects a rooted fragment on /splash and /welcome startup paths',
      () {
        expect(
          fragmentRedirectFor(isWeb: true, path: '/splash', fragment: '/admin'),
          '/admin',
        );
        expect(
          fragmentRedirectFor(
            isWeb: true,
            path: '/welcome',
            fragment: '/admin/login',
          ),
          '/admin/login',
        );
      },
    );

    test('prefers the captured initial hash over the live fragment', () {
      expect(
        fragmentRedirectFor(
          isWeb: true,
          path: '/',
          fragment: '/live',
          initialHash: '/initial',
        ),
        '/initial',
      );
    });

    test('falls back to the live fragment when no initial hash exists', () {
      expect(
        fragmentRedirectFor(
          isWeb: true,
          path: '/',
          fragment: '/live',
          initialHash: '',
        ),
        '/live',
      );
    });

    test('rejects empty and non-path fragments', () {
      expect(fragmentRedirectFor(isWeb: true, path: '/', fragment: ''), isNull);
      expect(
        fragmentRedirectFor(isWeb: true, path: '/', fragment: 'lessons'),
        isNull,
      );
    });

    test('rejects protocol-relative and backslash open-redirect tricks', () {
      expect(
        fragmentRedirectFor(isWeb: true, path: '/', fragment: '//evil.test'),
        isNull,
      );
      expect(
        fragmentRedirectFor(isWeb: true, path: '/', fragment: '/\\evil.test'),
        isNull,
      );
    });
  });

  group('adminAccessRedirectFor', () {
    test('allows public routes for everyone', () {
      expect(adminAccessRedirectFor(isAdmin: false, path: '/lessons'), isNull);
      expect(adminAccessRedirectFor(isAdmin: false, path: '/'), isNull);
    });

    test('always allows the admin login route', () {
      expect(
        adminAccessRedirectFor(isAdmin: false, path: '/admin/login'),
        isNull,
      );
      expect(
        adminAccessRedirectFor(isAdmin: true, path: '/admin/login'),
        isNull,
      );
    });

    test('bounces non-admins from admin routes to the login page', () {
      expect(
        adminAccessRedirectFor(isAdmin: false, path: '/admin'),
        '/admin/login',
      );
      expect(
        adminAccessRedirectFor(isAdmin: false, path: '/admin/review'),
        '/admin/login',
      );
    });

    test('lets admins through to admin routes on web', () {
      expect(adminAccessRedirectFor(isAdmin: true, path: '/admin'), isNull);
      expect(
        adminAccessRedirectFor(isAdmin: true, path: '/admin/review'),
        isNull,
      );
    });

    test('blocks all admin routes on mobile (isWeb: false)', () {
      expect(
        adminAccessRedirectFor(isAdmin: true, path: '/admin', isWeb: false),
        '/',
      );
      expect(
        adminAccessRedirectFor(
          isAdmin: false,
          path: '/admin/login',
          isWeb: false,
        ),
        '/',
      );
      expect(
        adminAccessRedirectFor(
          isAdmin: false,
          path: '/admin/review',
          isWeb: false,
        ),
        '/',
      );
      expect(
        authAndOnboardingRedirectFor(
          path: '/admin',
          isAuth: true,
          showOnboarding: false,
          isWeb: false,
        ),
        '/',
      );
      expect(
        authAndOnboardingRedirectFor(
          path: '/admin/login',
          isAuth: false,
          showOnboarding: false,
          isWeb: false,
        ),
        '/',
      );
      expect(
        adminHostRedirectFor('admin.olitun.in', '/', isWeb: false),
        isNull,
      );
    });
  });

  group('guests and the sign-in screen', () {
    String? go(String path, {required bool isGuest}) =>
        authAndOnboardingRedirectFor(
          path: path,
          isAuth: true,
          showOnboarding: false,
          isGuest: isGuest,
          isWeb: false,
        );

    test('a guest can open /login to save their progress', () {
      expect(go('/login', isGuest: true), isNull);
    });

    test('a real account is still sent home', () {
      expect(go('/login', isGuest: false), '/');
      expect(go('/welcome', isGuest: true), '/');
    });
  });
}
