import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'exercise_guide.dart';
import 'exercise_illustration.dart';
import 'exercise_assets.dart';
import 'progress_screen.dart';
import 'workout_api.dart';
import 'workout_view_model.dart';

const _ink = Color(0xFF192A23);
const _muted = Color(0xFF66736C);
const _lime = Color(0xFFB7D36B);
const _orange = Color(0xFFE66A3D);
const _readyCountdownSeconds = 10;
const _warmupTransitionSeconds = 10;
const _exerciseTransitionSeconds = 30;
const _cooldownTransitionSeconds = 10;
const _setRestSeconds = 30;
const _estimatedSecondsPerRepetition = 3;

class _WorkoutTimeEstimate {
  const _WorkoutTimeEstimate({
    required this.warmupSeconds,
    required this.mainWorkoutSeconds,
  });

  final int warmupSeconds;
  final int mainWorkoutSeconds;

  int get totalSeconds => warmupSeconds + mainWorkoutSeconds;

  String get summary =>
      'รวมประมาณ ${(totalSeconds / 60).ceil()} นาที · '
      'วอร์มอัพประมาณ ${(warmupSeconds / 60).ceil()} นาที + '
      'ฝึกหลักประมาณ ${(mainWorkoutSeconds / 60).ceil()} นาที';
}

