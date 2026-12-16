import SwiftUI
import SwiftData

struct ExercisesView: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var searchText = ""
    @State private var showAddExercise = false

    var filtered: [Exercise] {
        guard !searchText.isEmpty else { return exercises }
        return exercises.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.muscleGroup.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            VStack(spacing: 0) {
                // Header row
                HStack {
                    Text("Exercises")
                        .font(.system(size: 28, weight: .black))
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: { showAddExercise = true }) {
                        Image(systemName: "plus")
                            .font(.body.weight(.bold))
                            .foregroundColor(Color.appOnAccent)
                            .padding(10)
                            .background(LinearGradient.accentGradient)
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 12)

                // Search bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.appSecondary)
                    TextField("Search \(exercises.count)+ exercises...", text: $searchText)
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.appElevated)
                .cornerRadius(10)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

                if filtered.isEmpty {
                    Spacer()
                    Text("No exercises found")
                        .foregroundColor(.appSecondary)
                    Spacer()
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 2) {
                            ForEach(filtered) { exercise in
                                ExerciseLibraryRow(exercise: exercise)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 32)
                    }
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
        .sheet(isPresented: $showAddExercise) { AddExerciseView() }
    }
}

struct ExerciseLibraryRow: View {
    let exercise: Exercise

    var muscleColor: Color {
        switch exercise.muscleGroup.lowercased() {
        case "chest":     return Color(hex: "#49f4c8")
        case "back":      return Color(hex: "#47fce3")
        case "legs":      return Color(hex: "#3B82F6")
        case "shoulders": return Color(hex: "#a855f7")
        case "arms":      return Color(hex: "#f59e0b")
        case "core":      return Color(hex: "#ef4444")
        default:          return Color.appSecondary
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            // Icon circle
            ZStack {
                Circle()
                    .fill(muscleColor.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.body)
                    .foregroundColor(muscleColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(exercise.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    if exercise.isCustom {
                        Text("CUSTOM")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.appAccent)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.appAccent.opacity(0.15))
                            .cornerRadius(4)
                    }
                }
                HStack(spacing: 6) {
                    Text(exercise.muscleGroup.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(muscleColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(muscleColor.opacity(0.12))
                        .cornerRadius(4)
                    Text(exercise.equipment.capitalized)
                        .font(.caption2)
                        .foregroundColor(.appSecondary)
                }
            }
            Spacer()
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(Color.appSurface)
        .cornerRadius(12)
    }
}
