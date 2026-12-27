import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../domain/rules.dart';
import 'schema.dart';

typedef DbRow = Map<String, Object?>;

String _hash(String password, String salt) {
  List<int> bytes = utf8.encode('$salt$password');
  for (var i = 0; i < 10000; i++) {
    bytes = sha256.convert(bytes).bytes;
  }
  return base64Encode(bytes);
}

String _newId() => '${DateTime.now().microsecondsSinceEpoch}';

DbRow _user(String name, String phone, String password, Role role) {
  final r = Random.secure();
  final salt = base64Encode(List.generate(16, (_) => r.nextInt(256)));
  return {'id': '$phone-${_newId()}', 'name': name, 'phone': phone,
    'role': role.name, 'salt': salt, 'hash': _hash(password, salt)};
}

class Repo {
  Repo(this.db);
  final Database db;

  static Future<Repo> open() async => Repo(await openDatabase(
        join(await getDatabasesPath(), 'cargo.db'),
        version: 1,
        onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
        onCreate: (d, _) async {
          for (final sql in schema) {
            await d.execute(sql);
          }
          await d.insert('users',
              _user('Админ', '99999999', 'admin123', Role.admin));
        },
      ));

  Future<String?> register(String name, String phone, String pass) async {
    final error = name.trim().isEmpty
        ? 'Нэрээ оруулна уу'
        : validatePhone(phone) ?? validatePassword(pass);
    if (error != null) return error;
    try {
      await db.insert('users', _user(name.trim(), phone, pass, Role.user));
      return null;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) return 'Утас бүртгэлтэй байна';
      rethrow;
    }
  }

  Future<DbRow?> userBy(String column, String value) async {
    final rows = await db.query('users', where: '$column = ?',
        whereArgs: [value]);
    return rows.isEmpty ? null : rows.first;
  }

  Future<DbRow?> login(String phone, String pass) async {
    final u = await userBy('phone', phone);
    return u != null && u['hash'] == _hash(pass, u['salt'] as String) ? u : null;
  }

}