_WorkoutTimeEstimate _estimateWorkoutTime(List<Exercise> exercises) {
  final warmupSeconds =
      warmupMovements.fold<int>(
        0,
        (total, movement) => total + movement.durationSeconds,
      ) +
      _warmupTransitionSeconds * (warmupMovements.length - 1);
  if (exercises.isEmpty) {
    return _WorkoutTimeEstimate(
      warmupSeconds: warmupSeconds,
      mainWorkoutSeconds: 0,
    );
  }

  final exerciseSeconds = exercises.fold<int>(0, (total, exercise) {
    final sets = exercise.sets < 1 ? 1 : exercise.sets;
    final workSeconds = exercise.unit == 'seconds'
        ? exercise.durationSeconds
        : exercise.repetitions * _estimatedSecondsPerRepetition;
    return total + workSeconds * sets + _setRestSeconds * (sets - 1);
  });
  return _WorkoutTimeEstimate(
    warmupSeconds: warmupSeconds,
    mainWorkoutSeconds:
        _readyCountdownSeconds +
        exerciseSeconds +
        _exerciseTransitionSeconds * (exercises.length - 1),
  );
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({
    super.key,
    required this.onSignIn,
    required this.isLoading,
    this.error,
  });

  final Future<void> Function() onSignIn;
  final bool isLoading;
  final Object? error;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: _ink,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.bolt, color: _lime, size: 36),
                ),
                const SizedBox(height: 22),
                const Text(
                  'MOVE DAILY',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'ยินดีต้อนรับกลับ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'เข้าสู่ระบบด้วยบัญชีผู้ให้บริการเพื่อไปต่อกับเป้าหมายของคุณ',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted),
                ),
                const SizedBox(height: 30),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: isLoading ? null : onSignIn,
                  style: FilledButton.styleFrom(
                    backgroundColor: _ink,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'เข้าสู่ระบบผ่าน OIDC',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.service, required this.onSignOut});

  final WorkoutViewModel service;
  final Future<void> Function() onSignOut;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<void> _loadTask;
  WorkoutStats _stats = const WorkoutStats(
    completedDays: 0,
    totalExercises: 0,
    totalCalories: 0,
    totalMinutes: 0,
  );
  List<WeightEntry> _weightHistory = const [];
  List<WorkoutRecord> _workouts = const [];
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _loadTask = _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<Object>([
        widget.service.fetchStats(),
        widget.service.fetchWeightHistory(),
        widget.service.fetchWorkouts(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as WorkoutStats;
        _weightHistory = results[1] as List<WeightEntry>;
        _workouts = results[2] as List<WorkoutRecord>;
        _loadError = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _loadError = error);
      }
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _loadTask = _load();
    });
    await _loadTask;
  }

  Future<void> _openCategory(WorkoutCategory category) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            WorkoutCategoryScreen(service: widget.service, category: category),
      ),
    );
    if (mounted) await _refresh();
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => WorkoutHistoryScreen(service: widget.service),
      ),
    );
    if (mounted) await _refresh();
  }

  Future<void> _signOut() async {
    await widget.onSignOut();
    if (mounted) {
      final error = context.read<AuthViewModel>().error;
      if (error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('ออกจากระบบไม่สำเร็จ: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: FutureBuilder<void>(
        future: _loadTask,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_loadError != null) {
            return _ConnectionError(error: _loadError!, onRetry: _refresh);
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
                  sliver: SliverList.list(
                    children: [
                      _TopBar(
                        onOpenHistory: _openHistory,
                        onOpenProfile: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProfileScreen(service: widget.service),
                            ),
                          );
                          if (mounted) await _refresh();
                        },
                        onOpenProgress: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) =>
                                WorkoutProgressScreen(service: widget.service),
                          ),
                        ),
                        onSignOut: _signOut,
                      ),
                      const SizedBox(height: 16),
                      _StatsCard(stats: _stats),
                      const SizedBox(height: 16),
                      _RecentWorkoutCard(
                        workouts: _workouts,
                        onOpen: _openHistory,
                      ),
                      const SizedBox(height: 26),
                      const Text(
                        'ออกกำลังกายที่บ้าน',
                        style: TextStyle(
                          fontSize: 34,
                          height: 1.12,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'เลือกกลุ่มกล้ามเนื้อเพื่อดูแผนฝึก',
                        style: TextStyle(color: _muted),
                      ),
                      const SizedBox(height: 18),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final cardWidth = (constraints.maxWidth - 12) / 2;
                          return Wrap(
                            key: const ValueKey('workout-category-grid'),
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final category in workoutCategories)
                                SizedBox(
                                  width: cardWidth,
                                  child: AspectRatio(
                                    aspectRatio: 0.94,
                                    child: _WorkoutCategoryCard(
                                      category: category,
                                      onTap: () => _openCategory(category),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      if (isWeightUpdateDue(_weightHistory)) ...[
                        const SizedBox(height: 12),
                        _WeightReminderCard(
                          onUpdate: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => WorkoutProgressScreen(
                                service: widget.service,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _WorkoutCategoryCard extends StatelessWidget {
  const _WorkoutCategoryCard({required this.category, required this.onTap});

  final WorkoutCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      key: ValueKey('category-${category.focus}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: ColoredBox(
                color: const Color(0xFFF4F2EA),
                child: Image.asset(
                  category.image,
                  package: 'home_workout_frontend',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(Icons.image_not_supported_outlined, size: 32),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  category.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _RecentWorkoutCard extends StatelessWidget {
  const _RecentWorkoutCard({required this.workouts, required this.onOpen});

  final List<WorkoutRecord> workouts;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final latest = workouts.isEmpty ? null : workouts.first;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'การฝึกล่าสุด',
              style: TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              latest == null
                  ? 'เริ่มฝึกเพื่อบันทึกความคืบหน้าของคุณ'
                  : '${latest.title} · ${workoutFocusLabel(latest.focus)}',
              style: const TextStyle(color: _muted),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const ValueKey('open-recent-workouts'),
                onPressed: onOpen,
                icon: const Icon(Icons.calendar_month_outlined),
                label: const Text('ประวัติและปฏิทิน'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WorkoutCategoryScreen extends StatefulWidget {
  const WorkoutCategoryScreen({
    super.key,
    required this.service,
    required this.category,
    this.initialDifficulty = 'beginner',
  });

  final WorkoutViewModel service;
  final WorkoutCategory category;
  final String initialDifficulty;

  @override
  State<WorkoutCategoryScreen> createState() => _WorkoutCategoryScreenState();
}

class _WorkoutCategoryScreenState extends State<WorkoutCategoryScreen> {
  static const _levels = [
    ('beginner', 'เริ่มฝึก'),
    ('intermediate', 'ปานกลาง'),
    ('advanced', 'ขั้นสูง'),
  ];

  late String _difficulty = widget.initialDifficulty;
  late Future<WorkoutPlan> _planTask;

  @override
  void initState() {
    super.initState();
    _planTask = _loadPlan();
  }

  Future<WorkoutPlan> _loadPlan() => widget.service.fetchPlan(
    focus: widget.category.focus,
    difficulty: _difficulty,
  );

  Future<void> _selectDifficulty(String difficulty) async {
    setState(() {
      _difficulty = difficulty;
      _planTask = _loadPlan();
    });
  }

  Future<void> _openDay(WorkoutPlan plan, WorkoutPlanDay day) async {
    if (day.isRestDay || (!day.isAvailable && !day.isCompleted)) return;
    final completedWorkout = await Navigator.of(context).push<WorkoutRecord>(
      MaterialPageRoute(
        builder: (_) => ExerciseDetailScreen(
          service: widget.service,
          day: day,
          focus: widget.category.focus,
          difficulty: _difficulty,
        ),
      ),
    );
    if (completedWorkout != null && mounted) {
      setState(() {
        _planTask = _loadPlan();
      });
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => WorkoutSummaryScreen(
            service: widget.service,
            workout: completedWorkout,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.category.title)),
    body: SafeArea(
      child: FutureBuilder<WorkoutPlan>(
        future: _planTask,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ConnectionError(
              error: snapshot.error!,
              onRetry: () => setState(() {
                _planTask = _loadPlan();
              }),
            );
          }
          final plan = snapshot.data!;
          final today = plan.days[plan.currentDay - 1];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ColoredBox(
                  color: const Color(0xFFF4F2EA),
                  child: Image.asset(
                    widget.category.image,
                    package: 'home_workout_frontend',
                    height: 190,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const _SectionHeading(
                title: 'ระดับความยาก',
                trailing: 'เลือกให้เหมาะกับคุณ',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: _levels
                    .map(
                      (level) => ChoiceChip(
                        label: Text(level.$2),
                        selected: _difficulty == level.$1,
                        onSelected: (_) => _selectDifficulty(level.$1),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 24),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ชาเลนจ์ 4 สัปดาห์ · วันที่ ${plan.currentDay} / 28',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(today.title, style: const TextStyle(color: _muted)),
                      if (today.isRestDay) ...[
                        const SizedBox(height: 14),
                        const Text(
                          'วันนี้เป็นวันพักฟื้น ไม่ต้องเริ่มการฝึก',
                          style: TextStyle(
                            color: Color(0xFF658344),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 12),
                        Text(
                          '${today.exercises.length} ท่า · '
                          '${_estimateWorkoutTime(today.exercises).summary}',
                          style: const TextStyle(color: _muted),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const ValueKey('start-category-workout'),
                            onPressed: today.isAvailable || today.isCompleted
                                ? () => _openDay(plan, today)
                                : null,
                            icon: Icon(
                              today.isCompleted
                                  ? Icons.visibility_outlined
                                  : Icons.play_arrow,
                            ),
                            label: Text(
                              today.isCompleted
                                  ? 'ดูท่าฝึกวันนี้'
                                  : 'เริ่มฝึกวันนี้',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => WorkoutHistoryScreen(
                      service: widget.service,
                      initialFocus: widget.category.focus,
                      initialDifficulty: _difficulty,
                    ),
                  ),
                ),
                icon: const Icon(Icons.calendar_month_outlined),
                label: const Text('ดูปฏิทินและประวัติการฝึก'),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onOpenHistory,
    required this.onOpenProfile,
    required this.onOpenProgress,
    required this.onSignOut,
  });

  final VoidCallback onOpenHistory;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenProgress;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(color: _ink, shape: BoxShape.circle),
          child: const Icon(Icons.bolt, color: _lime, size: 23),
        ),
        const SizedBox(width: 10),
        const Text(
          'MOVE DAILY',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            letterSpacing: 1.2,
            color: _ink,
          ),
        ),
        const Spacer(),
        Text(
          '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}',
          style: const TextStyle(color: _muted, fontWeight: FontWeight.w600),
        ),
        IconButton(
          tooltip: 'ประวัติการฝึก',
          onPressed: onOpenHistory,
          icon: const Icon(Icons.history, color: _ink),
        ),
        IconButton(
          tooltip: 'โปรไฟล์',
          onPressed: onOpenProfile,
          icon: const Icon(Icons.person_outline, color: _ink),
        ),
        IconButton(
          tooltip: 'ความก้าวหน้า',
          onPressed: onOpenProgress,
          icon: const Icon(Icons.insights_outlined, color: _ink),
        ),
        IconButton(
          tooltip: 'ออกจากระบบ',
          onPressed: onSignOut,
          icon: const Icon(Icons.logout, color: _ink),
        ),
      ],
    );
  }
}

class _WeightReminderCard extends StatelessWidget {
  const _WeightReminderCard({required this.onUpdate});

  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('weight-update-reminder'),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFE6E9D8),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        const Icon(Icons.monitor_weight_outlined, color: _ink),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'ถึงเวลาอัปเดตน้ำหนักประจำสัปดาห์',
            style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
          ),
        ),
        TextButton(onPressed: onUpdate, child: const Text('บันทึก')),
      ],
    ),
  );
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});

  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
    decoration: BoxDecoration(
      color: _ink,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        Row(
          children: [
            _StatItem(
              key: const ValueKey('stat-total-calories'),
              value: stats.totalCalories?.toString() ?? '—',
              label: 'แคลอรีรวม',
            ),
            _StatItem(
              key: const ValueKey('stat-total-minutes'),
              value: '${stats.totalMinutes}',
              label: 'นาทีฝึก',
            ),
          ],
        ),
        const Text(
          'แคลอรีประมาณด้วย MET · คิดเฉพาะรายการที่มีน้ำหนัก',
          style: TextStyle(color: Color(0xFFD5DCD7), fontSize: 11),
        ),
      ],
    ),
  );
}

class _StatItem extends StatelessWidget {
  const _StatItem({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Color(0xFFD5DCD7), fontSize: 12),
        ),
      ],
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: _ink,
        ),
      ),
      const Spacer(),
      Text(
        trailing,
        style: const TextStyle(
          fontSize: 12,
          color: _muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _ChallengeCalendar extends StatelessWidget {
  const _ChallengeCalendar({required this.plan, required this.onTapDay});

  final WorkoutPlan plan;
  final ValueChanged<WorkoutPlanDay> onTapDay;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final tileWidth = (constraints.maxWidth - 36) / 7;
      return Wrap(
        spacing: 6,
        runSpacing: 8,
        children: plan.days.map((day) {
          final tileColor = day.isCompleted
              ? _lime
              : day.isRestDay
              ? const Color(0xFFDCE7E1)
              : day.dayNumber == plan.currentDay
              ? _ink
              : const Color(0xFFE9E8DF);
          return SizedBox(
            width: tileWidth,
            height: 50,
            child: InkWell(
              key: ValueKey('challenge-day-${day.dayNumber}'),
              borderRadius: BorderRadius.circular(8),
              onTap: day.isAvailable || day.isCompleted
                  ? () => onTapDay(day)
                  : null,
              child: Tooltip(
                message: day.isRestDay
                    ? 'วันที่ ${day.dayNumber} · วันพักฟื้น'
                    : 'วันที่ ${day.dayNumber}',
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tileColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: day.isCompleted
                        ? const Icon(Icons.check, size: 18, color: _ink)
                        : day.isRestDay
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.hotel_outlined,
                                size: 17,
                                color: day.isAvailable ? _ink : _muted,
                              ),
                              Text(
                                'พัก',
                                style: TextStyle(
                                  height: 1,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: day.isAvailable ? _ink : _muted,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            '${day.dayNumber}',
                            style: TextStyle(
                              color: day.dayNumber == plan.currentDay
                                  ? Colors.white
                                  : day.isAvailable
                                  ? _ink
                                  : const Color(0xFF9AA29C),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      );
    },
  );
}

class _WorkoutActivityCalendar extends StatelessWidget {
  const _WorkoutActivityCalendar({
    required this.workoutsByDate,
    required this.visibleMonth,
    required this.onMonthChanged,
    required this.onTapDate,
  });

  static const _monthNames = [
    'มกราคม',
    'กุมภาพันธ์',
    'มีนาคม',
    'เมษายน',
    'พฤษภาคม',
    'มิถุนายน',
    'กรกฎาคม',
    'สิงหาคม',
    'กันยายน',
    'ตุลาคม',
    'พฤศจิกายน',
    'ธันวาคม',
  ];
  static const _weekdays = ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา'];

  final Map<DateTime, List<WorkoutRecord>> workoutsByDate;
  final DateTime visibleMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final void Function(DateTime date, List<WorkoutRecord> workouts) onTapDate;

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(visibleMonth.year, visibleMonth.month);
    final daysInMonth = DateTime(
      visibleMonth.year,
      visibleMonth.month + 1,
      0,
    ).day;
    final blanks = firstOfMonth.weekday - 1;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final cells = <Widget>[
      for (var index = 0; index < blanks; index++) const SizedBox(height: 44),
      for (var dayNumber = 1; dayNumber <= daysInMonth; dayNumber++)
        _buildDayCell(dayNumber, todayDate),
    ];

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              key: const ValueKey('activity-calendar-previous-month'),
              onPressed: () => onMonthChanged(
                DateTime(visibleMonth.year, visibleMonth.month - 1),
              ),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${_monthNames[visibleMonth.month - 1]} ${visibleMonth.year}',
                key: const ValueKey('activity-calendar-month'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('activity-calendar-next-month'),
              onPressed: () => onMonthChanged(
                DateTime(visibleMonth.year, visibleMonth.month + 1),
              ),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: _weekdays
              .map(
                (weekday) => Expanded(
                  child: Center(
                    child: Text(
                      weekday,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          childAspectRatio: 1.15,
          children: cells,
        ),
      ],
    );
  }

  Widget _buildDayCell(int dayNumber, DateTime today) {
    final date = DateTime(visibleMonth.year, visibleMonth.month, dayNumber);
    final workouts = workoutsByDate[date] ?? const <WorkoutRecord>[];
    final dateKey =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final isToday =
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    return InkWell(
      key: ValueKey('activity-day-$dateKey'),
      borderRadius: BorderRadius.circular(9),
      onTap: workouts.isEmpty ? null : () => onTapDate(date, workouts),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: workouts.isNotEmpty
              ? _lime.withValues(alpha: 0.55)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: isToday ? Border.all(color: _ink, width: 1.2) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$dayNumber',
              style: TextStyle(
                color: workouts.isNotEmpty ? _ink : _muted,
                fontSize: 13,
                fontWeight: workouts.isNotEmpty || isToday
                    ? FontWeight.w800
                    : FontWeight.w500,
              ),
            ),
            if (workouts.isNotEmpty)
              Container(
                width: 4,
                height: 4,
                margin: const EdgeInsets.only(top: 2),
                decoration: const BoxDecoration(
                  color: _ink,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class WorkoutDateSummaryScreen extends StatelessWidget {
  const WorkoutDateSummaryScreen({
    super.key,
    required this.date,
    required this.workouts,
    required this.onOpenWorkout,
    required this.onEditWorkout,
    required this.onDeleteWorkout,
  });

  final DateTime date;
  final List<WorkoutRecord> workouts;
  final ValueChanged<WorkoutRecord> onOpenWorkout;
  final ValueChanged<WorkoutRecord> onEditWorkout;
  final ValueChanged<WorkoutRecord> onDeleteWorkout;

  @override
  Widget build(BuildContext context) {
    final sortedWorkouts = [...workouts]
      ..sort((left, right) => left.completedAt.compareTo(right.completedAt));
    return Scaffold(
      appBar: AppBar(title: Text('สรุปการฝึก · ${date.day}/${date.month}')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'วันที่ ${date.day}/${date.month}/${date.year}',
            style: const TextStyle(
              color: _ink,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${workouts.length} รายการฝึก',
            style: const TextStyle(color: _muted),
          ),
          const SizedBox(height: 18),
          for (final workout in sortedWorkouts)
            _WorkoutSessionCard(
              workout: workout,
              onTap: () => onOpenWorkout(workout),
              onEdit: () => onEditWorkout(workout),
              onDelete: () => onDeleteWorkout(workout),
            ),
        ],
      ),
    );
  }
}

class _WorkoutSessionCard extends StatelessWidget {
  const _WorkoutSessionCard({
    required this.workout,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final WorkoutRecord workout;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final image = _workoutCategoryImage(workout.focus);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        key: ValueKey('workout-session-${workout.id}'),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 60,
            height: 60,
            child: image == null
                ? const ColoredBox(
                    color: Color(0xFFF4F2EA),
                    child: Icon(Icons.fitness_center, color: _ink),
                  )
                : Image.asset(
                    image,
                    package: 'home_workout_frontend',
                    fit: BoxFit.cover,
                  ),
          ),
        ),
        title: Text(
          '${workoutFocusLabel(workout.focus)} '
          '(${workoutDifficultyLabel(workout.difficulty)})',
          style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${workout.durationMinutes} นาที · '
          '${workout.caloriesBurned == null ? 'ยังคำนวณแคลอรีไม่ได้' : '${workout.caloriesBurned} kcal'}',
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'จัดการรายการ',
          onSelected: (action) {
            if (action == 'edit') onEdit();
            if (action == 'delete') onDelete();
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('แก้ไข')),
            PopupMenuItem(value: 'delete', child: Text('ลบ')),
          ],
        ),
      ),
    );
  }
}

class WorkoutSummaryScreen extends StatelessWidget {
  const WorkoutSummaryScreen({
    super.key,
    required this.service,
    required this.workout,
  });

  final WorkoutViewModel service;
  final WorkoutRecord workout;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('สรุปการออกกำลังกาย')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Text(
            '${workoutFocusLabel(workout.focus)} '
            '(${workoutDifficultyLabel(workout.difficulty)}) · '
            'วันที่ ${workout.dayNumber}',
            style: const TextStyle(
              color: _ink,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'วันที่ ${(workout.startedAt ?? workout.completedAt).toLocal().day}/'
            '${(workout.startedAt ?? workout.completedAt).toLocal().month}/'
            '${(workout.startedAt ?? workout.completedAt).toLocal().year}',
            style: const TextStyle(color: _muted),
          ),
          const SizedBox(height: 4),
          Text(
            _formatWorkoutStartTime(workout.startedAt),
            key: const ValueKey('summary-start-time'),
            style: const TextStyle(color: _muted),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryMetric(
                      label: 'เวลาฝึกรวม',
                      value: '${workout.durationMinutes} นาที',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryMetric(
                      label: 'แคลอรีโดยประมาณ',
                      value: workout.caloriesBurned == null
                          ? 'ยังคำนวณไม่ได้'
                          : '${workout.caloriesBurned} kcal',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          const _SectionHeading(title: 'ท่าที่ฝึก', trailing: ''),
          const SizedBox(height: 10),
          if (workout.exerciseResults.isEmpty)
            const Text(
              'รายการนี้ไม่มีรายละเอียดรายท่า เนื่องจากบันทึกก่อนเพิ่มฟังก์ชันสรุปท่า',
              style: TextStyle(color: _muted),
            )
          else
            for (final result in workout.exerciseResults)
              _WorkoutExerciseSummaryTile(result: result),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const ValueKey('summary-home'),
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            icon: const Icon(Icons.home_outlined),
            label: const Text('กลับหน้าหลัก'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const ValueKey('summary-calendar'),
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil<void>(
                MaterialPageRoute(
                  builder: (_) => WorkoutHistoryScreen(service: service),
                ),
                (route) => route.isFirst,
              );
            },
            icon: const Icon(Icons.calendar_month_outlined),
            label: const Text('ดูปฏิทิน'),
          ),
        ],
      ),
    ),
  );
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          color: _ink,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _WorkoutExerciseSummaryTile extends StatelessWidget {
  const _WorkoutExerciseSummaryTile({required this.result});

  final WorkoutExerciseResult result;

  @override
  Widget build(BuildContext context) {
    final image = exerciseImageAssets[result.id];
    final minutes = (result.activeSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (result.activeSeconds % 60).toString().padLeft(2, '0');
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 64,
            height: 64,
            child: image == null
                ? const ColoredBox(
                    color: Color(0xFFF4F2EA),
                    child: Icon(Icons.fitness_center, color: _ink),
                  )
                : Image.asset(
                    image,
                    package: 'home_workout_frontend',
                    fit: BoxFit.cover,
                  ),
          ),
        ),
        title: Text(
          result.name,
          style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'เวลาออกแรง $minutes:$seconds',
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
      ),
    );
  }
}

String? _workoutCategoryImage(String focus) {
  for (final category in workoutCategories) {
    if (category.focus == focus) return category.image;
  }
  return switch (focus) {
    'arms' || 'chest' => 'assets/exercises/menu-arm-chest.jpg',
    'shoulder_back' => 'assets/exercises/menu-back.jpg',
    _ => null,
  };
}

String _formatWorkoutStartTime(DateTime? startedAt) {
  if (startedAt == null) return 'เวลาเริ่มไม่ระบุ';
  final localTime = startedAt.toLocal();
  final hour = localTime.hour.toString().padLeft(2, '0');
  final minute = localTime.minute.toString().padLeft(2, '0');
  return 'เวลาเริ่มฝึก $hour:$minute น.';
}

class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({
    super.key,
    required this.service,
    required this.day,
    required this.focus,
    required this.difficulty,
  });

  final WorkoutViewModel service;
  final WorkoutPlanDay day;
  final String focus;
  final String difficulty;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

enum _WorkoutCountdownPhase {
  ready,
  setRest,
  exerciseTransition;

  String get skipLabel => switch (this) {
    ready => 'ช่วงเตรียมตัว',
    setRest => 'เวลาพัก',
    exerciseTransition => 'ช่วงเปลี่ยนท่า',
  };
}

enum _WorkoutStage { warmup, main, cooldown }

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _timerTicker;
  _WorkoutStage _stage = _WorkoutStage.main;
  bool _saving = false;
  bool _allowPop = false;
  bool _workoutStarted = false;
  bool _returningFromCooldown = false;
  bool _timerRunning = false;
  Duration _elapsed = Duration.zero;
  int _exerciseIndex = 0;
  int _setIndex = 1;
  int _remainingSeconds = 0;
  int _warmupIndex = 0;
  int _cooldownIndex = 0;
  int _movementRemainingSeconds = 0;
  int _countdownRemaining = 0;
  int _activeExerciseSeconds = 0;
  _WorkoutCountdownPhase? _countdownPhase;
  late final List<Duration> _exerciseDurations;
  late final DateTime _sessionStartedAt;
  WorkoutRecord? _completedWorkout;

  Exercise get _exercise => widget.day.exercises[_exerciseIndex];

  GuidedMovement get _warmupMovement => warmupMovements[_warmupIndex];

  GuidedMovement get _cooldownMovement => cooldownMovements[_cooldownIndex];

  int get _setCount => _exercise.sets < 1 ? 1 : _exercise.sets;

  bool get _isTimedExercise =>
      widget.day.exercises.isNotEmpty && _exercise.unit == 'seconds';

  bool get _isLastExercise =>
      widget.day.exercises.isEmpty ||
      _exerciseIndex == widget.day.exercises.length - 1;

  @override
  void initState() {
    super.initState();
    _sessionStartedAt = DateTime.now();
    _exerciseDurations = List.filled(
      widget.day.exercises.length,
      Duration.zero,
    );
    _remainingSeconds = _initialRemainingSeconds;
    if (!widget.day.isCompleted && !widget.day.isRestDay) {
      _timerRunning = true;
      if (widget.day.exercises.isNotEmpty) {
        _stage = _WorkoutStage.warmup;
        _movementRemainingSeconds = _warmupMovement.durationSeconds;
      }
    }
    _timerTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted ||
          !_timerRunning ||
          widget.day.isCompleted ||
          widget.day.isRestDay) {
        return;
      }
      var finishCooldown = false;
      setState(() {
        if (_countdownPhase != null) {
          if (_stage == _WorkoutStage.main && _workoutStarted) {
            _elapsed = _stopwatch.elapsed;
          }
          if (_countdownRemaining > 1) {
            _countdownRemaining--;
          } else {
            _countdownRemaining = 0;
            _completeCountdown();
          }
        } else if (_stage == _WorkoutStage.warmup) {
          if (_movementRemainingSeconds > 1) {
            _movementRemainingSeconds--;
          } else if (_warmupIndex < warmupMovements.length - 1) {
            _startCountdown(_WorkoutCountdownPhase.exerciseTransition);
          } else {
            _stage = _WorkoutStage.main;
            _startCountdown(_WorkoutCountdownPhase.ready);
          }
        } else if (_stage == _WorkoutStage.cooldown) {
          if (_movementRemainingSeconds > 1) {
            _movementRemainingSeconds--;
          } else if (_cooldownIndex < cooldownMovements.length - 1) {
            _startCountdown(_WorkoutCountdownPhase.exerciseTransition);
          } else {
            finishCooldown = true;
          }
        } else {
          _elapsed = _stopwatch.elapsed;
          _activeExerciseSeconds++;
          if (_isTimedExercise && _remainingSeconds > 0) {
            _remainingSeconds--;
            if (_remainingSeconds == 0) _stopExerciseSegment();
          }
        }
      });
      if (finishCooldown) _finishCooldown();
    });
  }

  int get _initialRemainingSeconds =>
      widget.day.exercises.isNotEmpty &&
          widget.day.exercises[_exerciseIndex].unit == 'seconds'
      ? widget.day.exercises[_exerciseIndex].durationSeconds
      : 0;

  @override
  void dispose() {
    _timerTicker?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  void _toggleTimer() {
    if (widget.day.isCompleted || widget.day.isRestDay) return;
    setState(() {
      if (_timerRunning) {
        _stopwatch.stop();
      } else if (_stage == _WorkoutStage.main && _workoutStarted) {
        _stopwatch.start();
      }
      _timerRunning = !_timerRunning;
    });
  }

  void _startCountdown(_WorkoutCountdownPhase phase) {
    if (_stage == _WorkoutStage.main &&
        (phase == _WorkoutCountdownPhase.setRest ||
            phase == _WorkoutCountdownPhase.exerciseTransition)) {
      _stopExerciseSegment();
    }
    _countdownPhase = phase;
    _countdownRemaining = switch (phase) {
      _WorkoutCountdownPhase.ready => _readyCountdownSeconds,
      _WorkoutCountdownPhase.exerciseTransition => switch (_stage) {
        _WorkoutStage.warmup => _warmupTransitionSeconds,
        _WorkoutStage.main => _exerciseTransitionSeconds,
        _WorkoutStage.cooldown => _cooldownTransitionSeconds,
      },
      _WorkoutCountdownPhase.setRest => _setRestSeconds,
    };
  }

  void _stopExerciseSegment() {
    if (_exerciseIndex < _exerciseDurations.length) {
      _exerciseDurations[_exerciseIndex] += Duration(
        seconds: _activeExerciseSeconds,
      );
      _activeExerciseSeconds = 0;
    }
  }

  void _completeCountdown() {
    final phase = _countdownPhase;
    _countdownPhase = null;
    switch (phase) {
      case _WorkoutCountdownPhase.ready:
        _workoutStarted = true;
        if (_timerRunning) _stopwatch.start();
      case _WorkoutCountdownPhase.setRest:
        _setIndex++;
        _remainingSeconds = _initialRemainingSeconds;
      case _WorkoutCountdownPhase.exerciseTransition:
        if (_stage == _WorkoutStage.warmup) {
          _warmupIndex++;
          _movementRemainingSeconds = _warmupMovement.durationSeconds;
        } else if (_stage == _WorkoutStage.cooldown) {
          _cooldownIndex++;
          _movementRemainingSeconds = _cooldownMovement.durationSeconds;
        } else {
          _exerciseIndex++;
          _setIndex = 1;
          _remainingSeconds = _initialRemainingSeconds;
        }
      case null:
        break;
    }
  }

  void _skipCountdown() {
    if (_countdownPhase == null) return;
    setState(() {
      _countdownRemaining = 0;
      _completeCountdown();
    });
  }

  void _skipWarmup() {
    if (_stage != _WorkoutStage.warmup) return;
    setState(() {
      _stage = _WorkoutStage.main;
      _movementRemainingSeconds = 0;
      _startCountdown(_WorkoutCountdownPhase.ready);
    });
  }

  void _advanceExercise() {
    if (widget.day.isRestDay) {
      Navigator.of(context).pop();
      return;
    }
    if (_stage != _WorkoutStage.main) return;
    if (widget.day.exercises.isEmpty) return;
    if (widget.day.isCompleted) {
      if (_isLastExercise) {
        Navigator.of(context).pop();
      } else {
        setState(() {
          _exerciseIndex++;
          _setIndex = 1;
          _remainingSeconds = _initialRemainingSeconds;
        });
      }
      return;
    }
    if (_countdownPhase != null ||
        (_isTimedExercise && _remainingSeconds > 0)) {
      return;
    }
    setState(() {
      if (_setIndex < _setCount) {
        _startCountdown(_WorkoutCountdownPhase.setRest);
      } else if (!_isLastExercise) {
        _startCountdown(_WorkoutCountdownPhase.exerciseTransition);
      }
    });
    if (_setIndex >= _setCount && _isLastExercise) _finishWorkout();
  }

  Future<void> _confirmExit() async {
    if (_saving || _stage == _WorkoutStage.cooldown) return;
    final wasRunning = _timerRunning;
    if (wasRunning) {
      setState(() {
        _timerRunning = false;
        _stopwatch.stop();
      });
    }
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ออกจากการฝึก?'),
        content: const Text('ความคืบหน้าที่ยังไม่บันทึกจะหายไป'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('ฝึกต่อ'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('ออกจากการฝึก'),
          ),
        ],
      ),
    );
    if (shouldExit == true && mounted) {
      setState(() => _allowPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    } else if (mounted && wasRunning) {
      setState(() {
        _timerRunning = true;
        if (_stage == _WorkoutStage.main && _workoutStarted) {
          _stopwatch.start();
        }
      });
    }
  }

  void _skipCooldown() => _finishCooldown();

  void _finishCooldown() {
    if (_returningFromCooldown || !mounted) return;
    _returningFromCooldown = true;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(_completedWorkout);
    });
  }

  Future<void> _finishWorkout() async {
    if (_saving) return;
    final wasRunning = _timerRunning;
    setState(() {
      _saving = true;
      _timerRunning = false;
    });
    _stopwatch.stop();
    _stopExerciseSegment();
    final minutes = (_stopwatch.elapsed.inSeconds / 60)
        .ceil()
        .clamp(1, 300)
        .toInt();
    try {
      final workout = await widget.service.createWorkout(
        focus: widget.focus,
        difficulty: widget.difficulty,
        dayNumber: widget.day.dayNumber,
        durationMinutes: minutes,
        exerciseResults: [
          for (var index = 0; index < widget.day.exercises.length; index++)
            WorkoutExerciseResult(
              id: widget.day.exercises[index].id,
              name: widget.day.exercises[index].name,
              activeSeconds: _exerciseDurations[index].inSeconds,
            ),
        ],
        startedAt: _sessionStartedAt,
      );
      if (mounted) {
        setState(() {
          _completedWorkout = workout;
          _saving = false;
          _stage = _WorkoutStage.cooldown;
          _cooldownIndex = 0;
          _movementRemainingSeconds = _cooldownMovement.durationSeconds;
          _timerRunning = true;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _timerRunning = wasRunning;
        if (wasRunning) {
          _stopwatch.start();
        }
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('บันทึกการฝึกไม่สำเร็จ: $error')));
    }
  }

  Widget _buildMovementScreen({
    required String section,
    required GuidedMovement movement,
    required int index,
    required int total,
  }) => ListView(
    key: ValueKey('$section-stage'),
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
    children: [
      Text(
        '$section · ${index + 1}/$total',
        style: const TextStyle(color: _muted, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      Text(
        movement.title,
        style: const TextStyle(
          color: _ink,
          fontSize: 26,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 16),
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(
          color: const Color(0xFFF4F2EA),
          child: Image.asset(
            movement.image,
            package: 'home_workout_frontend',
            height: 260,
            fit: BoxFit.contain,
          ),
        ),
      ),
      const SizedBox(height: 14),
      Text(movement.instruction, style: const TextStyle(color: _muted)),
      const SizedBox(height: 18),
      _RoutineTimer(
        remainingSeconds: _movementRemainingSeconds,
        isRunning: _timerRunning,
        onToggle: _toggleTimer,
      ),
    ],
  );

  Widget _buildCountdownOnly() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const ValueKey('workout-countdown'),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Text(
            '$_countdownRemaining',
            style: const TextStyle(
              color: _ink,
              fontFeatures: [FontFeature.tabularFigures()],
              fontSize: 88,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        TextButton.icon(
          key: const ValueKey('toggle-workout-timer'),
          onPressed: _toggleTimer,
          icon: Icon(_timerRunning ? Icons.pause : Icons.play_arrow),
          label: Text(_timerRunning ? 'พักชั่วคราว' : 'เล่นต่อ'),
        ),
      ],
    ),
  );

  Widget _buildMainWorkoutScreen() {
    final exerciseCount = widget.day.exercises.length;
    if (exerciseCount == 0) {
      return const Center(child: Text('วันนี้ยังไม่มีท่าฝึก'));
    }
    final estimate = _estimateWorkoutTime(widget.day.exercises);
    return ListView(
      key: const ValueKey('exercise-detail-list'),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        Text(
          widget.day.title,
          style: const TextStyle(
            color: _ink,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${widget.difficulty.toUpperCase()} · ${estimate.summary}',
          style: const TextStyle(color: _muted),
        ),
        const SizedBox(height: 18),
        _ExerciseProgress(
          current: _exerciseIndex + 1,
          total: exerciseCount,
          currentSet: _setIndex,
          totalSets: _setCount,
        ),
        const SizedBox(height: 16),
        if (!widget.day.isCompleted && !widget.day.isRestDay) ...[
          _WorkoutTimer(
            elapsed: _elapsed,
            isRunning: _timerRunning,
            onToggle: _toggleTimer,
          ),
          const SizedBox(height: 12),
        ],
        if (_isTimedExercise &&
            !widget.day.isCompleted &&
            !widget.day.isRestDay)
          _ExerciseCountdown(remainingSeconds: _remainingSeconds)
        else
          _ExerciseInstruction(
            exercise: _exercise,
            isCompleted: widget.day.isCompleted,
          ),
        const SizedBox(height: 12),
        _ExerciseCard(exercise: _exercise, number: _exerciseIndex + 1),
        if (widget.day.isRestDay)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'วันนี้เป็นวันพักฟื้น ไม่ต้องบันทึกการฝึก',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF658344),
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else if (widget.day.isCompleted)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'วันนี้ฝึกสำเร็จแล้ว · โหมดดูท่าฝึก',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF658344),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActionButton() {
    final Key key;
    final VoidCallback? onPressed;
    final IconData icon;
    final String label;
    if (_stage == _WorkoutStage.warmup) {
      key = const ValueKey('skip-warmup');
      onPressed = _skipWarmup;
      icon = Icons.skip_next;
      label = 'ข้ามวอร์มอัพ';
    } else if (_stage == _WorkoutStage.cooldown) {
      key = const ValueKey('skip-cooldown');
      onPressed = _skipCooldown;
      icon = Icons.skip_next;
      label = 'ข้ามคูลดาวน์';
    } else if (_countdownPhase != null) {
      key = const ValueKey('skip-workout-countdown');
      onPressed = _skipCountdown;
      icon = Icons.skip_next;
      label = 'ข้าม${_countdownPhase!.skipLabel}';
    } else {
      key = ValueKey(
        widget.day.isRestDay
            ? 'rest-day-return'
            : _isLastExercise
            ? 'finish-workout'
            : 'exercise-next',
      );
      onPressed =
          _saving ||
              widget.day.exercises.isEmpty ||
              (!widget.day.isCompleted &&
                  !widget.day.isRestDay &&
                  _isTimedExercise &&
                  _remainingSeconds > 0)
          ? null
          : _advanceExercise;
      icon = _saving
          ? Icons.hourglass_top
          : widget.day.isRestDay
          ? Icons.arrow_back
          : widget.day.isCompleted && _isLastExercise
          ? Icons.close
          : _isLastExercise
          ? Icons.check_circle_outline
          : Icons.arrow_forward;
      label = widget.day.isCompleted
          ? _isLastExercise
                ? 'กลับหน้าหลัก'
                : 'ดูท่าถัดไป'
          : widget.day.isRestDay
          ? 'กลับปฏิทิน'
          : _saving
          ? 'กำลังบันทึก...'
          : _isTimedExercise && _remainingSeconds > 0
          ? 'กำลังฝึก · $_remainingSeconds วินาที'
          : _setIndex < _setCount
          ? 'เสร็จสิ้นเซ็ต · พัก $_setRestSeconds วินาที'
          : !_isLastExercise
          ? 'เสร็จสิ้นท่านี้ · เปลี่ยนท่า'
          : 'เสร็จสิ้นและบันทึก';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          key: key,
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: _ink,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          icon: _saving && _stage == _WorkoutStage.main
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(icon),
          label: Text(label),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final exerciseCount = widget.day.exercises.length;
    final body = _countdownPhase != null
        ? _buildCountdownOnly()
        : switch (_stage) {
            _WorkoutStage.warmup => _buildMovementScreen(
              section: 'วอร์มอัพ',
              movement: _warmupMovement,
              index: _warmupIndex,
              total: warmupMovements.length,
            ),
            _WorkoutStage.main => _buildMainWorkoutScreen(),
            _WorkoutStage.cooldown => _buildMovementScreen(
              section: 'ผ่อนคลายกล้ามเนื้อ',
              movement: _cooldownMovement,
              index: _cooldownIndex,
              total: cooldownMovements.length,
            ),
          };
    return PopScope(
      canPop:
          _allowPop ||
          widget.day.isCompleted ||
          widget.day.isRestDay ||
          exerciseCount == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _allowPop) return;
        if (_stage == _WorkoutStage.cooldown) {
          _finishCooldown();
        } else if (!widget.day.isCompleted && !widget.day.isRestDay) {
          unawaited(_confirmExit());
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text('วันที่ ${widget.day.dayNumber}')),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(child: body),
              _buildActionButton(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseProgress extends StatelessWidget {
  const _ExerciseProgress({
    required this.current,
    required this.total,
    required this.currentSet,
    required this.totalSets,
  });

  final int current;
  final int total;
  final int currentSet;
  final int totalSets;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const Expanded(
            child: Text(
              'ความคืบหน้าการฝึก',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            'ท่า $current/$total · เซ็ต $currentSet/$totalSets',
            style: const TextStyle(color: _muted, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      const SizedBox(height: 7),
      LinearProgressIndicator(
        value: current / total,
        minHeight: 6,
        borderRadius: BorderRadius.circular(5),
        color: _orange,
        backgroundColor: const Color(0xFFE2E4DB),
      ),
    ],
  );
}

class _RoutineTimer extends StatelessWidget {
  const _RoutineTimer({
    required this.remainingSeconds,
    required this.isRunning,
    required this.onToggle,
  });

  final int remainingSeconds;
  final bool isRunning;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final minutes = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (remainingSeconds % 60).toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE6E9D8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: _ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$minutes:$seconds',
              style: const TextStyle(
                color: _ink,
                fontFeatures: [FontFeature.tabularFigures()],
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('toggle-routine-timer'),
            tooltip: isRunning ? 'พักช่วงนี้' : 'เล่นต่อ',
            onPressed: onToggle,
            icon: Icon(
              isRunning
                  ? Icons.pause_circle_outline
                  : Icons.play_circle_outline,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseInstruction extends StatelessWidget {
  const _ExerciseInstruction({
    required this.exercise,
    required this.isCompleted,
  });

  final Exercise exercise;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFFE6E9D8),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        const Icon(Icons.repeat, color: _ink),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            isCompleted
                ? 'เป้าหมาย: ${exercise.prescription}'
                : 'ทำตามจำนวนที่กำหนด: ${exercise.prescription}',
            style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _ExerciseCountdown extends StatelessWidget {
  const _ExerciseCountdown({required this.remainingSeconds});

  final int remainingSeconds;

  @override
  Widget build(BuildContext context) {
    final minutes = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (remainingSeconds % 60).toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFFE6E9D8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: _ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              remainingSeconds > 0 ? 'ค้างท่าไว้ตามเวลา' : 'ครบเวลาแล้ว',
              style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            '$minutes:$seconds',
            style: const TextStyle(
              color: _ink,
              fontFeatures: [FontFeature.tabularFigures()],
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class WorkoutHistoryScreen extends StatefulWidget {
  const WorkoutHistoryScreen({
    super.key,
    required this.service,
    this.initialFocus,
    this.initialDifficulty,
  });

  final WorkoutViewModel service;
  final String? initialFocus;
  final String? initialDifficulty;

  @override
  State<WorkoutHistoryScreen> createState() => _WorkoutHistoryScreenState();
}

class _WorkoutHistoryScreenState extends State<WorkoutHistoryScreen> {
  String? _focus;
  String? _difficulty;
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  late Future<_WorkoutHistoryData> _historyTask;
  int _historyGeneration = 0;

  @override
  void initState() {
    super.initState();
    _focus = widget.initialFocus;
    _difficulty = widget.initialDifficulty;
    _historyTask = _loadHistory();
  }

  Future<_WorkoutHistoryData> _loadHistory() async {
    final workouts = await widget.service.fetchWorkouts();
    final focus = _focus ?? (workouts.isEmpty ? 'abs' : workouts.first.focus);
    final difficulty =
        _difficulty ??
        (workouts.isEmpty ? 'beginner' : workouts.first.difficulty);
    final plan = await widget.service.fetchPlan(
      focus: focus,
      difficulty: difficulty,
    );
    _focus = focus;
    _difficulty = difficulty;
    return _WorkoutHistoryData(
      workouts: workouts,
      plan: plan,
      focus: focus,
      difficulty: difficulty,
    );
  }

  void _retry() => setState(() {
    _historyTask = _loadHistory();
    _historyGeneration++;
  });

  Future<void> _openDay(_WorkoutHistoryData data, WorkoutPlanDay day) async {
    if (day.isRestDay || (!day.isAvailable && !day.isCompleted)) return;
    final completedWorkout = await Navigator.of(context).push<WorkoutRecord>(
      MaterialPageRoute(
        builder: (_) => ExerciseDetailScreen(
          service: widget.service,
          day: day,
          focus: data.focus,
          difficulty: data.difficulty,
        ),
      ),
    );
    if (completedWorkout != null && mounted) {
      _retry();
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => WorkoutSummaryScreen(
            service: widget.service,
            workout: completedWorkout,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('การฝึกล่าสุดและปฏิทิน')),
    body: SafeArea(
      child: FutureBuilder<_WorkoutHistoryData>(
        key: ValueKey(_historyGeneration),
        future: _historyTask,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ConnectionError(error: snapshot.error!, onRetry: _retry);
          }
          final data = snapshot.data!;
          final groupedWorkouts = <DateTime, List<WorkoutRecord>>{};
          for (final workout in data.workouts) {
            final localDate = (workout.startedAt ?? workout.completedAt)
                .toLocal();
            final date = DateTime(
              localDate.year,
              localDate.month,
              localDate.day,
            );
            groupedWorkouts.putIfAbsent(date, () => []).add(workout);
          }
          WorkoutPlanDay? nextWorkoutDay;
          for (final day in data.plan.days) {
            if (day.isAvailable && !day.isCompleted && !day.isRestDay) {
              nextWorkoutDay = day;
              break;
            }
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const _SectionHeading(title: 'ปฏิทินการฝึก', trailing: ''),
              const SizedBox(height: 12),
              _WorkoutActivityCalendar(
                workoutsByDate: groupedWorkouts,
                visibleMonth: _visibleMonth,
                onMonthChanged: (month) => setState(() {
                  _visibleMonth = month;
                }),
                onTapDate: (date, workouts) async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => WorkoutDateSummaryScreen(
                        date: date,
                        workouts: workouts,
                        onOpenWorkout: (workout) {
                          Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => WorkoutSummaryScreen(
                                service: widget.service,
                                workout: workout,
                              ),
                            ),
                          );
                        },
                        onEditWorkout: _edit,
                        onDeleteWorkout: _delete,
                      ),
                    ),
                  );
                  if (mounted) _retry();
                },
              ),
              const SizedBox(height: 26),
              const _SectionHeading(
                title: 'แผนฝึก 4 สัปดาห์',
                trailing: '28 วัน',
              ),
              const SizedBox(height: 12),
              Text(
                '${data.plan.focusLabel} · ${data.plan.difficultyLabel} · '
                'วันที่ ${data.plan.currentDay} / 28',
                style: const TextStyle(
                  color: _muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              _ChallengeCalendar(
                plan: data.plan,
                onTapDay: (day) => _openDay(data, day),
              ),
              const SizedBox(height: 12),
              if (nextWorkoutDay case final availableDay?)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('continue-latest-workout'),
                    onPressed: () => _openDay(data, availableDay),
                    icon: const Icon(Icons.play_arrow),
                    label: Text('ฝึกต่อ · วันที่ ${availableDay.dayNumber}'),
                  ),
                )
              else
                const Text(
                  'ยังไม่มีวันที่พร้อมฝึกในแผนนี้ ลองเลือกแผนอื่นหรือกลับมาใหม่วันถัดไป',
                  style: TextStyle(color: _muted),
                ),
            ],
          );
        },
      ),
    ),
  );

  Future<void> _edit(WorkoutRecord workout) async {
    final durationMinutes = await showDialog<int>(
      context: context,
      builder: (_) => _EditWorkoutDurationDialog(
        initialDurationMinutes: workout.durationMinutes,
      ),
    );
    if (durationMinutes == null) return;

    try {
      await widget.service.updateWorkout(
        id: workout.id,
        durationMinutes: durationMinutes,
      );
      if (!mounted) return;
      _retry();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('อัปเดตประวัติการฝึกแล้ว')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('แก้ไขไม่สำเร็จ: $error')));
      }
    }
  }

  Future<void> _delete(WorkoutRecord workout) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ลบประวัติการฝึก?'),
        content: Text('ต้องการลบ “${workout.title}” หรือไม่'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.service.deleteWorkout(id: workout.id);
      if (!mounted) return;
      _retry();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('ลบประวัติการฝึกแล้ว')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('ลบไม่สำเร็จ: $error')));
      }
    }
  }
}

