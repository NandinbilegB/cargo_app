import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'data/repo.dart';
import 'domain/rules.dart';

class Session extends ChangeNotifier {
  Session(this.repo);
  final Repo repo;
  DbRow? user;

  /// Өгөгдөл өөрчлөгдөх бүрд нэмэгдэж, жагсаалтуудыг дахин уншуулна.
  int version = 0;

  Role? get role =>
      user == null ? null : Role.values.byName(user!['role'] as String);

  Future<void> restore() async {
    try {
      user = await repo.current();
    } on FirebaseException {
      user = null; // уншиж чадахгүй бол нэвтрэх дэлгэц нээнэ
    }
  }

  Future<String?> login(String phone, String pass) async {
    try {
      user = await repo.login(phone, pass);
    } on FirebaseAuthException catch (e) {
      return switch (e.code) {
        'network-request-failed' => 'Интернэт холболтоо шалгана уу',
        'too-many-requests' => 'Түр хүлээгээд дахин оролдоно уу',
        _ => 'Утас эсвэл нууц үг буруу',
      };
    } on FirebaseException catch (e) {
      return 'Нэвтэрч чадсангүй (${e.code})';
    }
    if (user == null) {
      await repo.logout();
      return 'Бүртгэлийн мэдээлэл олдсонгүй';
    }
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    await repo.logout();
    user = null;
    notifyListeners();
  }

  void changed() {
    version++;
    notifyListeners();
  }
}
