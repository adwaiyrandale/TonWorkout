import Foundation
import SwiftData

@Model
final class Exercise {
    var id: UUID
    var name: String
    var muscleGroup: String
    var equipment: String
    var isCustom: Bool

    init(name: String, muscleGroup: String, equipment: String, isCustom: Bool = false) {
        self.id = UUID()
        self.name = name
        self.muscleGroup = muscleGroup
        self.equipment = equipment
        self.isCustom = isCustom
    }
}

@Model
final class WorkoutTemplate {
    var id: UUID
    var name: String
    var createdAt: Date
    var updatedAt: Date
    @Relationship(deleteRule: .cascade) var templateExercises: [TemplateExercise] = []

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

@Model
final class TemplateExercise {
    var id: UUID
    var exercise: Exercise?
    var template: WorkoutTemplate?
    var targetSets: Int
    var targetReps: Int
    var targetWeight: Double?
    var order: Int

    init(exercise: Exercise, targetSets: Int = 3, targetReps: Int = 10, targetWeight: Double? = nil, order: Int = 0) {
        self.id = UUID()
        self.exercise = exercise
        self.targetSets = targetSets
        self.targetReps = targetReps
        self.targetWeight = targetWeight
        self.order = order
    }
}

@Model
final class Workout {
    var id: UUID
    var date: Date
    var notes: String?
    var startedAt: Date
    var completedAt: Date?
    var template: WorkoutTemplate?
    @Relationship(deleteRule: .cascade) var workoutExercises: [WorkoutExercise] = []

    init(template: WorkoutTemplate? = nil) {
        self.id = UUID()
        self.date = Date()
        self.startedAt = Date()
        self.completedAt = nil
        self.template = template
    }
}

@Model
final class WorkoutExercise {
    var id: UUID
    var workout: Workout?
    var exercise: Exercise?
    var order: Int
    @Relationship(deleteRule: .cascade) var sets: [WorkoutSet] = []

    init(exercise: Exercise, order: Int = 0) {
        self.id = UUID()
        self.exercise = exercise
        self.order = order
    }
}

@Model
final class WorkoutSet {
    var id: UUID
    var workoutExercise: WorkoutExercise?
    var weight: Double
    var reps: Int
    var rpe: Double?
    var isCompleted: Bool
    var timestamp: Date

    init(weight: Double = 0, reps: Int = 0) {
        self.id = UUID()
        self.weight = weight
        self.reps = reps
        self.isCompleted = false
        self.timestamp = Date()
    }
}
