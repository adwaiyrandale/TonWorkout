import SwiftUI
import SwiftData

@main
struct TonWorkoutApp: App {
    let container: ModelContainer

    init() {
        do {
            let schema = Schema([
                Exercise.self,
                WorkoutTemplate.self,
                TemplateExercise.self,
                Workout.self,
                WorkoutExercise.self,
                WorkoutSet.self,
            ])
            container = try ModelContainer(for: schema)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(container)
                .preferredColorScheme(.dark)
        }
    }
}
