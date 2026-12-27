import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/repo.dart';
import 'domain/rules.dart';

class Session extends ChangeNotifier {
  Session(this.repo, this.prefs);
  final Repo repo;
  final SharedPreferences prefs;
  DbRow? user;

  Role? get role =>
      user == null ? null : Role.values.byName(user!['role'] as String);

  Future<void> restore() async {
    final id = prefs.getString('uid');
    if (id != null) user = await repo.userBy('id', id);
  }

  Future<String?> login(String phone, String pass) async {
    user = await repo.login(phone, pass);
    if (user == null) return 'Утас эсвэл нууц үг буруу';
    await prefs.setString('uid', user!['id'] as String);
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    await prefs.remove('uid');
    user = null;
    notifyListeners();
  }

  void changed() => notifyListeners();
}
