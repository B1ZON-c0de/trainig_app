import 'dart:async';
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import "package:flutter/material.dart" show BottomNavigationBarItem;
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

const blue = Color(0xFF2463EB);
const bg = Color(0xFFF5F6FA);
const ink = Color(0xFF111827);
const muted = Color(0xFF68738A);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final box = await Hive.openBox('training');
  final raw =
      jsonDecode(await rootBundle.loadString('assets/training_data.json'));
  await box.put('plans', raw['plans']);
  if (box.get('history') == null) {
    await box.put('history', raw['history']);
  }
  runApp(const TrainingApp());
}

class TrainingApp extends StatelessWidget {
  const TrainingApp({super.key});
  @override
  Widget build(BuildContext context) => const CupertinoApp(
        debugShowCheckedModeBanner: false,
        theme: CupertinoThemeData(
          primaryColor: blue,
          scaffoldBackgroundColor: bg,
          textTheme: CupertinoTextThemeData(
            textStyle: TextStyle(color: ink, fontSize: 16),
            navTitleTextStyle: TextStyle(
                color: ink, fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        home: RootPage(),
      );
}

class RootPage extends StatefulWidget {
  const RootPage({super.key});
  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => CupertinoTabScaffold(
        tabBar: CupertinoTabBar(
          height: 46,
          iconSize: 23,
          activeColor: blue,
          inactiveColor: const Color(0xFF9299A8),
          backgroundColor: const Color(0xF9FFFFFF),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(CupertinoIcons.sportscourt), label: 'Тренировка'),
            BottomNavigationBarItem(
                icon: Icon(CupertinoIcons.clock), label: 'История'),
            BottomNavigationBarItem(
                icon: Icon(CupertinoIcons.settings), label: 'Настройки'),
          ],
        ),
        tabBuilder: (context, index) => CupertinoTabView(
          builder: (_) => index == 0
              ? const WorkoutPage()
              : index == 1
                  ? const HistoryPage()
                  : const SettingsPage(),
        ),
      );
}

Map<String, dynamic> get plans =>
    Map<String, dynamic>.from(Hive.box('training').get('plans'));
List<Map<String, dynamic>> get logs =>
    (Hive.box('training').get('history') as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
Future<void> saveLogs(List<Map<String, dynamic>> value) =>
    Hive.box('training').put('history', value);

class WorkoutPage extends StatefulWidget {
  const WorkoutPage({super.key});
  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  int week = 1;
  final names = const [
    'Подтягивания',
    'Подтягивания обратным хватом',
    'Брусья',
    'Пресс'
  ];
  int doneFor(String name) =>
      logs.where((e) => e['exercise'] == name && e['week'] == week).length;
  List<int> planFor(String name) {
    final item = Map<String, dynamic>.from(plans[name]);
    if (week > (item['weeks'] as int)) return [];
    return (item['sets'] as List)
        .map((row) => (row as List)[week - 1])
        .where((v) => v != null)
        .map((v) => (v as num).toInt())
        .toList();
  }

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
        child: SafeArea(
            child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 14),
              child: Row(children: [
                const Expanded(
                    child: Text('Тренировки',
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.8))),
                CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.of(context).push(
                        CupertinoPageRoute(
                            builder: (_) => const SettingsPage())),
                    child:
                        const Icon(CupertinoIcons.gear, size: 25, color: blue)),
              ])),
          WeekPicker(week: week, onChanged: (v) => setState(() => week = v)),
          Expanded(
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  children: [
                for (final name in names)
                  Builder(builder: (context) {
                    final p = planFor(name);
                    final completed = doneFor(name);
                    final pct = p.isEmpty ? 0.0 : (completed > 0 ? 1.0 : 0.0);
                    return Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.of(context).push(
                              CupertinoPageRoute(
                                  builder: (_) =>
                                      ExercisePage(name: name, week: week))),
                          child: Container(
                              padding: const EdgeInsets.all(17),
                              decoration: BoxDecoration(
                                  color: CupertinoColors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                      color: const Color(0xFFE5E8F0))),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      Expanded(
                                          child: Text(name,
                                              style: const TextStyle(
                                                  color: ink,
                                                  fontSize: 17,
                                                  fontWeight:
                                                      FontWeight.w700))),
                                      const Icon(CupertinoIcons.chevron_right,
                                          color: blue)
                                    ]),
                                    const SizedBox(height: 7),
                                    Text(
                                        p.isEmpty
                                            ? 'План для этой недели не задан'
                                            : 'План: ${p.join(' / ')}',
                                        style: const TextStyle(
                                            color: muted, fontSize: 14)),
                                    const SizedBox(height: 12),
                                    CupertinoProgressBar(value: pct),
                                    const SizedBox(height: 7),
                                    Text(
                                        completed > 0
                                            ? '$completed трен. записано на этой неделе'
                                            : 'Открыть упражнение',
                                        style: const TextStyle(
                                            color: blue,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600)),
                                  ])),
                        ));
                  }),
              ])),
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SizedBox(
                  width: double.infinity,
                  child: CupertinoButton.filled(
                    borderRadius: BorderRadius.circular(15),
                    onPressed: () => Navigator.of(context).push(
                        CupertinoPageRoute(
                            builder: (_) =>
                                ExercisePage(name: names.first, week: week))),
                    child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(CupertinoIcons.play_fill, size: 17),
                          SizedBox(width: 9),
                          Text('Начать тренировку',
                              style: TextStyle(fontWeight: FontWeight.w600))
                        ]),
                  ))),
        ])),
      );
}

