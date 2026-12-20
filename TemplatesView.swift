import SwiftUI
import SwiftData

struct TemplatesView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("weightUnit") private var weightUnit = "lbs"
    @Query(sort: \WorkoutTemplate.updatedAt, order: .reverse) private var templates: [WorkoutTemplate]
    @Query(filter: #Predicate<Workout> { $0.completedAt == nil },
           sort: \Workout.date, order: .reverse)
    private var unfinishedWorkouts: [Workout]
    @Query(filter: #Predicate<Workout> { $0.completedAt != nil },
           sort: \Workout.date, order: .reverse)
    private var completedWorkouts: [Workout]
    @State private var activeWorkout: Workout?
    @State private var editingTemplate: WorkoutTemplate?
    @State private var showNewTemplate = false
    @State private var saveError: String?
    @State private var shareFile: CSVFile?
    @State private var exportError: String?

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("TRAINING TEMPLATES")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.appSecondary)
                            Text("My Routines")
                                .font(.system(size: 28, weight: .black))
                                .foregroundColor(.white)
                        }
                        Spacer()
                    }

                    if templates.isEmpty {
                        ContentUnavailableView {
                            Label("No routines yet", systemImage: "list.bullet.rectangle")
                        } description: {
                            Text("Create a routine to make your next workout quicker to start.")
                        } actions: {
                            Button("Create routine", systemImage: "plus") {
                                showNewTemplate = true
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.appAccent)
                        }
                    } else {
                        ForEach(templates) { template in
                            RoutineCard(
                                template: template,
                                completedWorkouts: completedWorkouts.filter { $0.template?.id == template.id },
                                onEdit: { editingTemplate = template },
                                onStart: { startWorkout(from: template) }
                            )
                        }
                    }

                    // Build New Template button
                    Button(action: { showNewTemplate = true }) {
                        VStack(spacing: 6) {
                            Image(systemName: "plus.circle")
                                .font(.title2)
                                .foregroundColor(.appAccent)
                            Text("BUILD NEW TEMPLATE")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.appAccent)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                        .background(Color.clear)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.appAccent.opacity(0.15), lineWidth: 1)
                        )
                    }

                    Spacer(minLength: 32)
                }
                .padding(16)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                TonBrandLockup()
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: exportRoutines) {
                    Label("Export CSV", systemImage: "square.and.arrow.up")
                }
                .disabled(templates.isEmpty)
            }
        }
        .sheet(isPresented: $showNewTemplate) { TemplateEditorView(template: nil) }
        .sheet(item: $editingTemplate) { TemplateEditorView(template: $0) }
        .navigationDestination(item: $activeWorkout) { WorkoutView(workout: $0) }
        .alert("Couldn’t start workout", isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0 { saveError = nil } }
        )) {
            Button("OK", role: .cancel) { saveError = nil }
        } message: {
            Text(saveError ?? "Please try again.")
        }
        .sheet(item: $shareFile) { file in
            CSVShareSheet(fileURL: file.url)
        }
        .alert("Couldn’t export routines", isPresented: Binding(
            get: { exportError != nil },
            set: { if !$0 { exportError = nil } }
        )) {
            Button("OK", role: .cancel) { exportError = nil }
        } message: {
            Text(exportError ?? "Please try again.")
        }
    }

    private func exportRoutines() {
        do {
            shareFile = CSVFile(url: try CSVExporter.routines(templates, weightUnit: weightUnit))
        } catch {
            exportError = error.localizedDescription
        }
    }

    private func startWorkout(from template: WorkoutTemplate) {
        if let existing = unfinishedWorkouts.first {
            activeWorkout = existing
            return
        }
        let workout = Workout(template: template)
        context.insert(workout)
        let sorted = template.templateExercises.sorted { $0.order < $1.order }
        for (i, te) in sorted.enumerated() {
            guard let exercise = te.exercise else { continue }
            let we = WorkoutExercise(exercise: exercise, order: i)
            we.workout = workout
            context.insert(we)
            for _ in 0..<te.targetSets {
                let set = WorkoutSet(weight: te.targetWeight ?? 0, reps: te.targetReps)
                set.workoutExercise = we
                context.insert(set)
            }
        }
        do {
            try context.save()
            activeWorkout = workout
        } catch {
            context.delete(workout)
            saveError = error.localizedDescription
        }
    }
}

struct RoutineCard: View {
    let template: WorkoutTemplate
    let completedWorkouts: [Workout]
    let onEdit: () -> Void
    let onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(template.name)
                        .font(.headline.weight(.black))
                        .foregroundColor(.white)
                    Text("\(template.templateExercises.count) exercises")
                        .font(.caption)
                        .foregroundColor(.appSecondary)
                    Text(trackingSummary)
                        .font(.caption2)
                        .foregroundColor(.appSecondary)
                }
                Spacer()
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .foregroundColor(.appSecondary)
                        .padding(8)
                        .background(Color.appElevated)
                        .clipShape(Circle())
                }
            }

            Button(action: onStart) {
                Label("START ROUTINE", systemImage: "play.fill")
            }
            .buttonStyle(AccentButtonStyle())
        }
        .padding(16)
        .background(Color.appSurface)
        .cornerRadius(16)
    }

    private var trackingSummary: String {
        guard let lastWorkout = completedWorkouts.max(by: { $0.date < $1.date }) else {
            return "Not used yet"
        }
        let sessions = completedWorkouts.count
        let lastDate = lastWorkout.date.formatted(.dateTime.month(.abbreviated).day())
        return "\(sessions) \(sessions == 1 ? "workout" : "workouts") · Last used \(lastDate)"
    }
}
