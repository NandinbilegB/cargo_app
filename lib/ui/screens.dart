import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../data/repo.dart';
import '../domain/rules.dart';
import '../domain/status.dart';
import '../session.dart';
import 'parcel_ticket.dart';
import 'widgets.dart';

ParcelStatus _status(DbRow p) =>
    ParcelStatus.values.byName(p['status'] as String);

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.register});
  final bool register;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final pass = TextEditingController();
  String? error;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final s = context.read<Session>();
    var e = widget.register
        ? await s.repo.register(name.text, phone.text, pass.text)
        : null;
    e ??= await s.login(phone.text, pass.text);
    if (mounted) setState(() => error = e);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.register ? 'Бүртгүүлэх' : 'Нэвтрэх')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          if (widget.register)
            TextField(controller: name,
                decoration: const InputDecoration(labelText: 'Нэр')),
          TextField(controller: phone, keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Утас')),
          TextField(controller: pass, obscureText: true,
              decoration: const InputDecoration(labelText: 'Нууц үг')),
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          FilledButton(onPressed: submit,
              child: Text(widget.register ? 'Бүртгүүлэх' : 'Нэвтрэх')),
          TextButton(
              onPressed: () =>
                  context.go(widget.register ? '/login' : '/register'),
              child: Text(widget.register ? 'Нэвтрэх' : 'Бүртгүүлэх')),
        ]),
      );
}

Future<void> _edit(BuildContext context, [DbRow? p]) {
  final s = context.read<Session>();
  return showDialog(
    context: context,
    builder: (_) => FormDialog(
      fields: {
        'Трак код': '${p?['track'] ?? ''}',
        'Барааны тайлбар': '${p?['description'] ?? ''}',
      },
      onSave: (v) async {
        final e = await s.repo.save(
            s.user!['id'] as String, v[0], v[1], p?['id'] as String?);
        if (e == null) s.changed();
        return e;
      },
    ),
  );
}

class ListScreen extends StatefulWidget {
  const ListScreen({super.key});

  @override
  State<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends State<ListScreen> {
  String query = '';
  ParcelStatus? filter;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    if (s.user == null) return const SizedBox();
    final admin = s.role == Role.admin;
    return Scaffold(
      appBar: AppBar(
        title: Text(admin ? 'Бүх ачаа' : 'Миний ачаа'),
        actions: [
          IconButton(onPressed: s.changed, tooltip: 'Шинэчлэх',
              icon: const Icon(Icons.refresh)),
          IconButton(onPressed: s.logout, tooltip: 'Гарах',
              icon: const Icon(Icons.logout)),
        ],
      ),
      floatingActionButton: admin
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _edit(context),
              label: const Text('Ачаа нэмэх')),
      body: Load<DbRow>(
        version: s.version,
        load: () => s.repo
            .parcels(ownerId: admin ? null : s.user!['id'] as String),
        builder: (all) {
          final q = query.toUpperCase();
          final shown = all.where((p) =>
              (filter == null || _status(p) == filter) &&
              ('${p['track']}'.contains(q) || '${p['phone']}'.contains(q)));
          final total = all
              .where((p) => _status(p) != ParcelStatus.delivered)
              .fold(0, (sum, p) => sum + ((p['price'] as int?) ?? 0));
          return ListView(padding: const EdgeInsets.all(16), children: [
            if (!admin)
              Text('Төлөх дүн: $total₮',
                  style: Theme.of(context).textTheme.headlineSmall),
            if (admin) ...[
              TextFormField(
                  initialValue: query,
                  decoration: const InputDecoration(
                      labelText: 'Трак код эсвэл утсаар хайх'),
                  onChanged: (v) => setState(() => query = v.trim())),
              Wrap(spacing: 6, children: [
                for (final st in ParcelStatus.values)
                  FilterChip(
                    label: Text('${st.label} '
                        '${all.where((p) => _status(p) == st).length}'),
                    selected: filter == st,
                    onSelected: (on) =>
                        setState(() => filter = on ? st : null),
                  ),
              ]),
            ],
            const SizedBox(height: 12),
            if (shown.isEmpty) const Text('Тохирох ачаа алга'),
            for (final p in shown)
              InkWell(
                onTap: () => context
                    .go('${admin ? '/admin' : '/home'}/p/${p['id']}'),
                child: ParcelTicket(
                    track: '${p['track']}',
                    title: admin
                        ? '${p['description']}, ${p['name']} ${p['phone']}'
                        : '${p['description']}',
                    status: _status(p),
                    price: p['price'] as int?),
              ),
          ]);
        },
      ),
    );
  }
}

class DetailScreen extends StatelessWidget {
  const DetailScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    if (s.user == null) return const SizedBox();
    final admin = s.role == Role.admin;
    final uid = s.user!['id'] as String;
    return Scaffold(
      appBar: AppBar(title: const Text('Дэлгэрэнгүй')),
      body: Load<(DbRow, List<DbRow>)>(
        version: s.version,
        load: () async {
          final rows =
              await s.repo.parcels(ownerId: admin ? null : uid, id: id);
          if (rows.isEmpty) return [];
          return [(rows.first, await s.repo.events(id))];
        },
        builder: (data) {
          final (p, events) = data.first;
          final st = _status(p);
          return ListView(padding: const EdgeInsets.all(16), children: [
            ParcelTicket(track: '${p['track']}', title: '${p['description']}',
                status: st, price: p['price'] as int?),
            if (admin) Text('Эзэн: ${p['name']}, ${p['phone']}'),
            Text('Жин: ${p['weight_kg'] ?? '-'} кг'),
            for (final e in events)
              ListTile(
                title:
                    Text(ParcelStatus.values.byName('${e['status']}').label),
                subtitle: Text('${e['created_at']}'
                    .substring(0, 16)
                    .replaceFirst('T', ' ')),
              ),
            if (admin && canWeigh(st))
              OutlinedButton(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => FormDialog(
                    fields: const {'Жин (кг)': ''},
                    onSave: (v) async {
                      final e = await s.repo.weigh(id, v[0]);
                      if (e == null) s.changed();
                      return e;
                    },
                  ),
                ),
                child: const Text('Жин бүртгэх'),
              ),
            if (admin && st.next != null)
              FilledButton(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final e = await s.repo.advance(id, st);
                  if (e != null) {
                    messenger.showSnackBar(SnackBar(content: Text(e)));
                  }
                  s.changed();
                },
                child: Text('${st.next!.label} болгох'),
              ),
            if (!admin && canEdit(st)) ...[
              OutlinedButton(onPressed: () => _edit(context, p),
                  child: const Text('Засах')),
              TextButton(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Ачааг устгах уу?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false),
                            child: const Text('Болих')),
                        TextButton(onPressed: () => Navigator.pop(c, true),
                            child: const Text('Устгах')),
                      ],
                    ),
                  );
                  if (ok != true || !context.mounted) return;
                  final messenger = ScaffoldMessenger.of(context);
                  final router = GoRouter.of(context);
                  final e = await s.repo.delete(id);
                  if (e != null) {
                    messenger.showSnackBar(SnackBar(content: Text(e)));
                    return;
                  }
                  router.go('/home');
                  s.changed();
                },
                child: const Text('Устгах'),
              ),
            ],
          ]);
        },
      ),
    );
  }
}
