import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(filter: #Predicate<Workout> { $0.completedAt != nil },
           sort: \Workout.date, order: .reverse)
    private var workouts: [Workout]

    // Group by month
    var grouped: [(String, [Workout])] {
        var dict: [String: [Workout]] = [:]
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        for w in workouts {
            let key = formatter.string(from: w.date)
            dict[key, default: []].append(w)
        }
        return dict.sorted { a, b in
            let df = DateFormatter(); df.dateFormat = "MMMM yyyy"
            return (df.date(from: a.key) ?? .distantPast) > (df.date(from: b.key) ?? .distantPast)
        }
    }

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            if workouts.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "clock.fill")
                        .font(.system(size: 48))
                        .foregroundColor(.appSecondary)
                    Text("No workouts logged yet")
                        .foregroundColor(.appSecondary)
                }
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        // Big title
                        VStack(alignment: .leading, spacing: 4) {
                            Text("COMPLETED")
                                .font(.system(size: 34, weight: .black))
                                .foregroundColor(.white)
                            Text("WORKOUTS")
                                .font(.system(size: 34, weight: .black))
                                .foregroundColor(.appAccent)
                            Text("Review your historical data and volume progression.")
                                .font(.caption)
                                .foregroundColor(.appSecondary)
                                .padding(.top, 4)
                        }

                        ForEach(grouped, id: \.0) { month, monthWorkouts in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(month.uppercased())
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(.appSecondary)
                                    Spacer()
                                    Text("\(monthWorkouts.count) SESSIONS")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundColor(.appSecondary)
                                }

                                ForEach(monthWorkouts) { workout in
                                    HistoryWorkoutCard(workout: workout)
                                }
                            }
                        }

                        Spacer(minLength: 32)
                    }
                    .padding(16)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("TON TRACKER")
                    .font(.headline.weight(.black))
                    .foregroundColor(.white)
            }
        }
    }
}

struct HistoryWorkoutCard: View {
    let workout: Workout

    var totalVolume: Double {
        workout.workoutExercises.flatMap { $0.sets }
            .filter { $0.isCompleted }
            .reduce(0) { $0 + $1.weight * Double($1.reps) }
    }

    var exerciseCount: Int { workout.workoutExercises.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Date
            Text(workout.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()))
                .font(.caption)
                .foregroundColor(.appSecondary)

            // Workout name
            Text(workout.template?.name ?? "Open Workout")
                .font(.title3.weight(.black))
                .foregroundColor(.white)

            // Volume
            VStack(alignment: .leading, spacing: 2) {
                Text("TOTAL VOLUME")
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.appSecondary)
                Text(String(format: "%.0f LBS", totalVolume))
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.appAccent)
            }

            // Exercise pill
            HStack(spacing: 6) {
                Image(systemName: "dumbbell.fill")
                    .font(.caption2)
                    .foregroundColor(.appOnAccent)
                Text("\(exerciseCount) EXERCISES")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(.appOnAccent)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(LinearGradient.accentGradient)
            .clipShape(Capsule())
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.appSurface)
        .cornerRadius(16)
    }
}
