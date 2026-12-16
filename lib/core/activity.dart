import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What runs behind the screen, for the bar on top.
enum Activity { sync, model, analyze }

/// How far an activity is, from 0 to 1 (null while unknown), and what it is on:
/// its name for the bar, and the ids of the models downloading.
typedef Running = ({double? progress, String? name, Set<String> ids});

/// Each running activity.
class ActivityController extends Notifier<Map<Activity, Running>> {
  @override
  Map<Activity, Running> build() => const {};

  void report(
    Activity activity,
    double? progress, {
    String? name,
    Set<String> ids = const {},
  }) =>
      state = {...state, activity: (progress: progress, name: name, ids: ids)};

  void done(Activity activity) {
    if (state.containsKey(activity)) state = {...state}..remove(activity);
  }
}

final activityProvider =
    NotifierProvider<ActivityController, Map<Activity, Running>>(
      ActivityController.new,
    );
