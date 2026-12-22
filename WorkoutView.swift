import SwiftUI
import SwiftData

struct WorkoutView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("weightUnit") private var weightUnit = "lbs"
    @AppStorage("restTimer") private var restDuration = 90

    let workout: Workout

    @State private var showSelectExercise = false
    @State private var showExitOptions = false
    @State private var showFinishConfirmation = false
    @State private var showDiscardConfirmation = false
    @State private var showDeleteExerciseConfirmation = false
    @State private var exercisePendingDeletion: WorkoutExercise?
    @State private var showFinishSummary = false
    @State private var saveError: String?
    @State private var notesDraft = ""
    @State private var restEndsAt: Date?
    @State private var finishedSetCount = 0
    @State private var finishedDuration = 0
    @State private var now = Date()
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var sortedExercises: [WorkoutExercise] {
        workout.workoutExercises.sorted { $0.order < $1.order }
    }

    private var totalVolume: Double {
        let pounds = workout.workoutExercises.flatMap(\.sets)
            .filter(\.isCompleted)
            .reduce(0) { $0 + $1.weight * Double($1.reps) }
        return weightUnit == "kg" ? pounds * 0.45359237 : pounds
    }

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(spacing: 18) {
                    Label(formatTime(Int(now.timeIntervalSince(workout.startedAt))), systemImage: "stopwatch")
                    Label("\(totalVolume.formatted(.number.precision(.fractionLength(0)))) \(weightUnit) volume", systemImage: "scalemass")
                    Spacer(minLength: 0)
                }
                .font(.subheadline.weight(.medium))
                .foregroundColor(.appSecondary)
                .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.appSurface)

                restTimerPanel
                workoutScroll
            }
        }
        .navigationTitle(workout.template?.name ?? "Workout")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Close", systemImage: "xmark") { showExitOptions = true }
                    .labelStyle(.iconOnly)
                    .accessibilityLabel("Workout options")
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Finish") { showFinishConfirmation = true }
                    .fontWeight(.semibold)
                    .disabled(sortedExercises.isEmpty)
            }
        }
        .confirmationDialog("Leave this workout?", isPresented: $showExitOptions, titleVisibility: .visible) {
            Button("Keep workout", role: .cancel) { dismiss() }
            Button("Discard workout", role: .destructive) { showDiscardConfirmation = true }
        } message: {
            Text("Your workout stays available to resume unless you discard it.")
        }
        .alert("Discard workout?", isPresented: $showDiscardConfirmation) {
            Button("Discard", role: .destructive, action: discardWorkout)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes this workout and its sets.")
        }
        .alert("Remove exercise?", isPresented: $showDeleteExerciseConfirmation) {
            Button("Remove", role: .destructive, action: deletePendingExercise)
            Button("Cancel", role: .cancel) { exercisePendingDeletion = nil }
        } message: {
            Text("Its sets will be removed from this workout.")
        }
        .alert("Finish workout?", isPresented: $showFinishConfirmation) {
            Button("Finish workout", action: finishWorkout)
            Button("Keep logging", role: .cancel) {}
        } message: {
            Text("You can review this workout later in History.")
        }
        .alert("Workout saved", isPresented: $showFinishSummary) {
            Button("Done") { dismiss() }
        } message: {
            Text("\(finishedSetCount) sets completed in \(formatTime(finishedDuration)). Your workout is in History.")
        }
        .alert("Couldn’t save changes", isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0 { saveError = nil } }
        )) {
            Button("OK", role: .cancel) { saveError = nil }
        } message: {
            Text(saveError ?? "Please try again.")
        }
        .sheet(isPresented: $showSelectExercise) {
            SelectExerciseView { addExercise($0) }
        }
        .task {
            notesDraft = workout.notes ?? ""
            let storedEnd = UserDefaults.standard.object(forKey: restTimerKey) as? Date
            restEndsAt = storedEnd.flatMap { $0 > Date() ? $0 : nil }
            await syncLiveActivity()
        }
        .onReceive(timer) { value in
            now = value
            if let restEndsAt, restEndsAt <= value {
                self.restEndsAt = nil
                UserDefaults.standard.removeObject(forKey: restTimerKey)
                Task { await syncLiveActivity() }
            }
        }
    }

    private func addExercise(_ exercise: Exercise) {
        let item = WorkoutExercise(exercise: exercise, order: workout.workoutExercises.count)
        item.workout = workout
        context.insert(item)
        let set = WorkoutSet()
        set.workoutExercise = item
        context.insert(set)
        saveChanges()
    }

    private func finishWorkout() {
        let completedAt = Date()
        workout.completedAt = completedAt
        do {
            try context.save()
            finishedSetCount = workout.workoutExercises.flatMap(\.sets).filter(\.isCompleted).count
            finishedDuration = max(0, Int(completedAt.timeIntervalSince(workout.startedAt)))
            clearRestTimer()
            Task { await WorkoutLiveActivityManager.end(workoutID: workout.id.uuidString) }
            showFinishSummary = true
        } catch {
            workout.completedAt = nil
            saveError = error.localizedDescription
        }
    }

    private func discardWorkout() {
        context.delete(workout)
        saveChanges(dismissOnSuccess: true)
    }

    private func saveChanges(dismissOnSuccess: Bool = false) {
        do {
            try context.save()
            if dismissOnSuccess {
                clearRestTimer()
                Task { await WorkoutLiveActivityManager.end(workoutID: workout.id.uuidString) }
                dismiss()
            } else {
                Task { await syncLiveActivity() }
            }
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func syncLiveActivity() async {
        let exercises = sortedExercises
        let nextExercise = exercises.first { $0.sets.contains(where: { !$0.isCompleted }) } ?? exercises.last
        let completedSets = exercises.flatMap(\.sets).filter(\.isCompleted).count
        let totalSets = exercises.flatMap(\.sets).count
        await WorkoutLiveActivityManager.startOrUpdate(
            workoutID: workout.id.uuidString,
            workoutName: workout.template?.name ?? "Workout",
            startedAt: workout.startedAt,
            currentExercise: nextExercise?.exercise?.name ?? "Workout complete",
            completedSets: completedSets,
            totalSets: totalSets,
            restEndsAt: restEndsAt
        )
    }

    private var restTimerKey: String { "workout-rest-end-\(workout.id.uuidString)" }

    private var exerciseCards: some View {
        ForEach(sortedExercises) { exercise in
            exerciseCard(for: exercise)
        }
    }

    private var workoutScroll: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                if sortedExercises.isEmpty {
                    emptyWorkoutView
                } else {
                    exerciseCards
                    addExerciseButton
                }
                notesSection
            }
            .padding(.vertical, 16)
        }
    }

    private var emptyWorkoutView: some View {
        ContentUnavailableView {
            Label("Ready when you are", systemImage: "dumbbell")
        } description: {
            Text("Add an exercise to start logging this workout.")
        } actions: {
            Button("Add exercise", systemImage: "plus") {
                showSelectExercise = true
            }
            .buttonStyle(.borderedProminent)
            .tint(.appAccent)
        }
        .padding(.top, 64)
    }

    private var addExerciseButton: some View {
        Button {
            showSelectExercise = true
        } label: {
            Label("Add exercise", systemImage: "plus")
                .frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(.bordered)
        .tint(.appAccent)
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private var restTimerPanel: some View {
        if let restEndsAt, restEndsAt > now {
            activeRestView(endsAt: restEndsAt)
        } else if hasCompletedSets {
            startRestButton
        }
    }

    private var hasCompletedSets: Bool {
        workout.workoutExercises.contains { exercise in
            exercise.sets.contains(where: \.isCompleted)
        }
    }

    private var startRestButton: some View {
        Button(action: startRest) {
            Label("Start rest · \(restDuration)s", systemImage: "timer")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .tint(.appAccent)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .background(Color.appBg)
    }

    private func activeRestView(endsAt: Date) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "timer")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.appAccent)
            VStack(alignment: .leading, spacing: 2) {
                Text("Rest")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(endsAt, style: .timer)
                    .font(.title3.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.primary)
            }
            Spacer()
            Button("+30s") { extendRest(by: 30) }
                .buttonStyle(.bordered)
                .tint(.appAccent)
            Button("End", action: endRest)
                .buttonStyle(.borderless)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.appElevated)
    }

    private func exerciseCard(for exercise: WorkoutExercise) -> some View {
        let handleChange: () -> Void = {
            Task { await syncLiveActivity() }
        }
        return WorkoutExerciseCard(
            workoutExercise: exercise,
            weightUnit: weightUnit,
            saveError: $saveError,
            onDelete: {
                exercisePendingDeletion = exercise
                showDeleteExerciseConfirmation = true
            },
            onMove: { direction in moveExercise(exercise, direction: direction) },
            onWorkoutChange: handleChange
        )
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Workout notes")
                .font(.headline)
            TextField("Add a note about this session…", text: $notesDraft, axis: .vertical)
                .lineLimit(2...5)
                .padding(12)
                .background(Color.appSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .accessibilityLabel("Workout notes")
                .onChange(of: notesDraft) { _, value in saveNotes(value) }
        }
        .padding(.horizontal, 16)
    }

    private func startRest() {
        restEndsAt = Date().addingTimeInterval(TimeInterval(restDuration))
        UserDefaults.standard.set(restEndsAt, forKey: restTimerKey)
        Task { await syncLiveActivity() }
    }

    private func extendRest(by seconds: Int) {
        restEndsAt = (restEndsAt ?? Date()).addingTimeInterval(TimeInterval(seconds))
        UserDefaults.standard.set(restEndsAt, forKey: restTimerKey)
        Task { await syncLiveActivity() }
    }

    private func endRest() {
        restEndsAt = nil
        UserDefaults.standard.removeObject(forKey: restTimerKey)
        Task { await syncLiveActivity() }
    }

    private func clearRestTimer() {
        restEndsAt = nil
        UserDefaults.standard.removeObject(forKey: restTimerKey)
    }

    private func saveNotes(_ value: String) {
        workout.notes = value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : value
        do {
            try context.save()
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func moveExercise(_ exercise: WorkoutExercise, direction: Int) {
        guard let index = sortedExercises.firstIndex(where: { $0.id == exercise.id }) else { return }
        let destination = index + direction
        guard sortedExercises.indices.contains(destination) else { return }
        var reordered = sortedExercises
        reordered.swapAt(index, destination)
        for (order, item) in reordered.enumerated() { item.order = order }
        saveChanges()
    }

    private func deletePendingExercise() {
        guard let exercise = exercisePendingDeletion else { return }
        context.delete(exercise)
        for (order, item) in sortedExercises.filter({ $0.id != exercise.id }).enumerated() {
            item.order = order
        }
        exercisePendingDeletion = nil
        saveChanges()
    }

    private func formatTime(_ seconds: Int) -> String {
        let seconds = max(0, seconds)
        return String(format: "%02d:%02d:%02d", seconds / 3600, (seconds % 3600) / 60, seconds % 60)
    }
}

struct WorkoutExerciseCard: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Workout> { $0.completedAt != nil },
           sort: \Workout.date, order: .reverse)
    private var completedWorkouts: [Workout]
    let workoutExercise: WorkoutExercise
    let weightUnit: String
    @Binding var saveError: String?
    let onDelete: () -> Void
    let onMove: (Int) -> Void
    let onWorkoutChange: () -> Void

    private var sortedSets: [WorkoutSet] {
        workoutExercise.sets.sorted { $0.timestamp < $1.timestamp }
    }

    private var previousSets: [WorkoutSet] {
        guard let exerciseID = workoutExercise.exercise?.id,
              let previousExercise = completedWorkouts
                .first(where: { workout in
                    workout.workoutExercises.contains(where: {
                        $0.exercise?.id == exerciseID && $0.sets.contains(where: \.isCompleted)
                    })
                })?.workoutExercises.first(where: { $0.exercise?.id == exerciseID }) else {
            return []
        }
        return previousExercise.sets.filter(\.isCompleted).sorted { $0.timestamp < $1.timestamp }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(workoutExercise.exercise?.name ?? "Exercise unavailable")
                    .font(.headline)
                    .foregroundColor(.primary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Menu {
                    Button("Move up", systemImage: "arrow.up") { onMove(-1) }
                    Button("Move down", systemImage: "arrow.down") { onMove(1) }
                    Divider()
                    Button("Remove exercise", systemImage: "trash", role: .destructive, action: onDelete)
                } label: {
                    Image(systemName: "ellipsis")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Actions for \(workoutExercise.exercise?.name ?? "exercise")")
            }

            HStack {
                Text("Set").frame(width: 34)
                Text("Weight (\(weightUnit))").frame(maxWidth: .infinity)
                Text("Reps").frame(width: 58)
                Text("Done").frame(width: 54)
                Text("More").frame(width: 36)
            }
            .font(.caption.weight(.semibold))
            .foregroundColor(.secondary)

            ForEach(Array(sortedSets.enumerated()), id: \.element.id) { index, set in
                                WorkoutSetRow(
                                    set: set,
                                    setNumber: index + 1,
                                    weightUnit: weightUnit,
                                    saveError: $saveError,
                                    previousSet: previousSets.indices.contains(index) ? previousSets[index] : previousSets.last,
                                    onWorkoutChange: onWorkoutChange
                                )
            }

            Button(action: addSet) {
                Label("Add set", systemImage: "plus")
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .foregroundColor(.appAccent)
            .accessibilityHint("Copies the previous set’s weight and reps so you can adjust them.")
        }
        .padding(16)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal, 16)
    }

    private func addSet() {
        let previous = sortedSets.last.flatMap { $0.weight > 0 || $0.reps > 0 ? $0 : nil } ?? previousSets.last
        let set = WorkoutSet(weight: previous?.weight ?? 0, reps: previous?.reps ?? 0)
        set.workoutExercise = workoutExercise
        context.insert(set)
        do {
            try context.save()
            onWorkoutChange()
        } catch {
            saveError = error.localizedDescription
        }
    }
}

