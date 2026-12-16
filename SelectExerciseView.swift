import SwiftUI
import SwiftData

struct SelectExerciseView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var searchText = ""
    @State private var selectedFilter = "ALL"
    @State private var selectedExercise: Exercise?
    let onSelect: (Exercise) -> Void

    let filters = ["ALL", "CHEST", "BACK", "LEGS", "SHOULDERS", "ARMS", "CORE"]

    var filtered: [Exercise] {
        exercises.filter { ex in
            let matchesFilter = selectedFilter == "ALL" || ex.muscleGroup.uppercased() == selectedFilter
            let matchesSearch = searchText.isEmpty ||
                ex.name.localizedCaseInsensitiveContains(searchText) ||
                ex.muscleGroup.localizedCaseInsensitiveContains(searchText)
            return matchesFilter && matchesSearch
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()
                VStack(spacing: 0) {
                    // Search
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").foregroundColor(.appSecondary)
                        TextField("Search exercise or muscle group...", text: $searchText)
                            .foregroundColor(.white)
                    }
                    .padding(12)
                    .background(Color.appElevated)
                    .cornerRadius(10)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)

                    // Filter pills
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(filters, id: \.self) { filter in
                                Button(action: { selectedFilter = filter }) {
                                    Text(filter)
                                        .font(.caption.weight(.bold))
                                        .foregroundColor(selectedFilter == filter ? .appOnAccent : .appSecondary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(
                                            selectedFilter == filter
                                                ? AnyView(LinearGradient.accentGradient)
                                                : AnyView(Color.appElevated)
                                        )
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.bottom, 8)

                    // Count
                    HStack {
                        Text("EXERCISE RESULTS")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.appSecondary)
                        Spacer()
                        Text("\(filtered.count) FOUND")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.appSecondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)

                    // List
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 2) {
                            ForEach(filtered) { exercise in
                                Button(action: {
                                    selectedExercise = (selectedExercise?.id == exercise.id) ? nil : exercise
                                }) {
                                    SelectExerciseRow(exercise: exercise, isSelected: selectedExercise?.id == exercise.id)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 100)
                    }
                }

                // Sticky bottom CTA
                VStack {
                    Spacer()
                    if let selected = selectedExercise {
                        Button(action: { onSelect(selected); dismiss() }) {
                            Label("ADD SELECTED EXERCISE (1)  →", systemImage: "plus")
                        }
                        .buttonStyle(AccentButtonStyle())
                        .padding(.horizontal, 16)
                        .padding(.bottom, 32)
                    }
                }
            }
            .navigationTitle("Select Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundColor(.appSecondary)
                }
            }
        }
    }
}

struct SelectExerciseRow: View {
    let exercise: Exercise
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                HStack(spacing: 6) {
                    Text(exercise.muscleGroup.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.appAccent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.appAccent.opacity(0.12))
                        .cornerRadius(4)
                    Text("·")
                        .foregroundColor(.appSecondary)
                    Text(exercise.equipment.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.appSecondary)
                }
            }
            Spacer()
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.appAccent)
                    .font(.title3)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(isSelected ? Color.appAccent.opacity(0.1) : Color.appSurface)
        .cornerRadius(12)
    }
}
