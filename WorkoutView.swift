import SwiftUI
import SwiftData

struct WorkoutView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("weightUnit") private var weightUnit = "lbs"

    let workout: Workout

    @State private var showSelectExercise = false
    @State private var showDiscardAlert = false
    @State private var isDiscarded = false
    @State private var elapsedSeconds: Int = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var sortedExercises: [WorkoutExercise] {
        workout.workoutExercises.sorted { $0.order < $1.order }
    }

    var totalVolume: Double {
        workout.workoutExercises.flatMap { $0.sets }
            .filter { $0.isCompleted }
            .reduce(0) { $0 + $1.weight * Double($1.reps) }
    }

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            VStack(spacing: 0) {
                // Sub-info bar
                HStack(spacing: 16) {
                    Label(formatTime(elapsedSeconds), systemImage: "stopwatch")
                        .font(.caption.weight(.medium))
                        .foregroundColor(.appSecondary)
                    Label(String(format: "%.0f \(weightUnit)", totalVolume), systemImage: "scalemass")
                        .font(.caption.weight(.medium))
                        .foregroundColor(.appSecondary)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.appSurface)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        ForEach(sortedExercises) { we in
                            WorkoutExerciseCard(workoutExercise: we, weightUnit: weightUnit)
                        }

                        Button(action: { showSelectExercise = true }) {
                            Label("ADD EXERCISE", systemImage: "plus")
                        }
                        .buttonStyle(AccentButtonStyle())
                        .padding(.horizontal, 16)
                        .padding(.bottom, 32)
                    }
                    .padding(.top, 16)
                }
            }
        }
        .navigationTitle(workout.template?.name ?? "Workout")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { showDiscardAlert = true }) {
                    Image(systemName: "xmark")
                        .foregroundColor(.appSecondary)
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: finishWorkout) {
                    Text("FINISH")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.appOnAccent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(LinearGradient.accentGradient)
                        .clipShape(Capsule())
                }
            }
        }
        .sheet(isPresented: $showSelectExercise) {
            SelectExerciseView { addExercise($0) }
        }
        .alert("Discard Workout?", isPresented: $showDiscardAlert) {
            Button("Discard", role: .destructive) { isDiscarded = true; dismiss() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This workout will not be saved.") }
        .onDisappear {
            guard isDiscarded else { return }
            context.delete(workout)
            try? context.save()
        }
        .onReceive(timer) { _ in elapsedSeconds += 1 }
    }

    private func addExercise(_ exercise: Exercise) {
        let we = WorkoutExercise(exercise: exercise, order: workout.workoutExercises.count)
        we.workout = workout
        context.insert(we)
        let set = WorkoutSet()
        set.workoutExercise = we
        context.insert(set)
        try? context.save()
    }

    private func finishWorkout() {
        workout.completedAt = Date()
        try? context.save()
        dismiss()
    }

    private func formatTime(_ seconds: Int) -> String {
        String(format: "%02d:%02d:%02d", seconds/3600, (seconds%3600)/60, seconds%60)
    }
}

// MARK: - Exercise Card

struct WorkoutExerciseCard: View {
    @Environment(\.modelContext) private var context
    let workoutExercise: WorkoutExercise
    let weightUnit: String

    var sortedSets: [WorkoutSet] {
        workoutExercise.sets.sorted { $0.timestamp < $1.timestamp }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(workoutExercise.exercise?.name ?? "Unknown")
                    .font(.headline.weight(.black))
                    .foregroundColor(.appAccent)
                Spacer()
                Button(action: {}) {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.appSecondary)
                }
            }

            // Column headers
            HStack {
                Text("SET")
                    .frame(width: 32, alignment: .center)
                Spacer()
                Text(weightUnit.uppercased())
                    .frame(width: 80, alignment: .center)
                Spacer()
                Text("REPS")
                    .frame(width: 60, alignment: .center)
                Spacer()
                Spacer().frame(width: 40)
            }
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(.appSecondary)

            ForEach(Array(sortedSets.enumerated()), id: \.element.id) { index, set in
                WorkoutSetRow(set: set, setNumber: index + 1, weightUnit: weightUnit)
            }

            Button(action: addSet) {
                HStack {
                    Image(systemName: "plus")
                    Text("ADD SET")
                }
                .font(.caption.weight(.bold))
                .foregroundColor(.appAccent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.appAccent.opacity(0.08))
                .cornerRadius(8)
            }
        }
        .padding(16)
        .background(Color.appSurface)
        .cornerRadius(16)
        .padding(.horizontal, 16)
    }

    private func addSet() {
        let set = WorkoutSet()
        set.workoutExercise = workoutExercise
        context.insert(set)
        try? context.save()
    }
}

// MARK: - Set Row

struct WorkoutSetRow: View {
    @Environment(\.modelContext) private var context
    let set: WorkoutSet
    let setNumber: Int
    let weightUnit: String

    @State private var weightStr: String = ""
    @State private var repsStr: String = ""

    var body: some View {
        HStack(spacing: 8) {
            Text("\(setNumber)")
                .font(.subheadline.weight(.bold))
                .foregroundColor(set.isCompleted ? .appAccent : .appSecondary)
                .frame(width: 32, alignment: .center)

            TextField("0", text: $weightStr)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .font(.title3.weight(.semibold))
                .foregroundColor(.white)
                .frame(width: 80)
                .padding(.vertical, 8)
                .background(Color.appElevated)
                .cornerRadius(8)
                .onChange(of: weightStr) { _, v in
                    set.weight = Double(v) ?? 0
                    try? context.save()
                }

            TextField("0", text: $repsStr)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.title3.weight(.semibold))
                .foregroundColor(.white)
                .frame(width: 60)
                .padding(.vertical, 8)
                .background(Color.appElevated)
                .cornerRadius(8)
                .onChange(of: repsStr) { _, v in
                    set.reps = Int(v) ?? 0
                    try? context.save()
                }

            Button(action: toggleComplete) {
                Image(systemName: set.isCompleted ? "checkmark" : "circle")
                    .font(.body.weight(.bold))
                    .foregroundColor(set.isCompleted ? .appOnAccent : .appSecondary)
                    .frame(width: 36, height: 36)
                    .background(set.isCompleted ? LinearGradient.accentGradient : LinearGradient(colors: [Color.appElevated], startPoint: .top, endPoint: .bottom))
                    .cornerRadius(8)
            }
        }
        .opacity(set.isCompleted ? 0.6 : 1)
        .onAppear {
            weightStr = set.weight > 0 ? (set.weight.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", set.weight) : String(format: "%.1f", set.weight)) : ""
            repsStr = set.reps > 0 ? "\(set.reps)" : ""
        }
    }

    private func toggleComplete() {
        set.isCompleted.toggle()
        try? context.save()
    }
}
