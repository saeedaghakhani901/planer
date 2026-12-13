import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../main.dart';
import '../data/app_database.dart';
import '../services/reminder_service.dart';
import 'entry_editor.dart';
import 'goal_editor.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int tab = 0;
  Future<void> _openEntry([String? day]) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EntryEditor(day: day ?? isoDay(DateTime.now()))));
    if (mounted) setState(() {});
  }
  Future<void> _addGoal() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalEditor()));
    if (mounted) setState(() {});
  }
  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(onEntry: _openEntry, onGoal: _addGoal, onTasks: () => setState(() => tab = 1)),
      const TasksTab(),
      ArchiveTab(onEntry: _openEntry),
      const ProgressTab(),
      const SettingsTab(),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'خانه'),
          NavigationDestination(icon: Icon(Icons.checklist_outlined), selectedIcon: Icon(Icons.checklist), label: 'کارهای روزانه'),
          NavigationDestination(icon: Icon(Icons.auto_stories_outlined), label: 'آرشیو'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), label: 'پیشرفت'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'تنظیمات'),
        ],
      ),
    );
  }
}

class HomeTab extends StatefulWidget {
  final Future<void> Function([String?]) onEntry;
  final VoidCallback onGoal, onTasks;
  const HomeTab({super.key, required this.onEntry, required this.onGoal, required this.onTasks});
  @override State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Future<void> refresh() async { if (mounted) setState(() {}); }
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: Future.wait([AppDatabase.instance.entries(), AppDatabase.instance.goals(activeOnly: true), AppDatabase.instance.tasksForDay(isoDay(DateTime.now()))]),
    builder: (context, s) {
      final entries = s.data?[0] ?? [];
      final goals = s.data?[1] ?? [];
      final tasks = s.data?[2] ?? [];
      final today = isoDay(DateTime.now());
      final hasToday = entries.any((e) => e['day'] == today);
      final streak = _streak(entries);
      final pinned = goals.where((g) => g['pinned'] == 1).toList();
      final done = tasks.where((t) => t['done'] == 1).length;
      return RefreshIndicator(
        onRefresh: refresh,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 28), children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('سلام، به پلنر خوش آمدی 🌿', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6), Text(jalaliDate(DateTime.now()), style: TextStyle(color: Colors.grey.shade600)),
            ]),
            const CircleAvatar(backgroundColor: Color(0xFFE5EDE1), child: Icon(Icons.spa, color: seedGreen)),
          ]),
          const SizedBox(height: 20),
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: const Color(0xFFE5EDE1), borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('امروز برای چه چیزهایی سپاسگزاری؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF3F5941))),
            const SizedBox(height: 8), const Text('۱۰ لحظه یا نعمت کوچک و بزرگ را ثبت کن.', style: TextStyle(color: Color(0xFF5C6E5B))),
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: () => widget.onEntry(), icon: Icon(hasToday ? Icons.edit_outlined : Icons.edit_note), label: Text(hasToday ? 'ویرایش شکرگزاری امروز' : 'ثبت شکرگزاری امروز'), style: FilledButton.styleFrom(backgroundColor: seedGreen, foregroundColor: Colors.white)),
          ])),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _StatCard(icon: Icons.local_fire_department_outlined, title: 'روزهای پیوسته', value: faDigits('$streak'))),
            const SizedBox(width: 10), Expanded(child: _StatCard(icon: Icons.menu_book_outlined, title: 'کل یادداشت‌ها', value: faDigits('${entries.length}'))),
          ]),
          const SizedBox(height: 22),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('کارهای امروز', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextButton.icon(onPressed: widget.onTasks, icon: const Icon(Icons.arrow_back, size: 17), label: const Text('مشاهده همه')),
          ]),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.task_alt, color: seedGreen), const SizedBox(width: 8), Text('${faDigits('$done')} از ${faDigits('${tasks.length}')} کار انجام شده', style: const TextStyle(fontWeight: FontWeight.w600))]),
            const SizedBox(height: 10),
            LinearProgressIndicator(value: tasks.isEmpty ? 0 : done / tasks.length, minHeight: 8, borderRadius: BorderRadius.circular(10), color: seedGreen, backgroundColor: const Color(0xFFEAEDE6)),
            const SizedBox(height: 8), Text(tasks.isEmpty ? 'برای امروز کاری ثبت نکرده‌ای.' : 'برای ادامه، فهرست کارهایت را باز کن.', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          ]))),
          const SizedBox(height: 22),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('اهداف مهم من', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), TextButton.icon(onPressed: widget.onGoal, icon: const Icon(Icons.add, size: 18), label: const Text('هدف جدید'))]),
          if (pinned.isEmpty) Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)), child: const Text('هنوز هدفی را سنجاق نکرده‌ای. یک هدف اضافه کن تا اینجا ببینی.')) else ...pinned.map((g) => _GoalTile(goal: g, onChanged: refresh)),
          if (goals.isNotEmpty && pinned.isEmpty) ...goals.take(2).map((g) => _GoalTile(goal: g, onChanged: refresh)),
        ]),
      );
    },
  );
}

