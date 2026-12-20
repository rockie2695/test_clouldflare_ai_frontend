import 'package:material_ui/material_ui.dart';
import '../services/auth_service.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(title: const Text('我的')),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Profile'),
          // 在某個按鈕裡：
          FilledButton(
            onPressed: () async {
              await AuthService().signOut();
              // 不需要寫 context.go('/login')，Router 會自動處理！
            },
            child: const Text('登出'),
          ),
        ],
      ),
    );
  }
}
