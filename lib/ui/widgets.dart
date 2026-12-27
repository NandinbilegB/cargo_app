import 'package:material_ui/material_ui.dart';

/// Ачаалж буй, алдаа, хоосон, өгөгдөлтэй төлөв.
/// [version] өөрчлөгдөхөд л дахин уншина.
class Load<T> extends StatefulWidget {
  const Load({super.key, required this.version, required this.load,
      required this.builder});
  final int version;
  final Future<List<T>> Function() load;
  final Widget Function(List<T>) builder;

  @override
  State<Load<T>> createState() => _LoadState<T>();
}

class _LoadState<T> extends State<Load<T>> {
  late Future<List<T>> future = widget.load();

  @override
  void didUpdateWidget(Load<T> old) {
    super.didUpdateWidget(old);
    if (old.version != widget.version) future = widget.load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<T>>(
        future: future,
        builder: (_, s) {
          if (s.hasError) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Уншиж чадсангүй.'),
                TextButton(
                  onPressed: () {
                    setState(() {
                      future = widget.load();
                    });
                  },
                  child: const Text('Дахин оролдох'),
                ),
              ]),
            );
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.data!.isEmpty) {
            return const Center(child: Text('Одоогоор ачаа алга'));
          }
          return widget.builder(s.data!);
        },
      );
}

class FormDialog extends StatefulWidget {
  const FormDialog({super.key, required this.fields, required this.onSave});
  final Map<String, String> fields;
  final Future<String?> Function(List<String>) onSave;

  @override
  State<FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<FormDialog> {
  late final inputs = [
    for (final v in widget.fields.values) TextEditingController(text: v)
  ];
  String? error;

  @override
  void dispose() {
    for (final c in inputs) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final (i, label) in widget.fields.keys.indexed)
            TextField(controller: inputs[i],
                decoration: InputDecoration(labelText: label)),
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
        ]),
        actions: [
          FilledButton(
            onPressed: () async {
              final e = await widget.onSave([for (final c in inputs) c.text]);
              if (!context.mounted) return;
              if (e == null) {
                Navigator.pop(context);
              } else {
                setState(() => error = e);
              }
            },
            child: const Text('Хадгалах'),
          ),
        ],
      );
}