int _streak(List<Map<String, dynamic>> entries) {
  final days = entries.map((e) => e['day'] as String).toSet();
  var d = DateTime.now();
  if (!days.contains(isoDay(d))) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (days.contains(isoDay(d))) { n++; d = d.subtract(const Duration(days: 1)); }
  return n;
}

class _StatCard extends StatelessWidget {
  final IconData icon; final String title, value;
  const _StatCard({required this.icon, required this.title, required this.value});
  @override Widget build(BuildContext c) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)), child: Row(children: [
    Icon(icon, color: seedGreen), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)), Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 12))])),
  ]));
}

class _GoalTile extends StatelessWidget {
  final Map<String, dynamic> goal; final VoidCallback onChanged;
  const _GoalTile({required this.goal, required this.onChanged});
  @override Widget build(BuildContext context) {
    final progress = (goal['progress'] as num).toDouble();
    return Card(child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(goal['title'], style: const TextStyle(fontWeight: FontWeight.w600))), if (goal['pinned'] == 1) const Icon(Icons.push_pin, color: seedGreen, size: 18), PopupMenuButton<String>(
        onSelected: (v) async {
          if (v == 'pin') { await AppDatabase.instance.updateGoal(goal['id'], {'pinned': goal['pinned'] == 1 ? 0 : 1}); onChanged(); }
          if (v == 'edit') { await Navigator.push(context, MaterialPageRoute(builder: (_) => GoalEditor(goal: goal))); onChanged(); }
          if (v == 'delete') { await AppDatabase.instance.deleteGoal(goal['id']); onChanged(); }
        },
        itemBuilder: (_) => [PopupMenuItem(value: 'pin', child: Text(goal['pinned'] == 1 ? 'برداشتن سنجاق' : 'سنجاق در صفحه اصلی')), const PopupMenuItem(value: 'edit', child: Text('ویرایش')), const PopupMenuItem(value: 'delete', child: Text('حذف'))],
      )]),
      const SizedBox(height: 8), ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: progress / 100, minHeight: 8, backgroundColor: const Color(0xFFEAEDE6), color: seedGreen)),
      const SizedBox(height: 5), Align(alignment: Alignment.centerLeft, child: Text('${faDigits(progress.round().toString())}٪', style: TextStyle(color: Colors.grey.shade600, fontSize: 12))),
    ])));
  }
}