class _WorkoutHistoryData {
  const _WorkoutHistoryData({
    required this.workouts,
    required this.plan,
    required this.focus,
    required this.difficulty,
  });

  final List<WorkoutRecord> workouts;
  final WorkoutPlan plan;
  final String focus;
  final String difficulty;
}

class _EditWorkoutDurationDialog extends StatefulWidget {
  const _EditWorkoutDurationDialog({required this.initialDurationMinutes});

  final int initialDurationMinutes;

  @override
  State<_EditWorkoutDurationDialog> createState() =>
      _EditWorkoutDurationDialogState();
}

class _EditWorkoutDurationDialogState
    extends State<_EditWorkoutDurationDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialDurationMinutes.toString(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('แก้ไขเวลาออกกำลังกาย'),
    content: Form(
      key: _formKey,
      child: TextFormField(
        controller: _controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'เวลา (นาที)',
          border: OutlineInputBorder(),
        ),
        validator: (value) {
          final minutes = int.tryParse(value?.trim() ?? '');
          if (minutes == null || minutes < 1 || minutes > 300) {
            return 'กรอกเวลาระหว่าง 1–300 นาที';
          }
          return null;
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('ยกเลิก'),
      ),
      FilledButton(
        onPressed: () {
          if (_formKey.currentState!.validate()) {
            Navigator.pop(context, int.parse(_controller.text.trim()));
          }
        },
        child: const Text('บันทึก'),
      ),
    ],
  );
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.service});

  final WorkoutViewModel service;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<UserProfile> _profileTask;

  @override
  void initState() {
    super.initState();
    _profileTask = widget.service.fetchProfile();
  }

  void _retry() => setState(() => _profileTask = widget.service.fetchProfile());

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('โปรไฟล์')),
    body: SafeArea(
      child: FutureBuilder<UserProfile>(
        future: _profileTask,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ConnectionError(error: snapshot.error!, onRetry: _retry);
          }
          return _ProfileForm(
            key: ValueKey(snapshot.data!.email),
            profile: snapshot.data!,
            service: widget.service,
          );
        },
      ),
    ),
  );
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({super.key, required this.profile, required this.service});

  final UserProfile profile;
  final WorkoutViewModel service;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ageController;
  late final TextEditingController _weightController;
  late final TextEditingController _heightController;
  String? _gender;
  bool _saving = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _gender = widget.profile.gender;
    _ageController = TextEditingController(
      text: widget.profile.age?.toString() ?? '',
    );
    _weightController = TextEditingController(
      text: _formatNumber(widget.profile.weightKg),
    );
    _heightController = TextEditingController(
      text: _formatNumber(widget.profile.heightCm),
    );
  }

  @override
  void dispose() {
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  String _formatNumber(double? value) => value == null
      ? ''
      : value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1);

  String? _validateNumber(
    String? value, {
    required String label,
    required double minimum,
    required double maximum,
  }) {
    if (value == null || value.trim().isEmpty) return null;
    final number = double.tryParse(value.trim());
    if (number == null || !number.isFinite) return 'กรุณากรอก$labelเป็นตัวเลข';
    if (number < minimum || number > maximum) {
      return 'กรุณากรอก$labelระหว่าง $minimum–$maximum';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _saved = false;
    });
    try {
      await widget.service.updateProfile(
        gender: _gender,
        age: _ageController.text.trim().isEmpty
            ? null
            : int.parse(_ageController.text.trim()),
        weightKg: _weightController.text.trim().isEmpty
            ? null
            : double.parse(_weightController.text.trim()),
        heightCm: _heightController.text.trim().isEmpty
            ? null
            : double.parse(_heightController.text.trim()),
      );
      if (mounted) {
        setState(() => _saved = true);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('บันทึกโปรไฟล์ไม่สำเร็จ: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 28,
                backgroundColor: Color(0xFF34483B),
                child: Icon(Icons.person, color: _lime, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ข้อมูลส่วนตัว',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.profile.email,
                      style: const TextStyle(color: Color(0xFFD5DCD7)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        DropdownButtonFormField<String>(
          key: const ValueKey('profile-gender'),
          initialValue: _gender,
          decoration: const InputDecoration(
            labelText: 'เพศ',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.wc_outlined),
          ),
          items: const [
            DropdownMenuItem(value: 'male', child: Text('ชาย')),
            DropdownMenuItem(value: 'female', child: Text('หญิง')),
            DropdownMenuItem(value: 'other', child: Text('อื่น ๆ')),
            DropdownMenuItem(
              value: 'prefer_not_to_say',
              child: Text('ไม่ประสงค์ระบุ'),
            ),
          ],
          onChanged: _saving
              ? null
              : (value) => setState(() {
                  _gender = value;
                  _saved = false;
                }),
        ),
        const SizedBox(height: 16),
        TextFormField(
          key: const ValueKey('profile-age'),
          controller: _ageController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'อายุ',
            suffixText: 'ปี',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.cake_outlined),
          ),
          onChanged: (_) => setState(() => _saved = false),
          validator: (value) {
            if (value == null || value.trim().isEmpty) return null;
            final age = int.tryParse(value.trim());
            if (age == null) return 'กรุณากรอกอายุเป็นจำนวนเต็ม';
            if (age < 1 || age > 120) return 'กรุณากรอกอายุระหว่าง 1–120';
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          key: const ValueKey('profile-weight'),
          controller: _weightController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'น้ำหนัก',
            suffixText: 'กก.',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.monitor_weight_outlined),
          ),
          onChanged: (_) => setState(() => _saved = false),
          validator: (value) => _validateNumber(
            value,
            label: 'น้ำหนัก',
            minimum: 1,
            maximum: 500,
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          key: const ValueKey('profile-height'),
          controller: _heightController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'ส่วนสูง',
            suffixText: 'ซม.',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.height),
          ),
          onChanged: (_) => setState(() => _saved = false),
          validator: (value) => _validateNumber(
            value,
            label: 'ส่วนสูง',
            minimum: 30,
            maximum: 300,
          ),
        ),
        const SizedBox(height: 24),
        if (_saved) ...[
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, color: Color(0xFF658344), size: 18),
              SizedBox(width: 7),
              Text(
                'บันทึกโปรไฟล์เรียบร้อยแล้ว',
                style: TextStyle(
                  color: Color(0xFF658344),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          key: const ValueKey('save-profile'),
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: _ink,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save_outlined),
          label: Text(_saving ? 'กำลังบันทึก...' : 'บันทึกข้อมูล'),
        ),
      ],
    ),
  );
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise, required this.number});

  final Exercise exercise;
  final int number;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFE6E9D8),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$number',
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    exercise.prescription,
                    style: const TextStyle(color: _muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ExerciseMedia(
          exerciseId: exercise.id,
          motion: guide.motion,
          label: 'ภาพสาธิต ${exercise.name}',
        ),
        const SizedBox(height: 14),
        const Text(
          'วิธีทำ',
          style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        ...guide.steps.indexed.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Text(
              '${entry.$1 + 1}. ${entry.$2}',
              style: const TextStyle(color: _ink, height: 1.35),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.only(top: 7),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F2EA),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, size: 17, color: _orange),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  guide.tip,
                  style: const TextStyle(color: _ink, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  ExerciseGuide get guide => guideForExercise(exercise.id);
}

class _WorkoutTimer extends StatelessWidget {
  const _WorkoutTimer({
    required this.elapsed,
    required this.isRunning,
    required this.onToggle,
  });

  final Duration elapsed;
  final bool isRunning;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final minutes = elapsed.inMinutes.toString().padLeft(2, '0');
    final seconds = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE6E9D8),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: _ink),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'เวลาฝึกของวันนี้',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            '$minutes:$seconds',
            style: const TextStyle(
              color: _ink,
              fontFeatures: [FontFeature.tabularFigures()],
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          IconButton(
            tooltip: isRunning ? 'หยุดเวลา' : 'เริ่มเวลา',
            onPressed: onToggle,
            icon: Icon(
              isRunning
                  ? Icons.pause_circle_outline
                  : Icons.play_circle_outline,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectionError extends StatelessWidget {
  const _ConnectionError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 42, color: _orange),
          const SizedBox(height: 14),
          const Text(
            'ยังเชื่อมต่อ backend ไม่ได้',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'ตรวจข้อความผิดพลาดด้านล่าง แล้วลองอีกครั้ง',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          SelectableText(
            error.toString(),
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('ลองใหม่'),
          ),
        ],
      ),
    ),
  );
}