class CupertinoProgressBar extends StatelessWidget {
  final double value;
  const CupertinoProgressBar({super.key, required this.value});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 7,
        child: LayoutBuilder(
          builder: (context, constraints) => ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(color: const Color(0xFFE5E8F0)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: constraints.maxWidth * value.clamp(0.0, 1.0),
                    color: blue,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class WeekPicker extends StatelessWidget {
  final int week;
  final ValueChanged<int> onChanged;
  const WeekPicker({super.key, required this.week, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        decoration: BoxDecoration(
            color: const Color(0xFFEDEFF6),
            borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              onPressed: week > 1 ? () => onChanged(week - 1) : null,
              child: const Icon(CupertinoIcons.chevron_left, color: muted)),
          Expanded(
              child: Center(
                  child: Text('Неделя $week',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)))),
          CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              onPressed: week < 30 ? () => onChanged(week + 1) : null,
              child: const Icon(CupertinoIcons.chevron_right, color: muted)),
        ]),
      ));
}

class ExercisePage extends StatefulWidget {
  final String name;
  final int week;
  const ExercisePage({super.key, required this.name, required this.week});
  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  late List<int> target;
  late List<TextEditingController> fields;
  int seconds = 90, remaining = 90;
  Timer? ticker;
  DateTime? finishAt;
  bool running = false;
  @override
  void initState() {
    super.initState();
    final item = Map<String, dynamic>.from(plans[widget.name]);
    final rows = item['sets'] as List;
    target = [];
    for (final row in rows) {
      final v = (row as List)[widget.week - 1];
      if (v != null) target.add((v as num).toInt());
    }
    fields = List.generate(target.length, (_) => TextEditingController());
  }

  @override
  void dispose() {
    ticker?.cancel();
    for (final c in fields) {
      c.dispose();
    }
    super.dispose();
  }