class TasksTab extends StatefulWidget {
  const TasksTab({super.key});
  @override State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  DateTime selected = DateTime.now();
  Future<void> _addTask() async {
    final controller = TextEditingController();
    final title = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('کار جدید'),
      content: TextField(controller: controller, autofocus: true, textDirection: TextDirection.rtl, decoration: const InputDecoration(hintText: 'مثلاً ۲۰ دقیقه مطالعه', hintTextDirection: TextDirection.rtl), onSubmitted: (v) => Navigator.pop(context, v.trim())),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('افزودن'))],
    ));
    controller.dispose();
    if (title != null && title.trim().isNotEmpty) { await AppDatabase.instance.addTask(isoDay(selected), title.trim()); if (mounted) setState(() {}); }
  }

  @override Widget build(BuildContext context) => FutureBuilder(
    future: AppDatabase.instance.tasksForDay(isoDay(selected)),
    builder: (context, snapshot) {
      final tasks = snapshot.data ?? [];
      final done = tasks.where((t) => t['done'] == 1).length;
      return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 28), children: [
        const Text('کارهای روزانه', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        Card(child: Padding(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(onPressed: () => setState(() => selected = selected.subtract(const Duration(days: 1))), icon: const Icon(Icons.chevron_right)),
          Column(children: [Text(jalaliDate(selected), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), if (isoDay(selected) == isoDay(DateTime.now())) const Text('امروز', style: TextStyle(color: seedGreen, fontSize: 12))]),
          IconButton(onPressed: () => setState(() => selected = selected.add(const Duration(days: 1))), icon: const Icon(Icons.chevron_left)),
        ]))),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('${faDigits('$done')} از ${faDigits('${tasks.length}')} کار انجام شده', style: const TextStyle(fontWeight: FontWeight.w600)), Text('${faDigits(tasks.isEmpty ? '۰' : (done * 100 ~/ tasks.length).toString())}٪', style: const TextStyle(color: seedGreen, fontWeight: FontWeight.bold))]),
        const SizedBox(height: 8), LinearProgressIndicator(value: tasks.isEmpty ? 0 : done / tasks.length, minHeight: 9, borderRadius: BorderRadius.circular(10), color: seedGreen, backgroundColor: const Color(0xFFE6E9E1)),
        const SizedBox(height: 18),
        FilledButton.icon(onPressed: _addTask, icon: const Icon(Icons.add), label: const Text('افزودن کار جدید'), style: FilledButton.styleFrom(backgroundColor: seedGreen, foregroundColor: Colors.white, padding: const EdgeInsets.all(14))),
        const SizedBox(height: 12),
        if (snapshot.connectionState == ConnectionState.waiting) const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
        else if (tasks.isEmpty) Container(padding: const EdgeInsets.all(25), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)), child: const Column(children: [Icon(Icons.checklist, color: seedGreen, size: 38), SizedBox(height: 10), Text('هنوز کاری برای این روز ننوشته‌ای.', style: TextStyle(fontWeight: FontWeight.w600)), SizedBox(height: 5), Text('کارهای کوچک امروز، پیشرفت‌های بزرگ فردا هستند.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54))]))
        else ...tasks.map((task) => Card(child: CheckboxListTile(
          value: task['done'] == 1,
          activeColor: seedGreen,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(task['title'].toString(), textDirection: TextDirection.rtl, style: TextStyle(decoration: task['done'] == 1 ? TextDecoration.lineThrough : TextDecoration.none, color: task['done'] == 1 ? Colors.black45 : Colors.black87)),
          onChanged: (v) async { await AppDatabase.instance.setTaskDone(task['id'] as int, v ?? false); if (mounted) setState(() {}); },
          secondary: IconButton(tooltip: 'حذف', icon: const Icon(Icons.delete_outline, color: Colors.black38), onPressed: () async { await AppDatabase.instance.deleteTask(task['id'] as int); if (mounted) setState(() {}); }),
        ))),
      ]);
    },
  );
}

class ProgressTab extends StatefulWidget {
  const ProgressTab({super.key});
  @override State<ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends State<ProgressTab> {
  Jalali month = Jalali.now();
  @override Widget build(BuildContext context) {
    final first = month.copy(day: 1).toDateTime();
    final last = month.copy(day: month.monthLength).toDateTime();
    return FutureBuilder(
      future: AppDatabase.instance.tasksBetween(isoDay(first), isoDay(last)),
      builder: (context, snapshot) {
        final tasks = snapshot.data ?? [];
        final total = tasks.length;
        final completed = tasks.where((t) => t['done'] == 1).length;
        final percent = total == 0 ? 0 : completed / total;
        final perDay = <String, List<Map<String, dynamic>>>{};
        for (final task in tasks) { (perDay[task['day'] as String] ??= []).add(task); }
        return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 28), children: [
          const Text('نمودار پیشرفت', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          Card(child: Padding(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            IconButton(onPressed: () => setState(() => month = month.addMonths(-1)), icon: const Icon(Icons.chevron_right)),
            Text('${month.formatter.mN} ${faDigits(month.year.toString())}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            IconButton(onPressed: () => setState(() => month = month.addMonths(1)), icon: const Icon(Icons.chevron_left)),
          ]))),
          const SizedBox(height: 14),
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: const Color(0xFFE5EDE1), borderRadius: BorderRadius.circular(22)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('پیشرفت کل ماه', style: TextStyle(color: Color(0xFF3F5941), fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('${faDigits((percent * 100).round().toString())}٪', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Color(0xFF3F5941))),
            const SizedBox(height: 10),
            ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: percent.toDouble(), minHeight: 11, backgroundColor: Colors.white, color: seedGreen)),
            const SizedBox(height: 10),
            Text('${faDigits('$completed')} کار انجام‌شده از ${faDigits('$total')} کار ثبت‌شده', style: const TextStyle(color: Color(0xFF5C6E5B))),
          ])),
          const SizedBox(height: 22),
          const Text('روند روزانه', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('هر ستون نشان می‌دهد چند درصد از کارهای همان روز انجام شده است.', style: TextStyle(color: Colors.black54, fontSize: 12)),
          const SizedBox(height: 14),
          if (snapshot.connectionState == ConnectionState.waiting) const Center(child: CircularProgressIndicator())
          else if (total == 0) Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)), child: const Text('هنوز برای این ماه کاری ثبت نشده است. وقتی کارهایت را اضافه کنی، نمودار اینجا شکل می‌گیرد.', textAlign: TextAlign.center))
          else SingleChildScrollView(scrollDirection: Axis.horizontal, reverse: true, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: List.generate(month.monthLength, (i) {
            final day = i + 1;
            final date = month.copy(day: day).toDateTime();
            final list = perDay[isoDay(date)] ?? [];
            final ratio = list.isEmpty ? 0.0 : list.where((t) => t['done'] == 1).length / list.length;
            return Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: SizedBox(width: 23, child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(list.isEmpty ? '' : '${(ratio * 100).round()}%', style: const TextStyle(fontSize: 9, color: Colors.black54)),
              const SizedBox(height: 5),
              Container(height: 100, alignment: Alignment.bottomCenter, child: Container(width: 15, height: list.isEmpty ? 3 : (ratio * 94).clamp(5, 94).toDouble(), decoration: BoxDecoration(color: list.isEmpty ? const Color(0xFFE3E6DF) : seedGreen, borderRadius: BorderRadius.circular(5)))),
              const SizedBox(height: 6), Text(faDigits('$day'), style: const TextStyle(fontSize: 10)),
            ])));
          }))),
          const SizedBox(height: 20),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [const Icon(Icons.lightbulb_outline, color: seedGreen), const SizedBox(width: 10), Expanded(child: Text(total == 0 ? 'از یک کار کوچک شروع کن؛ لازم نیست همه چیز را یک‌باره تغییر بدهی.' : 'به جای کامل بودن، روی استمرار تمرکز کن. هر تیک یک قدم رو به جلوست.', style: const TextStyle(color: Colors.black54)))]))),
        ]);
      },
    );
  }
}

