import SwiftUI
import SwiftData

struct HistoryView: View {
    @AppStorage("weightUnit") private var weightUnit = "lbs"
    @Query(filter: #Predicate<Workout> { $0.completedAt != nil },
           sort: \Workout.date, order: .reverse)
    private var workouts: [Workout]
    @State private var shareFile: CSVFile?
    @State private var exportError: String?

    private var grouped: [(String, [Workout])] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: workouts) { workout in
            calendar.date(from: calendar.dateComponents([.year, .month], from: workout.date)) ?? workout.date
        }
        return groups.keys.sorted(by: >).map { date in
            (date.formatted(.dateTime.month(.wide).year()), groups[date] ?? [])
        }
    }

    var body: some View {
        Group {
            if workouts.isEmpty {
                ContentUnavailableView {
                    Label("No workouts yet", systemImage: "clock")
                } description: {
                    Text("Completed workouts will show up here.")
                }
            } else {
                List {
                    ForEach(grouped, id: \.0) { month, monthWorkouts in
                        Section(month) {
                            ForEach(monthWorkouts) { workout in
                                NavigationLink {
                                    HistoryWorkoutDetailView(workout: workout, weightUnit: weightUnit)
                                } label: {
                                    HistoryWorkoutRow(workout: workout, weightUnit: weightUnit)
                                }
                                .listRowBackground(Color.appSurface)
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .listStyle(.insetGrouped)
            }
        }
        .background(Color.appBg.ignoresSafeArea())
        .navigationTitle("History")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: exportHistory) {
                    Label("Export CSV", systemImage: "square.and.arrow.up")
                }
                .disabled(workouts.isEmpty)
            }
        }
        .sheet(item: $shareFile) { file in
            CSVShareSheet(fileURL: file.url)
        }
        .alert("Couldn’t export workouts", isPresented: Binding(
            get: { exportError != nil },
            set: { if !$0 { exportError = nil } }
        )) {
            Button("OK", role: .cancel) { exportError = nil }
        } message: {
            Text(exportError ?? "Please try again.")
        }
    }

    private func exportHistory() {
        do {
            shareFile = CSVFile(url: try CSVExporter.workouts(workouts, weightUnit: weightUnit))
        } catch {
            exportError = error.localizedDescription
        }
    }
}

private struct HistoryWorkoutRow: View {
    let workout: Workout
    let weightUnit: String

    private var totalVolume: Double {
        let pounds = workout.workoutExercises.flatMap(\.sets)
            .filter(\.isCompleted)
            .reduce(0) { $0 + $1.weight * Double($1.reps) }
        return weightUnit == "kg" ? pounds * 0.45359237 : pounds
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(workout.template?.name ?? "Open workout")
                .font(.headline)
                .foregroundStyle(.primary)
            Text(workout.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("\(workout.workoutExercises.count) exercises · \(totalVolume.formatted(.number.precision(.fractionLength(0)))) \(weightUnit)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 5)
    }
}

private struct HistoryWorkoutDetailView: View {
    @Environment(\.modelContext) private var context
    let workout: Workout
    let weightUnit: String
    @State private var shareFile: CSVFile?
    @State private var exportError: String?
    @State private var routineSaved = false

    var body: some View {
        List {
            Section {
                LabeledContent("Date", value: workout.date.formatted(date: .long, time: .shortened))
                LabeledContent("Exercises", value: "\(workout.workoutExercises.count)")
                if let completedAt = workout.completedAt {
                    LabeledContent("Duration", value: duration(from: workout.startedAt, to: completedAt))
                }
            }

            if let notes = workout.notes, !notes.isEmpty {
                Section("Workout notes") {
                    Text(notes)
                }
            }

            ForEach(workout.workoutExercises.sorted { $0.order < $1.order }) { item in
                Section(item.exercise?.name ?? "Exercise unavailable") {
                    ForEach(Array(item.sets.sorted { $0.timestamp < $1.timestamp }.enumerated()), id: \.element.id) { index, set in
                        HStack {
                            Text("Set \(index + 1)")
                            Spacer()
                            let weight = weightUnit == "kg" ? set.weight * 0.45359237 : set.weight
                            Text("\(weight.formatted(.number.precision(.fractionLength(0...1)))) \(weightUnit) × \(set.reps)")
                                .foregroundStyle(.secondary)
                            if set.isCompleted {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.appAccent)
                                    .accessibilityLabel("Completed")
                            }
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.appBg.ignoresSafeArea())
        .navigationTitle(workout.template?.name ?? "Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("Export workout CSV", systemImage: "square.and.arrow.up", action: exportWorkout)
                    Button("Save as routine", systemImage: "bookmark", action: saveAsRoutine)
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel("Workout actions")
            }
        }
        .sheet(item: $shareFile) { file in
            CSVShareSheet(fileURL: file.url)
        }
        .alert("Couldn’t complete action", isPresented: Binding(
            get: { exportError != nil },
            set: { if !$0 { exportError = nil } }
        )) {
            Button("OK", role: .cancel) { exportError = nil }
        } message: {
            Text(exportError ?? "Please try again.")
        }
        .alert("Routine saved", isPresented: $routineSaved) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("You can reuse and edit this routine from the Routines tab.")
        }
    }

    private func duration(from start: Date, to end: Date) -> String {
        let seconds = max(0, Int(end.timeIntervalSince(start)))
        return String(format: "%d min", seconds / 60)
    }

    private func exportWorkout() {
        do {
            shareFile = CSVFile(url: try CSVExporter.workouts([workout], weightUnit: weightUnit))
        } catch {
            exportError = error.localizedDescription
        }
    }

    private func saveAsRoutine() {
        let title = workout.template?.name ?? "Workout"
        let routine = WorkoutTemplate(name: "\(title) Routine")
        context.insert(routine)
        for (index, item) in workout.workoutExercises.sorted(by: { $0.order < $1.order }).enumerated() {
            guard let exercise = item.exercise else { continue }
            let sets = item.sets.sorted { $0.timestamp < $1.timestamp }
            let lastSet = sets.last
            let target = TemplateExercise(
                exercise: exercise,
                targetSets: max(1, sets.count),
                targetReps: max(1, lastSet?.reps ?? 10),
                targetWeight: (lastSet?.weight ?? 0) > 0 ? lastSet?.weight : nil,
                order: index
            )
            target.template = routine
            context.insert(target)
        }
        do {
            try context.save()
            routineSaved = true
        } catch {
            context.delete(routine)
            exportError = error.localizedDescription
        }
    }
}
