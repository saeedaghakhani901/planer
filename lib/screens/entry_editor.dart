import 'package:flutter/material.dart';
import '../data/app_database.dart';
import '../main.dart';

class EntryEditor extends StatefulWidget {
  final String day;
  const EntryEditor({super.key, required this.day});
  @override
  State<EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends State<EntryEditor> {
  final fields = List.generate(10, (_) => TextEditingController());
  final note = TextEditingController();
  String mood = '😊';
  bool loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final e = await AppDatabase.instance.entry(widget.day);
    if (e != null) {
      for (var i = 0; i < 10; i++) {
        fields[i].text = (e['item${i + 1}'] ?? '').toString();
      }
      note.text = (e['note'] ?? '').toString();
      mood = (e['mood'] ?? '😊').toString();
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    for (final f in fields) { f.dispose(); }
    note.dispose();
    super.dispose();
  }

  String _prettyDay() {
    final p = widget.day.split('-').map(int.parse).toList();
    return jalaliDate(DateTime(p[0], p[1], p[2]));
  }

  Future<void> _save() async {
    if (fields.every((f) => f.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حداقل یک مورد شکرگزاری بنویس.')));
      return;
    }
    final now = DateTime.now().toIso8601String();
    final row = <String, dynamic>{'day': widget.day, 'mood': mood, 'note': note.text.trim(), 'createdAt': now, 'updatedAt': now};
    for (var i = 0; i < 10; i++) { row['item${i + 1}'] = fields[i].text.trim(); }
    await AppDatabase.instance.saveEntry(row);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('شکرگزاری روزانه')),
    body: loading ? const Center(child: CircularProgressIndicator()) : ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(_prettyDay(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('امروز برای چه چیزهایی سپاسگزاری؟', style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 18),
        ...List.generate(10, (i) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: fields[i], textDirection: TextDirection.rtl,
            decoration: InputDecoration(
              prefixIcon: Padding(padding: const EdgeInsets.all(14), child: Text(faDigits('${i + 1}'), style: const TextStyle(color: seedGreen, fontWeight: FontWeight.bold))),
              hintText: 'مورد ${i + 1} شکرگزاری...', hintTextDirection: TextDirection.rtl,
            ),
          ),
        )),
        const SizedBox(height: 12),
        const Text('حال امروزت چطوره؟', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: ['😊', '😌', '🙂', '😔', '😫', '🤩'].map((m) => ChoiceChip(
          label: Text(m, style: const TextStyle(fontSize: 23)), selected: mood == m,
          onSelected: (_) => setState(() => mood = m), selectedColor: const Color(0xFFDDE8D9),
        )).toList()),
        const SizedBox(height: 20),
        const Text('یادداشت آزاد (اختیاری)', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(controller: note, maxLines: 4, textDirection: TextDirection.rtl, decoration: const InputDecoration(hintText: 'اگر دوست داری، از حس و حال امروزت بیشتر بنویس...', hintTextDirection: TextDirection.rtl)),
        const SizedBox(height: 22),
        FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: const Text('ذخیره شکرگزاری'), style: FilledButton.styleFrom(backgroundColor: seedGreen, foregroundColor: Colors.white, padding: const EdgeInsets.all(15))),
      ],
    ),
  );
}
