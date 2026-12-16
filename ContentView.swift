import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Query private var exercises: [Exercise]

    var body: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("Home",     systemImage: "house.fill") }

            NavigationStack { HistoryView() }
                .tabItem { Label("History",  systemImage: "clock.fill") }

            NavigationStack { TemplatesView() }
                .tabItem { Label("Routines", systemImage: "list.bullet.rectangle.fill") }

            NavigationStack { ExercisesView() }
                .tabItem { Label("Exercises",systemImage: "dumbbell.fill") }
        }
        .tint(.appAccent)
        .onAppear { seedIfNeeded() }
    }

    private func seedIfNeeded() {
        guard exercises.isEmpty else { return }
        let defaults: [(String, String, String)] = [
            ("Bench Press (Barbell)",          "chest",     "barbell"),
            ("Incline DB Press",               "chest",     "dumbbell"),
            ("Squat (Barbell)",                "legs",      "barbell"),
            ("Front Squat",                    "legs",      "barbell"),
            ("Deadlift (Conventional)",        "back",      "barbell"),
            ("Barbell Back Squat",             "legs",      "barbell"),
            ("Face Pulls",                     "shoulders", "cable"),
            ("Lat Pulldown (Neutral)",         "back",      "cable"),
            ("Hammer Curls",                   "arms",      "dumbbell"),
            ("Romanian Deadlift",              "back",      "barbell"),
        ]
        for (name, muscle, equip) in defaults {
            context.insert(Exercise(name: name, muscleGroup: muscle, equipment: equip))
        }
        try? context.save()
    }
}