  int get actual => fields.fold(0, (s, c) => s + (int.tryParse(c.text) ?? 0));
  void startTimer() {
    ticker?.cancel();
    setState(() {
      running = true;
      remaining = seconds;
      finishAt = DateTime.now().add(Duration(seconds: seconds));
    });
    ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final left = finishAt!.difference(DateTime.now()).inMilliseconds;
      if (left <= 0) {
        ticker?.cancel();
        setState(() {
          remaining = 0;
          running = false;
        });
      } else if (mounted) setState(() => remaining = (left / 1000).ceil());
    });
  }

  void save() {
    final now = DateTime.now();
    final item = {
      'date': now.toIso8601String().substring(0, 10),
      'exercise': widget.name,
      'week': widget.week,
      'plan': target,
      'actual': fields.map((c) => int.tryParse(c.text)).toList(),
      'status':
          actual >= target.fold(0, (a, b) => a + b) ? 'Выполнено' : 'Частично',
      'bodyWeight': null,
      'duration': null,
      'feeling': '',
      'note': ''
    };
    final all = logs..add(item);
    saveLogs(all);
    showCupertinoDialog(
        context: context,
        builder: (_) => CupertinoAlertDialog(
                title: const Text('Сохранено'),
                content: const Text('Результат тренировки записан.'),
                actions: [
                  CupertinoDialogAction(
                      child: const Text('Готово'),
                      onPressed: () => Navigator.pop(context))
                ]));
  }

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
            middle: Text(widget.name),
            leading: CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => Navigator.pop(context),
                child: const Text('Назад'))),
        child: SafeArea(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                children: [
              WeekPicker(
                  week: widget.week,
                  onChanged: (v) => Navigator.of(context).pushReplacement(
                      CupertinoPageRoute(
                          builder: (_) =>
                              ExercisePage(name: widget.name, week: v)))),
              const SizedBox(height: 20),
              for (int i = 0; i < target.length; i++)
                Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('Подход ${i + 1}',
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                            Text('План: ${target[i]}',
                                style: const TextStyle(color: muted))
                          ])),
                      SizedBox(
                          width: 100,
                          child: CupertinoTextField(
                              controller: fields[i],
                              keyboardType: TextInputType.number,
                              placeholder: '—',
                              textAlign: TextAlign.center,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                  color: CupertinoColors.white,
                                  border: Border.all(
                                      color: const Color(0xFFDDE2EC)),
                                  borderRadius: BorderRadius.circular(11)),
                              onChanged: (_) => setState(() {}))),
                    ])),
              const SizedBox(height: 14),
              Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: CupertinoColors.white,
                      borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    Expanded(
                        child: Column(children: [
                      const Text('План', style: TextStyle(color: muted)),
                      Text('${target.fold(0, (a, b) => a + b)}',
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.w800))
                    ])),
                    Expanded(
                        child: Column(children: [
                      const Text('Факт', style: TextStyle(color: muted)),
                      Text('$actual',
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: blue))
                    ])),
                  ])),
              const SizedBox(height: 18),
              Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: const Color(0xFFECEFF8),
                      borderRadius: BorderRadius.circular(18)),
                  child: Column(children: [
                    const Text('Отдых между подходами',
                        style:
                            TextStyle(fontWeight: FontWeight.w700, color: ink)),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      CupertinoButton(
                          padding: const EdgeInsets.all(8),
                          onPressed: seconds > 15
                              ? () => setState(() => seconds -= 15)
                              : null,
                          child: const Icon(CupertinoIcons.minus_circle,
                              color: blue)),
                      CupertinoButton(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          onPressed: () => showCupertinoModalPopup(
                              context: context,
                              builder: (_) => CupertinoActionSheet(
                                  title: const Text('Время отдыха'),
                                  actions: [
                                    for (final s in [
                                      30,
                                      45,
                                      60,
                                      90,
                                      120,
                                      150,
                                      180,
                                      240
                                    ])
                                      CupertinoActionSheetAction(
                                          onPressed: () {
                                            setState(() {
                                              seconds = s;
                                              remaining = s;
                                            });
                                            Navigator.pop(context);
                                          },
                                          child: Text('$s секунд')),
                                  ],
                                  cancelButton: CupertinoActionSheetAction(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Отмена')))),
                          child: Text('$seconds сек',
                              style: const TextStyle(
                                  color: ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700))),
                      CupertinoButton(
                          padding: const EdgeInsets.all(8),
                          onPressed: () => setState(() => seconds += 15),
                          child: const Icon(CupertinoIcons.plus_circle,
                              color: blue)),
                    ]),
                    Text(
                        '${(remaining ~/ 60).toString().padLeft(2, '0')}:${(remaining % 60).toString().padLeft(2, '0')}',
                        style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w800,
                            color: ink)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                          child: CupertinoButton.filled(
                              onPressed: running
                                  ? () {
                                      ticker?.cancel();
                                      setState(() => running = false);
                                    }
                                  : startTimer,
                              child: Text(running ? 'Пауза' : 'Старт'))),
                      const SizedBox(width: 10),
                      Expanded(
                          child: CupertinoButton(
                              color: const Color(0xFFDDE2EE),
                              onPressed: () {
                                ticker?.cancel();
                                setState(() {
                                  running = false;
                                  remaining = seconds;
                                });
                              },
                              child: const Text('Сброс',
                                  style: TextStyle(color: ink)))),
                    ]),
                  ])),
              const SizedBox(height: 18),
              CupertinoButton.filled(
                  onPressed: save, child: const Text('Сохранить тренировку')),
            ])),
      );
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  @override
  Widget build(BuildContext context) {
    final all = logs.reversed.toList();
    final total = all.fold<int>(
        0,
        (s, e) =>
            s +
            ((e['actual'] as List)
                .whereType<num>()
                .fold<int>(0, (a, b) => a + b.toInt())));
    return CupertinoPageScaffold(
        child: SafeArea(
            child: Column(children: [
      const Padding(
          padding: EdgeInsets.fromLTRB(22, 18, 22, 14),
          child: Align(
              alignment: Alignment.centerLeft,
              child: Text('История',
                  style:
                      TextStyle(fontSize: 30, fontWeight: FontWeight.w800)))),
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Expanded(
                child: StatCard(label: 'Всего повторений', value: '$total')),
            const SizedBox(width: 10),
            Expanded(child: StatCard(label: 'Записей', value: '${all.length}')),
          ])),
      Expanded(
          child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: all.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final e = all[i];
                final sum = (e['actual'] as List)
                    .whereType<num>()
                    .fold<int>(0, (a, b) => a + b.toInt());
                return Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                        color: CupertinoColors.white,
                        borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(e['exercise'] ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text('${e['date']} · Неделя ${e['week']}',
                                style:
                                    const TextStyle(color: muted, fontSize: 13))
                          ])),
                      Text('$sum повторений',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(width: 5),
                      const Icon(CupertinoIcons.chevron_right,
                          color: muted, size: 16),
                    ]));
              })),
    ])));
  }
}

