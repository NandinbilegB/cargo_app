import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:cloud_firestore/cloud_firestore.dart' as fs show Transaction;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/rules.dart';
import '../domain/status.dart';
import 'schema.dart';

typedef DbRow = Map<String, Object?>;

// Кэшийг SQLite хариуцах тул серверээс л уншина (офлайнд 'unavailable').
const _server = GetOptions(source: Source.server);

String _email(String phone) => '$phone@cargo.app';

Map<String, String> _event(ParcelStatus s) => {
  'status': s.name,
  'at': DateTime.now().toIso8601String(),
};

/// Firestore үндсэн эх сурвалж, SQLite офлайн кэш.
class Repo {
  Repo(this.db);
  final Database db;
  final cloud = FirebaseFirestore.instance;
  final auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _parcels =>
      cloud.collection('parcels');

  static Future<Repo> open() async => Repo(
    await openDatabase(
      join(await getDatabasesPath(), 'cargo_cache.db'),
      version: 1,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, _) async {
        for (final sql in schema) {
          await d.execute(sql);
        }
      },
    ),
  );

  Future<String?> register(String name, String phone, String pass) async {
    final error = name.trim().isEmpty
        ? 'Нэрээ оруулна уу'
        : validatePhone(phone) ?? validatePassword(pass);
    if (error != null) return error;
    try {
      final c = await auth.createUserWithEmailAndPassword(
        email: _email(phone),
        password: pass,
      );
      try {
        await cloud.collection('users').doc(c.user!.uid).set({
          'name': name.trim(),
          'phone': phone,
          'role': Role.user.name,
        });
      } on FirebaseException {
        await c.user!.delete(); // профайлгүй бүртгэл үлдээхгүй
        rethrow;
      }
      return null;
    } on FirebaseException catch (e) {
      return e.code == 'email-already-in-use'
          ? 'Утас бүртгэлтэй байна'
          : 'Бүртгэж чадсангүй (${e.code})';
    }
  }

  Future<void> _cacheUser(Transaction t, DbRow u) async {
    await t.insert('users', u, conflictAlgorithm: ConflictAlgorithm.ignore);
    await t.update('users', u, where: 'id = ?', whereArgs: [u['id']]);
  }

  Future<DbRow?> profile(String uid) async {
    try {
      final data = (await cloud.collection('users').doc(uid).get(_server))
          .data();
      if (data == null) return null;
      final DbRow u = {
        'id': uid,
        'name': data['name'],
        'phone': data['phone'],
        'role': data['role'],
      };
      await db.transaction((t) => _cacheUser(t, u));
      return u;
    } on FirebaseException catch (e) {
      if (e.code != 'unavailable') rethrow;
      final rows = await db.query('users', where: 'id = ?', whereArgs: [uid]);
      return rows.isEmpty ? null : rows.first;
    }
  }

  /// Апп дахин нээхэд Firebase Auth-ийн хадгалсан хэрэглэгчийг сэргээнэ.
  Future<DbRow?> current() async {
    final u = await auth.authStateChanges().first;
    return u == null ? null : profile(u.uid);
  }

  Future<DbRow?> login(String phone, String pass) async {
    final c = await auth.signInWithEmailAndPassword(
      email: _email(phone),
      password: pass,
    );
    return profile(c.user!.uid);
  }

  Future<void> logout() => auth.signOut();

  Future<void> _sync(String? ownerId, String? id) async {
    final List<DocumentSnapshot<Map<String, dynamic>>> docs;
    if (id != null) {
      docs = [await _parcels.doc(id).get(_server)];
    } else if (ownerId != null) {
      docs = (await _parcels.where('ownerId', isEqualTo: ownerId).get(_server))
          .docs;
    } else {
      docs = (await _parcels.get(_server)).docs;
    }
    await db.transaction((t) async {
      if (id != null) {
        await t.delete('parcels', where: 'id = ?', whereArgs: [id]);
      } else if (ownerId != null) {
        await t.delete('parcels', where: 'owner_id = ?', whereArgs: [ownerId]);
      } else {
        await t.delete('parcels');
      }
      for (final doc in docs) {
        final p = doc.data();
        if (p == null) continue;
        await _cacheUser(t, {
          'id': p['ownerId'],
          'name': p['name'],
          'phone': p['phone'],
          'role': Role.user.name,
        });
        await t.insert('parcels', {
          'id': doc.id,
          'owner_id': p['ownerId'],
          'track': p['track'],
          'description': p['description'],
          'status': p['status'],
          'weight_kg': (p['weightKg'] as num?)?.toDouble(),
          'price': p['price'],
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        for (final e in p['history'] as List) {
          await t.insert('status_events', {
            'parcel_id': doc.id,
            'status': e['status'],
            'created_at': e['at'],
          });
        }
      }
    });
  }

  Future<List<DbRow>> parcels({String? ownerId, String? id}) async {
    try {
      await _sync(ownerId, id);
    } on FirebaseException catch (e) {
      if (e.code != 'unavailable') rethrow;
    }
    final where = [
      if (ownerId != null) 'p.owner_id = ?',
      if (id != null) 'p.id = ?',
    ];
    return db.rawQuery(
      'SELECT p.*, u.name, u.phone FROM parcels p '
      'JOIN users u ON u.id = p.owner_id '
      '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')} '}'
      'ORDER BY (SELECT MIN(e.created_at) FROM status_events e '
      'WHERE e.parcel_id = p.id) DESC',
      [?ownerId, ?id],
    );
  }

  Future<List<DbRow>> events(String id) => db.query(
    'status_events',
    where: 'parcel_id = ?',
    whereArgs: [id],
    orderBy: 'id',
  );

  Future<String?> _run(Future<String?> Function(fs.Transaction) body) async {
    try {
      return await cloud.runTransaction<String?>(body);
    } on FirebaseException catch (e) {
      return 'Хадгалж чадсангүй (${e.code})';
    }
  }

  /// id == null бол шинээр нэмнэ, үгүй бол засна.
  Future<String?> save(
    String ownerId,
    String track,
    String description,
    String? id,
  ) async {
    final error =
        validateTrack(track) ??
        (description.trim().isEmpty ? 'Тайлбар оруулна уу' : null);
    if (error != null) return error;
    final code = normalizeTrack(track);
    final data = <String, Object?>{
      'track': code,
      'description': description.trim(),
    };
    final doc = id == null ? _parcels.doc() : _parcels.doc(id);
    final index = cloud.collection('tracks').doc(code);
    return _run((t) async {
      final taken = (await t.get(index)).data();
      if (taken != null && taken['parcelId'] != doc.id) {
        return 'Трак код бүртгэлтэй байна';
      }
      if (id == null) {
        final u = (await t.get(cloud.collection('users').doc(ownerId))).data()!;
        t.set(doc, {
          ...data,
          'ownerId': ownerId,
          'name': u['name'],
          'phone': u['phone'],
          'status': ParcelStatus.registered.name,
          'weightKg': null,
          'price': null,
          'history': [_event(ParcelStatus.registered)],
        });
      } else {
        final p = (await t.get(doc)).data()!;
        if (!canEdit(ParcelStatus.values.byName(p['status'] as String))) {
          return 'Засах боломжгүй';
        }
        final old = p['track'] as String;
        t.update(doc, data);
        if (old != code) t.delete(cloud.collection('tracks').doc(old));
      }
      if (taken == null) {
        t.set(index, {'ownerId': ownerId, 'parcelId': doc.id});
      }
      return null;
    });
  }

  Future<String?> delete(String id) async {
    final error = await _run((t) async {
      final p = (await t.get(_parcels.doc(id))).data()!;
      if (!canEdit(ParcelStatus.values.byName(p['status'] as String))) {
        return 'Устгах боломжгүй';
      }
      t.delete(cloud.collection('tracks').doc(p['track'] as String));
      t.delete(_parcels.doc(id));
      return null;
    });
    if (error == null) {
      await db.delete('parcels', where: 'id = ?', whereArgs: [id]);
    }
    return error;
  }

  Future<String?> weigh(String id, String input) async {
    final kg = double.tryParse(input.replaceAll(',', '.'));
    final error = validateWeight(kg);
    if (error != null) return error;
    return _run((t) async {
      final p = (await t.get(_parcels.doc(id))).data()!;
      if (!canWeigh(ParcelStatus.values.byName(p['status'] as String))) {
        return 'Зөвхөн агуулахад ирсэн ачааг жинлэнэ';
      }
      t.update(_parcels.doc(id), {'weightKg': kg, 'price': priceFor(kg!)});
      return null;
    });
  }

  /// [seen]: дэлгэц дээр харагдсан төлөв. Хоёр дарахад хоёр алхахгүй.
  Future<String?> advance(String id, ParcelStatus seen) => _run((t) async {
    final p = (await t.get(_parcels.doc(id))).data()!;
    final from = ParcelStatus.values.byName(p['status'] as String);
    if (from != seen) return 'Төлөв өөрчлөгдсөн байна';
    final to = from.next;
    if (to == null) return 'Олгосон ачаа';
    final error = checkAdvance(from, to, (p['weightKg'] as num?)?.toDouble());
    if (error != null) return error;
    t.update(_parcels.doc(id), {
      'status': to.name,
      'history': [...p['history'] as List, _event(to)],
    });
    return null;
  });
}
