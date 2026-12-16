import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Workout> { $0.completedAt == nil },
           sort: \Workout.date, order: .reverse)
    private var activeWorkouts: [Workout]

    @Query(filter: #Predicate<Workout> { $0.completedAt != nil },
           sort: \Workout.date, order: .reverse)
    private var completedWorkouts: [Workout]

    @State private var navigateToWorkout: Workout?

    // Weekly volume: last 7 days
    var weeklyVolume: Double {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return completedWorkouts
            .filter { $0.date >= cutoff }
            .flatMap { $0.workoutExercises }
            .flatMap { $0.sets }
            .filter { $0.isCompleted }
            .reduce(0) { $0 + $1.weight * Double($1.reps) }
    }

    var recentWorkouts: [Workout] { Array(completedWorkouts.prefix(2)) }

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {

                    // ── Hero headline ──────────────────────────────
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text("TON ")
                            .font(.system(size: 44, weight: .black))
                            .foregroundColor(.white)
                        Text("TRACKER")
                            .font(.system(size: 44, weight: .black))
                            .italic()
                            .foregroundColor(.appAccent)
                    }
                    .padding(.top, 8)

                    Text("Log your workouts easily.")
                        .font(.subheadline)
                        .foregroundColor(.appSecondary)
                        .padding(.top, -16)

                    // ── Active workout banner (if one is in progress) ─
                    if let active = activeWorkouts.first {
                        Button(action: { navigateToWorkout = active }) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("WORKOUT IN PROGRESS")
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(.appOnAccent)
                                    Text(active.date.formatted(.dateTime.hour().minute()))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(.appOnAccent)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.appOnAccent)
                            }
                            .padding(16)
                            .background(LinearGradient.accentGradient)
                            .cornerRadius(12)
                        }
                    }

                    // ── CTA ───────────────────────────────────────
                    Button(action: startEmptyWorkout) {
                        Label("START EMPTY WORKOUT", systemImage: "arrow.right")
                    }
                    .buttonStyle(AccentButtonStyle())

                    // ── Weekly Volume card ────────────────────────
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("WEEKLY VOLUME")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.appSecondary)
                            Spacer()
                        }
                        Text(volumeString(weeklyVolume))
                            .font(.system(size: 40, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                        Text("TONS")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.appSecondary)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.appSurface)
                    .cornerRadius(16)

                    // ── Recent activity ───────────────────────────
                    if !recentWorkouts.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("RECENT ACTIVITY")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.appSecondary)

                            ForEach(recentWorkouts) { workout in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(workout.template?.name ?? "Open Workout")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundColor(.white)
                                        Text(relativeDate(workout.date))
                                            .font(.caption)
                                            .foregroundColor(.appSecondary)
                                    }
                                    Spacer()
                                }
                                .padding(12)
                                .background(Color.appSurface)
                                .cornerRadius(10)
                            }
                        }
                    }

                    // ── Build Your Routine promo ──────────────────
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Build Your Routine")
                            .font(.title3.weight(.black))
                            .foregroundColor(.white)
                        Text("Create custom workout plans tailored to your specific kinetic goals.")
                            .font(.caption)
                            .foregroundColor(.appSecondary)
                        NavigationLink(destination: ExercisesView()) {
                            Text("EXPLORE EXERCISES")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.appAccent)
                                .padding(.vertical, 10)
                                .padding(.horizontal, 16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.appAccent.opacity(0.3), lineWidth: 1)
                                )
                        }
                    }
                    .padding(16)
                    .background(Color.appSurface)
                    .cornerRadius(16)

                    Spacer(minLength: 32)
                }
                .padding(.horizontal, 16)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("TON TRACKER")
                    .font(.headline.weight(.black))
                    .foregroundColor(.white)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Text("NEW")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(.appOnAccent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(LinearGradient.accentGradient)
                    .clipShape(Capsule())
            }
        }
        .navigationDestination(item: $navigateToWorkout) { workout in
            WorkoutView(workout: workout)
        }
    }

    private func startEmptyWorkout() {
        let workout = Workout()
        context.insert(workout)
        try? context.save()
        navigateToWorkout = workout
    }

    private func volumeString(_ lbs: Double) -> String {
        let tons = lbs / 2000
        if tons < 0.1 { return String(format: "%.0f", lbs) }
        return String(format: "%.1f", tons)
    }

    private func relativeDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