struct WorkoutSetRow: View {
    @Environment(\.modelContext) private var context
    let set: WorkoutSet
    let setNumber: Int
    let weightUnit: String
    @Binding var saveError: String?
    let previousSet: WorkoutSet?
    let onWorkoutChange: () -> Void

    @State private var weightStr = ""
    @State private var repsStr = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("\(setNumber)")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 34, height: 44)
                    .accessibilityLabel("Set \(setNumber)")

                TextField("0", text: $weightStr)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .font(.title3.weight(.semibold))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Color.appElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .accessibilityLabel("Set \(setNumber) weight, \(weightUnit)")
                    .onChange(of: weightStr) { _, value in
                        if value.isEmpty {
                            set.weight = 0
                            persist()
                            return
                        }
                        guard let entered = Double(value) else { return }
                        set.weight = weightUnit == "kg" ? entered / 0.45359237 : entered
                        persist()
                    }

                TextField("0", text: $repsStr)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.title3.weight(.semibold))
                    .foregroundColor(.primary)
                    .frame(width: 58, height: 44)
                    .background(Color.appElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .accessibilityLabel("Set \(setNumber) reps")
                    .onChange(of: repsStr) { _, value in
                        if value.isEmpty {
                            set.reps = 0
                            persist()
                            return
                        }
                        guard let entered = Int(value) else { return }
                        set.reps = entered
                        persist()
                    }

                Button(action: toggleComplete) {
                    Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundColor(set.isCompleted ? .appAccent : .secondary)
                        .frame(width: 54, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(set.isCompleted ? "Mark set \(setNumber) incomplete" : "Complete set \(setNumber)")
                .accessibilityValue(set.isCompleted ? "Completed" : "Not completed")
                .disabled((Double(weightStr) ?? 0) <= 0 || (Int(repsStr) ?? 0) <= 0)

                Menu {
                    Button("Delete set", systemImage: "trash", role: .destructive, action: deleteSet)
                } label: {
                    Image(systemName: "ellipsis")
                        .frame(width: 36, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("More actions for set \(setNumber)")
            }
            if let previousSet {
                let previousWeight = weightUnit == "kg" ? previousSet.weight * 0.45359237 : previousSet.weight
                Text("Previous: \(previousWeight.formatted(.number.precision(.fractionLength(0...1)))) \(weightUnit) × \(previousSet.reps)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 42)
                    .accessibilityLabel("Previous session: \(previousWeight.formatted(.number.precision(.fractionLength(0...1)))) \(weightUnit), \(previousSet.reps) reps")
            }
        }
        .contextMenu {
            Button("Delete set", systemImage: "trash", role: .destructive, action: deleteSet)
        }
        .accessibilityAction(named: "Delete set", deleteSet)
        .onAppear {
            let displayedWeight = weightUnit == "kg" ? set.weight * 0.45359237 : set.weight
            weightStr = displayedWeight > 0 ? displayedWeight.formatted(.number.precision(.fractionLength(0...1))) : ""
            repsStr = set.reps > 0 ? "\(set.reps)" : ""
        }
    }

    private func toggleComplete() {
        set.isCompleted.toggle()
        if persist() { onWorkoutChange() }
    }

    private func deleteSet() {
        context.delete(set)
        if persist() { onWorkoutChange() }
    }

    @discardableResult
    private func persist() -> Bool {
        do {
            try context.save()
            return true
        } catch {
            saveError = error.localizedDescription
            return false
        }
    }
}
