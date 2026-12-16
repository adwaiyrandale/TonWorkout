import SwiftUI
import SwiftData

struct TemplatesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutTemplate.updatedAt, order: .reverse) private var templates: [WorkoutTemplate]
    @State private var activeWorkout: Workout?
    @State private var editingTemplate: WorkoutTemplate?
    @State private var showNewTemplate = false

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
                        VStack(spacing: 12) {
                            Image(systemName: "list.bullet.rectangle")
                                .font(.system(size: 48))
                                .foregroundColor(.appSecondary)
                            Text("No templates yet")
                                .foregroundColor(.appSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    } else {
                        ForEach(templates) { template in
                            RoutineCard(
                                template: template,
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
                Text("TON TRACKER")
                    .font(.headline.weight(.black))
                    .foregroundColor(.white)
            }
        }
        .sheet(isPresented: $showNewTemplate) { TemplateEditorView(template: nil) }
        .sheet(item: $editingTemplate) { TemplateEditorView(template: $0) }
        .navigationDestination(item: $activeWorkout) { WorkoutView(workout: $0) }
    }

    private func startWorkout(from template: WorkoutTemplate) {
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
        try? context.save()
        activeWorkout = workout
    }
}

struct RoutineCard: View {
    let template: WorkoutTemplate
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
}
