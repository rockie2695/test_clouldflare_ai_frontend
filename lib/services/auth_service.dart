import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

// 1. 建立一個 Notifier 給 GoRouter 監聽
class AuthStateNotifier extends ChangeNotifier {
  AuthStateNotifier() {
    FirebaseAuth.instance.authStateChanges().listen((_) {
      notifyListeners(); // 當登入狀態改變時，通知 Router 重新評估
    });
  }
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 取得目前使用者
  User? get currentUser => _auth.currentUser;

  Future<void> signInWithGoogle() async {
    if (kIsWeb) {
      // Web 平台：直接使用 Firebase 弹窗登录
      GoogleAuthProvider googleProvider = GoogleAuthProvider();
      await FirebaseAuth.instance.signInWithPopup(googleProvider);
    } else {
      // 1. 確保已初始化（7.x 版本要求）
      final googleSignIn = GoogleSignIn.instance;
      await googleSignIn.initialize();

      // 2. 認證 (Authentication)：獲取 idToken
      final GoogleSignInAccount googleUser = await googleSignIn.authenticate(
        scopeHint: ['email', 'openid'], // 提示所需的 scopes
      );

      final String? idToken = googleUser.authentication.idToken;

      // 3. 授權 (Authorization)：獲取 accessToken
      // 若用戶已授權過，authorizeScopes 會直接返回；否則會彈出授權視窗。
      final GoogleSignInClientAuthorization? authorization = await googleUser
          .authorizationClient
          .authorizeScopes(['email', 'openid']);

      final String? accessToken = authorization?.accessToken;

      // 4. 使用 Firebase 登入
      final credential = GoogleAuthProvider.credential(
        accessToken: accessToken,
        idToken: idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
    }
  }

  // 登出邏輯
  Future<void> signOut() async {
    if (!kIsWeb) {
      await GoogleSignIn.instance.signOut();
    }
    await _auth.signOut();
  }
}
