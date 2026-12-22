import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("weightUnit") private var weightUnit = "lbs"
    @Query(filter: #Predicate<Workout> { $0.completedAt == nil },
           sort: \Workout.date, order: .reverse)
    private var activeWorkouts: [Workout]
    @Query(filter: #Predicate<Workout> { $0.completedAt != nil },
           sort: \Workout.date, order: .reverse)
    private var completedWorkouts: [Workout]

    @State private var navigateToWorkout: Workout?
    @State private var showSettings = false
    @State private var saveError: String?

    private var weeklyVolume: Double {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let pounds = completedWorkouts.filter { $0.date >= cutoff }
            .flatMap(\.workoutExercises)
            .flatMap(\.sets)
            .filter(\.isCompleted)
            .reduce(0) { $0 + $1.weight * Double($1.reps) }
        return weightUnit == "kg" ? pounds * 0.45359237 : pounds
    }

    private var recentWorkouts: [Workout] { Array(completedWorkouts.prefix(3)) }

    var body: some View {
        ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                HStack(spacing: 10) {
                    TonLogoMark(size: 38)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("TON")
                            .font(.headline.weight(.black))
                            .tracking(1.1)
                        Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 8)

                if let active = activeWorkouts.first {
                    Button {
                        navigateToWorkout = active
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "play.fill")
                                .font(.title3)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Resume workout")
                                    .font(.headline)
                                Text(active.template?.name ?? "Open workout")
                                    .font(.subheadline)
                                    .opacity(0.82)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(Color.appOnAccent)
                        .padding(16)
                        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
                        .background(Color.appAccent)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                } else {
                    Button(action: startEmptyWorkout) {
                        Label("Start workout", systemImage: "plus")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 56)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.appAccent)
                    .foregroundStyle(Color.appOnAccent)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Last 7 days")
                        .font(.headline)
                    Text("\(weeklyVolume.formatted(.number.precision(.fractionLength(0)))) \(weightUnit) lifted")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.primary)
                }

                if recentWorkouts.isEmpty {
                    ContentUnavailableView {
                        Label("No workouts yet", systemImage: "clock")
                    } description: {
                        Text("Your completed sessions will appear here.")
                    }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recent workouts")
                            .font(.headline)
                        ForEach(recentWorkouts) { workout in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(workout.template?.name ?? "Open workout")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(workout.date.formatted(.dateTime.month(.abbreviated).day().hour().minute()))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(workout.workoutExercises.count) exercises")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 10)
                            if workout.id != recentWorkouts.last?.id {
                                Divider()
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
        }
        .background(Color.appBg.ignoresSafeArea())
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")
            }
        }
        .navigationDestination(item: $navigateToWorkout) { workout in
            WorkoutView(workout: workout)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .alert("Couldn’t start workout", isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0 { saveError = nil } }
        )) {
            Button("OK", role: .cancel) { saveError = nil }
        } message: {
            Text(saveError ?? "Please try again.")
        }
    }

    private func startEmptyWorkout() {
        guard activeWorkouts.isEmpty else {
            navigateToWorkout = activeWorkouts[0]
            return
        }
        let workout = Workout()
        context.insert(workout)
        do {
            try context.save()
            navigateToWorkout = workout
        } catch {
            context.delete(workout)
            saveError = error.localizedDescription
        }
    }
}
