import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../domain/rules.dart';
import '../domain/status.dart';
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

Future<void> _log(Transaction t, String id, ParcelStatus s) =>
    t.insert('status_events', {'parcel_id': id, 'status': s.name,
      'created_at': DateTime.now().toIso8601String()});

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

  Future<List<DbRow>> parcels({String? ownerId, String? id}) {
    final where = [
      if (ownerId != null) 'p.owner_id = ?',
      if (id != null) 'p.id = ?',
    ];
    return db.rawQuery(
        'SELECT p.*, u.name, u.phone FROM parcels p '
        'JOIN users u ON u.id = p.owner_id '
        '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')} '}'
        'ORDER BY p.id DESC',
        [?ownerId, ?id]);
  }

  Future<List<DbRow>> events(String id) => db.query('status_events',
      where: 'parcel_id = ?', whereArgs: [id], orderBy: 'id');

  /// id == null бол шинээр нэмнэ, үгүй бол засна.
  Future<String?> save(
      String ownerId, String track, String description, String? id) async {
    final error = validateTrack(track) ??
        (description.trim().isEmpty ? 'Тайлбар оруулна уу' : null);
    if (error != null) return error;
    final data = <String, Object?>{'track': normalizeTrack(track),
      'description': description.trim()};
    try {
      if (id != null) {
        final n = await db.update('parcels', data,
            where: 'id = ? AND owner_id = ? AND status = ?',
            whereArgs: [id, ownerId, ParcelStatus.registered.name]);
        return n == 1 ? null : 'Засах боломжгүй';
      }
      await db.transaction((t) async {
        final newId = _newId();
        await t.insert('parcels', {...data, 'id': newId, 'owner_id': ownerId,
          'status': ParcelStatus.registered.name});
        await _log(t, newId, ParcelStatus.registered);
      });
      return null;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) return 'Трак код бүртгэлтэй байна';
      rethrow;
    }
  }

  Future<void> delete(String id, String ownerId) => db.delete('parcels',
      where: 'id = ? AND owner_id = ? AND status = ?',
      whereArgs: [id, ownerId, ParcelStatus.registered.name]);

  Future<String?> weigh(String id, String input) async {
    final kg = double.tryParse(input.replaceAll(',', '.'));
    final error = validateWeight(kg);
    if (error != null) return error;
    final n = await db.update('parcels',
        {'weight_kg': kg, 'price': priceFor(kg!)},
        where: 'id = ? AND status = ?',
        whereArgs: [id, ParcelStatus.warehoused.name]);
    return n == 1 ? null : 'Зөвхөн агуулахад ирсэн ачааг жинлэнэ';
  }

  Future<String?> advance(String id) => db.transaction((t) async {
        final p = (await t.query('parcels', where: 'id = ?',
            whereArgs: [id])).first;
        final from = ParcelStatus.values.byName(p['status'] as String);
        final to = from.next;
        if (to == null) return 'Олгосон ачаа';
        final error = checkAdvance(from, to, p['weight_kg'] as double?);
        if (error != null) return error;
        await t.update('parcels', {'status': to.name},
            where: 'id = ?', whereArgs: [id]);
        await _log(t, id, to);
        return null;
      });
}