class StatCard extends StatelessWidget {
  final String label, value;
  const StatCard({super.key, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: const Color(0xFFECEFF8),
          borderRadius: BorderRadius.circular(15)),
      child: Column(children: [
        Text(label, style: const TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 6),
        Text(value,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800))
      ]));
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
          child: SafeArea(
              child: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Настройки',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: CupertinoColors.white,
                borderRadius: BorderRadius.circular(15)),
            child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Сохранение данных',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                  SizedBox(height: 7),
                  Text(
                      'Результаты сохраняются локально в браузере на этом устройстве. Не очищай данные сайта, чтобы не потерять записи.',
                      style: TextStyle(color: muted, height: 1.4)),
                ])),
        const SizedBox(height: 12),
        CupertinoButton.filled(
            onPressed: () async {
              final data = jsonEncode({'history': logs, 'plans': plans});
              await Clipboard.setData(ClipboardData(text: data));
              if (context.mounted)
                showCupertinoDialog(
                    context: context,
                    builder: (_) => CupertinoAlertDialog(
                            title: const Text('Резервная копия'),
                            content: const Text(
                                'JSON скопирован в буфер обмена. Сохрани его в файл.'),
                            actions: [
                              CupertinoDialogAction(
                                  child: const Text('OK'),
                                  onPressed: () => Navigator.pop(context))
                            ]));
            },
            child: const Text('Скопировать резервную копию')),
        const SizedBox(height: 8),
        CupertinoButton(
            onPressed: () async {
              final clip = await Clipboard.getData(Clipboard.kTextPlain);
              try {
                final decoded = jsonDecode(clip?.text ?? '');
                final restored = (decoded['history'] as List)
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList();
                await saveLogs(restored);
                if (context.mounted)
                  showCupertinoDialog(
                      context: context,
                      builder: (_) => CupertinoAlertDialog(
                              title: const Text('Восстановлено'),
                              content:
                                  Text('Загружено записей: ${restored.length}'),
                              actions: [
                                CupertinoDialogAction(
                                    child: const Text('OK'),
                                    onPressed: () => Navigator.pop(context))
                              ]));
              } catch (_) {
                if (context.mounted)
                  showCupertinoDialog(
                      context: context,
                      builder: (_) => CupertinoAlertDialog(
                              title: const Text('Не удалось восстановить'),
                              content: const Text(
                                  'В буфере обмена нет корректной резервной копии приложения.'),
                              actions: [
                                CupertinoDialogAction(
                                    child: const Text('OK'),
                                    onPressed: () => Navigator.pop(context))
                              ]));
              }
            },
            child: const Text('Восстановить из буфера обмена')),
        const SizedBox(height: 12),
        const Text('Версия MVP 0.1.0 · Cupertino UI · Flutter Web / PWA',
            style: TextStyle(color: muted, fontSize: 12)),
      ])));
}
