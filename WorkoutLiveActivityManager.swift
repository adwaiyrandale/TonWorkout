import ActivityKit
import Foundation

enum WorkoutLiveActivityManager {
    static func startOrUpdate(
        workoutID: String,
        workoutName: String,
        startedAt: Date,
        currentExercise: String,
        completedSets: Int,
        totalSets: Int,
        restEndsAt: Date?
    ) async {
        let attributes = WorkoutActivityAttributes(workoutID: workoutID, workoutName: workoutName)
        let state = WorkoutActivityAttributes.ContentState(
            startedAt: startedAt,
            currentExercise: currentExercise,
            completedSets: completedSets,
            totalSets: totalSets,
            restEndsAt: restEndsAt
        )
        let content = ActivityContent(state: state, staleDate: nil)

        if let activity = Activity<WorkoutActivityAttributes>.activities.first(where: {
            $0.attributes.workoutID == workoutID
        }) {
            await activity.update(content)
            return
        }

        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        do {
            _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
        } catch {
            // Workout logging remains fully usable if Live Activities are disabled.
        }
    }

    static func end(workoutID: String) async {
        guard let activity = Activity<WorkoutActivityAttributes>.activities.first(where: {
            $0.attributes.workoutID == workoutID
        }) else { return }
        await activity.end(nil, dismissalPolicy: .immediate)
    }
}
