import SwiftUI
import SwiftData

struct TemplateExerciseConfig: Identifiable {
    let id = UUID()
    var exercise: Exercise
    var targetSets: Int = 3
    var targetReps: Int = 10
    var targetWeightStr: String = ""
}

struct TemplateEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("weightUnit") private var weightUnit = "lbs"

    let template: WorkoutTemplate?

    @State private var name: String = ""
    @State private var configs: [TemplateExerciseConfig] = []
    @State private var showSelectExercise = false
    @State private var saveError: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        TextField("Routine Name", text: $name)
                            .font(.title3.weight(.semibold))
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.appCard)
                            .cornerRadius(10)
                            .padding(.horizontal)

                        ForEach($configs) { $config in
                            TemplateExerciseEditor(config: $config) {
                                configs.removeAll { $0.id == config.id }
                            }
                            .padding(.horizontal)
                        }

                        Button(action: { showSelectExercise = true }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Add Exercise")
                                    .fontWeight(.medium)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.appCard)
                            .foregroundColor(.appAccent)
                            .cornerRadius(10)
                        }
                        .padding(.horizontal)
                        .padding(.bottom)
                    }
                    .padding(.top)
                }
            }
            .navigationTitle(template == nil ? "New Template" : "Edit Template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.appSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .foregroundColor(.appAccent)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .sheet(isPresented: $showSelectExercise) {
                SelectExerciseView { exercise in
                    configs.append(TemplateExerciseConfig(exercise: exercise))
                }
            }
            .alert("Couldn’t save routine", isPresented: Binding(
                get: { saveError != nil },
                set: { if !$0 { saveError = nil } }
            )) {
                Button("OK", role: .cancel) { saveError = nil }
            } message: {
                Text(saveError ?? "Your changes are still here. Please try again.")
            }
            .onAppear { loadTemplate() }
        }
    }

    private func loadTemplate() {
        guard let t = template else { return }
        name = t.name
        configs = t.templateExercises
            .sorted { $0.order < $1.order }
            .compactMap { te -> TemplateExerciseConfig? in
                guard let ex = te.exercise else { return nil }
                var c = TemplateExerciseConfig(exercise: ex)
                c.targetSets = te.targetSets
                c.targetReps = te.targetReps
                if let w = te.targetWeight, w > 0 {
                    let displayedWeight = weightUnit == "kg" ? w * 0.45359237 : w
                    c.targetWeightStr = displayedWeight.formatted(.number.precision(.fractionLength(0...1)))
                }
                return c
            }
    }

    private func save() {
        let t: WorkoutTemplate
        if let existing = template {
            t = existing
        } else {
            t = WorkoutTemplate(name: "")
            context.insert(t)
        }

        t.name = name.trimmingCharacters(in: .whitespaces)
        t.updatedAt = Date()

        // Snapshot before deleting to avoid mutation-during-iteration
        let toDelete = t.templateExercises
        for te in toDelete { context.delete(te) }

        for (i, config) in configs.enumerated() {
            let te = TemplateExercise(
                exercise: config.exercise,
                targetSets: config.targetSets,
                targetReps: config.targetReps,
                targetWeight: Double(config.targetWeightStr).map { weightUnit == "kg" ? $0 / 0.45359237 : $0 },
                order: i
            )
            te.template = t
            context.insert(te)
        }

        do {
            try context.save()
            dismiss()
        } catch {
            saveError = error.localizedDescription
        }
    }
}

struct TemplateExerciseEditor: View {
    @Binding var config: TemplateExerciseConfig
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(config.exercise.name)
                    .font(.headline)
                    .foregroundColor(.appAccent)
                Spacer()
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundColor(.appRed)
                }
            }

            HStack(spacing: 20) {
                LabeledStepper(label: "Sets", value: $config.targetSets, range: 1...20)
                LabeledStepper(label: "Reps", value: $config.targetReps, range: 1...100)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Weight")
                        .font(.caption)
                        .foregroundColor(.appSecondary)
                    TextField("0", text: $config.targetWeightStr)
                        .keyboardType(.decimalPad)
                        .foregroundColor(.white)
                        .frame(width: 64)
                        .padding(6)
                        .background(Color.appBg)
                        .cornerRadius(6)
                }
            }
        }
        .padding()
        .background(Color.appCard)
        .cornerRadius(12)
    }
}

struct LabeledStepper: View {
    let label: String
    @Binding var value: Int
    let range: ClosedRange<Int>

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.appSecondary)
            HStack(spacing: 8) {
                Button(action: { if value > range.lowerBound { value -= 1 } }) {
                    Image(systemName: "minus.circle.fill")
                        .foregroundColor(.appSecondary)
                }
                Text("\(value)")
                    .foregroundColor(.white)
                    .frame(width: 28, alignment: .center)
                Button(action: { if value < range.upperBound { value += 1 } }) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.appAccent)
                }
            }
        }
    }
}
