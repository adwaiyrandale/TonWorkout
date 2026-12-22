import ActivityKit
import Foundation

struct WorkoutActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var startedAt: Date
        var currentExercise: String
        var completedSets: Int
        var totalSets: Int
        var restEndsAt: Date?
    }

    var workoutID: String
    var workoutName: String
}
