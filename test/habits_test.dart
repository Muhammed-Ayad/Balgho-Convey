import 'package:flutter_test/flutter_test.dart';
import 'package:great_quran/feature/habits/logic/models/habit_item.dart';
import 'package:great_quran/feature/habits/logic/repo/habits_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('HabitsRepository tests', () {
    test('Initializes with default daily habits', () async {
      final repo = HabitsRepository();
      final state = await repo.getDailyHabits();

      expect(state.habits.isNotEmpty, true);
      expect(state.completedCount, 0);
      expect(state.progress, 0.0);
    });

    test('Toggling habit updates status and completion count', () async {
      final repo = HabitsRepository();
      final initial = await repo.getDailyHabits();
      final targetId = initial.habits.first.id;

      await repo.toggleHabit(targetId);
      final updated = await repo.getDailyHabits();

      expect(updated.completedCount, 1);
      final item = updated.habits.firstWhere((h) => h.id == targetId);
      expect(item.isCompleted, true);

      await repo.toggleHabit(targetId);
      final toggledBack = await repo.getDailyHabits();
      expect(toggledBack.completedCount, 0);
    });

    test('addCustomHabit persists new habit and appears in getDailyHabits',
        () async {
      final repo = HabitsRepository();

      const custom = HabitItem(
        id: 'custom_test_1',
        title: 'صدقة يومية',
        description: 'التصدق بأي شيء يومياً',
        category: HabitCategory.custom,
        isCustom: true,
      );

      await repo.addCustomHabit(custom);
      final state = await repo.getDailyHabits();

      expect(state.habits.any((h) => h.id == 'custom_test_1'), isTrue);
      final added = state.habits.firstWhere((h) => h.id == 'custom_test_1');
      expect(added.title, 'صدقة يومية');
      expect(added.isCustom, isTrue);
      expect(added.category, HabitCategory.custom);
    });

    test('deleteCustomHabit removes habit permanently', () async {
      final repo = HabitsRepository();

      const custom = HabitItem(
        id: 'custom_test_delete',
        title: 'عبادة مؤقتة',
        description: '',
        category: HabitCategory.custom,
        isCustom: true,
      );

      await repo.addCustomHabit(custom);
      var state = await repo.getDailyHabits();
      expect(state.habits.any((h) => h.id == 'custom_test_delete'), isTrue);

      await repo.deleteCustomHabit('custom_test_delete');
      state = await repo.getDailyHabits();
      expect(state.habits.any((h) => h.id == 'custom_test_delete'), isFalse);
    });

    test('custom habits are not removed on new day load', () async {
      final repo = HabitsRepository();

      const custom = HabitItem(
        id: 'custom_persistent',
        title: 'عبادة دائمة',
        description: 'تبقى على مر الأيام',
        category: HabitCategory.custom,
        isCustom: true,
      );

      await repo.addCustomHabit(custom);
      final state1 = await repo.getDailyHabits();
      final state2 = await repo.getDailyHabits();

      expect(state1.habits.any((h) => h.id == 'custom_persistent'), isTrue);
      expect(state2.habits.any((h) => h.id == 'custom_persistent'), isTrue);
    });

    test('totalCount includes both default and custom habits', () async {
      final repo = HabitsRepository();
      final defaultState = await repo.getDailyHabits();
      final defaultCount = defaultState.totalCount;

      await repo.addCustomHabit(const HabitItem(
        id: 'custom_count_test',
        title: 'تجربة عد',
        description: '',
        category: HabitCategory.custom,
        isCustom: true,
      ));

      final newState = await repo.getDailyHabits();
      expect(newState.totalCount, defaultCount + 1);
    });
  });
}