class ArchiveTab extends StatelessWidget {
  final Future<void> Function([String?]) onEntry;
  const ArchiveTab({super.key, required this.onEntry});
  @override Widget build(BuildContext context) => FutureBuilder(
    future: AppDatabase.instance.entries(),
    builder: (c, s) {
      final rows = s.data ?? [];
      return ListView(padding: const EdgeInsets.all(20), children: [
        const Text('آرشیو شکرگزاری', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        if (rows.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('هنوز یادداشتی ثبت نکرده‌ای. اولین شکرگزاری‌ات را بنویس.')))
        else ...rows.map((e) {
          final items = List.generate(10, (i) => e['item${i + 1}']).where((x) => x != null && x.toString().trim().isNotEmpty).join(' • ');
          return Card(child: ListTile(
            onTap: () => onEntry(e['day']),
            leading: const CircleAvatar(backgroundColor: Color(0xFFE5EDE1), child: Icon(Icons.spa, color: seedGreen)),
            title: Text(_archiveDate(e['day'])), subtitle: Text(items, maxLines: 2, overflow: TextOverflow.ellipsis), trailing: const Icon(Icons.chevron_left),
          ));
        }),
      ]);
    },
  );
}

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});
  @override State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  bool enabled = false;
  TimeOfDay time = const TimeOfDay(hour: 21, minute: 0);
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() { enabled = p.getBool('reminder') ?? false; time = TimeOfDay(hour: p.getInt('hour') ?? 21, minute: p.getInt('minute') ?? 0); });
  }
  Future<void> _toggle(bool v) async {
    final p = await SharedPreferences.getInstance(); await p.setBool('reminder', v);
    if (v) { await ReminderService.schedule(time.hour, time.minute); } else { await ReminderService.cancel(); }
    if (mounted) setState(() => enabled = v);
  }
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('تنظیمات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const SizedBox(height: 18),
    Card(child: SwitchListTile(value: enabled, onChanged: _toggle, title: const Text('یادآوری روزانه'), subtitle: const Text('هر روز برای شکرگزاری به تو یادآوری می‌کنیم.'), secondary: const Icon(Icons.notifications_active_outlined, color: seedGreen))),
    Card(child: ListTile(leading: const Icon(Icons.access_time, color: seedGreen), title: const Text('ساعت یادآوری'), subtitle: Text(time.format(context)), onTap: () async {
      final t = await showTimePicker(context: context, initialTime: time);
      if (t != null) { final p = await SharedPreferences.getInstance(); await p.setInt('hour', t.hour); await p.setInt('minute', t.minute); if (mounted) setState(() => time = t); if (enabled) await ReminderService.schedule(t.hour, t.minute); }
    })),
    const SizedBox(height: 20), const Center(child: Text('پلنر | همراه کوچک قدردانی و رشد تو 🌱', style: TextStyle(color: Colors.black45))),
  ]);
}

String _archiveDate(String value) { final p = value.split('-').map(int.parse).toList(); return jalaliDate(DateTime(p[0], p[1], p[2])); }
