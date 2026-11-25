import 'package:flutter/material.dart';
import 'package:great_quran/core/helpers/extensions.dart';
import 'package:great_quran/core/theme/dimensions.dart';
import 'package:great_quran/core/widgets/custom_app_bar.dart';
import 'package:great_quran/core/widgets/error_widget.dart';
import 'package:great_quran/core/widgets/loading_widget.dart';
import 'package:great_quran/feature/habits/logic/models/habit_item.dart';
import 'package:great_quran/feature/habits/logic/providers/habits_provider.dart';
import 'package:great_quran/feature/habits/view/widgets/add_custom_habit_sheet.dart';
import 'package:great_quran/feature/habits/view/widgets/habit_progress_card.dart';
import 'package:great_quran/feature/habits/view/widgets/habit_tile_widget.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(DailyHabitsNotifier.provider);
    final primary = context.colorScheme.primary;

    return Scaffold(
      appBar: const CustomAppBar(
        title: "سجل الورد والعبادات اليومية",
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => AddCustomHabitSheet.show(context),
        backgroundColor: primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          "إضافة عبادة",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 3,
      ),
      body: state.when(
        data: (habitsState) {
          final habitsByCategory = <HabitCategory, List<HabitItem>>{};
          for (final habit in habitsState.habits) {
            habitsByCategory.putIfAbsent(habit.category, () => []).add(habit);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HabitProgressCardWidget(state: habitsState),
                ...HabitCategory.values.map((category) {
                  final list = habitsByCategory[category] ?? [];
                  if (list.isEmpty) return const SizedBox.shrink();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HabitCategoryHeaderWidget(title: category.title),
                      ...list.map((habit) {
                        return HabitTileWidget(
                          habit: habit,
                          onToggle: () {
                            ref
                                .read(DailyHabitsNotifier.provider.notifier)
                                .toggleHabit(habit.id);
                          },
                          onDelete: habit.isCustom
                              ? () => _confirmDelete(context, ref, habit)
                              : null,
                        );
                      }),
                      const SizedBox(height: D.sizeSmall),
                    ],
                  );
                }),
              ],
            ),
          );
        },
        loading: () => const LoadingWidget(),
        error: (err, stack) => CustomErrorWidget(
          errorMsg: err.toString(),
          onRefresh: () {
            ref.read(DailyHabitsNotifier.provider.notifier).fetchHabits();
          },
        ),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    HabitItem habit,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(D.sizeLarge),
        ),
        title: const Text(
          "حذف العبادة",
          textAlign: TextAlign.right,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          "هل تريد حذف «${habit.title}» من قائمة عباداتك؟",
          textAlign: TextAlign.right,
        ),
        actionsAlignment: MainAxisAlignment.start,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("إلغاء"),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref
                  .read(DailyHabitsNotifier.provider.notifier)
                  .deleteCustomHabit(habit.id);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("حذف"),
          ),
        ],
      ),
    );
  }
}

class HabitCategoryHeaderWidget extends StatelessWidget {
  final String title;

  const HabitCategoryHeaderWidget({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final primary = context.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: D.sizeLarge,
        vertical: 8.0,
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: primary,
            ),
          ),
        ],
      ),
    );
  }
}
