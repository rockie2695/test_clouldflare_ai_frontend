import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

// 1. 建立 Notifier 給 GoRouter 監聽
class AuthStateNotifier extends ChangeNotifier {
  late final StreamSubscription<User?> _subscription;

  AuthStateNotifier() {
    // ✅ 儲存訂閱，以便後續釋放
    _subscription = FirebaseAuth.instance.authStateChanges().listen((_) {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription.cancel(); // ✅ 防止記憶體洩漏
    super.dispose();
  }
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> signInWithGoogle() async {
    if (kIsWeb) {
      // Web 平台
      GoogleAuthProvider googleProvider = GoogleAuthProvider();
      await _auth.signInWithPopup(googleProvider);
    } else {
      // 移動端平台
      final googleSignIn = GoogleSignIn.instance;

      // 2. 認證：獲取 idToken
      final GoogleSignInAccount googleUser = await googleSignIn.authenticate(
        scopeHint: ['email', 'openid'],
      );

      final String? idToken = googleUser.authentication.idToken;

      // ✅ 防呆：確保 idToken 存在
      if (idToken == null) {
        throw Exception('無法獲取 idToken，請檢查 Android SHA-1 或 iOS 配置是否正確。');
      }

      // 3. 授權：獲取 accessToken
      final GoogleSignInClientAuthorization authorization = await googleUser
          .authorizationClient
          .authorizeScopes(['email', 'openid']);

      final String accessToken = authorization.accessToken;

      // 4. 使用 Firebase 登入
      final credential = GoogleAuthProvider.credential(
        accessToken: accessToken,
        idToken: idToken,
      );
      await _auth.signInWithCredential(credential);
    }
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      await GoogleSignIn.instance.signOut();
    }
    await _auth.signOut();
  }
}
