import SwiftUI
import SwiftData

struct AddExerciseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var selectedMuscle = ""
    @State private var selectedEquipment = ""

    let muscles    = ["chest", "back", "legs", "shoulders", "arms", "core"]
    let equipments = ["barbell", "dumbbell", "cable", "machine", "bodyweight"]

    let muscleIcons: [String: String] = [
        "chest": "figure.arms.open", "back": "figure.cooldown",
        "legs": "figure.run", "shoulders": "figure.mixed.cardio",
        "arms": "dumbbell.fill", "core": "figure.core.training"
    ]

    var canSave: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty && !selectedMuscle.isEmpty && !selectedEquipment.isEmpty }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        // Title
                        VStack(alignment: .leading, spacing: 4) {
                            Text("NEW EXERCISE")
                                .font(.system(size: 32, weight: .black))
                                .foregroundColor(.white)
                            Text("KINETIC LABORATORY / LABORATORY ENTRY")
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(.appSecondary)
                        }

                        // Name field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("EXERCISE NAME")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.appSecondary)
                            TextField("E.G. INCLINE DB PRESS", text: $name)
                                .font(.body.weight(.semibold))
                                .foregroundColor(.white)
                                .padding(14)
                                .background(Color.appElevated)
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(name.isEmpty ? Color.clear : Color.appAccent.opacity(0.4), lineWidth: 1)
                                )
                        }

                        // Muscle group grid
                        VStack(alignment: .leading, spacing: 12) {
                            Text("PRIMARY TARGET")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.appSecondary)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                ForEach(muscles, id: \.self) { muscle in
                                    Button(action: { selectedMuscle = muscle }) {
                                        VStack(spacing: 6) {
                                            Image(systemName: muscleIcons[muscle] ?? "dumbbell.fill")
                                                .font(.title3)
                                                .foregroundColor(selectedMuscle == muscle ? .appOnAccent : .appSecondary)
                                            Text(muscle.uppercased())
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundColor(selectedMuscle == muscle ? .appOnAccent : .appSecondary)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 14)
                                        .background(
                                            selectedMuscle == muscle
                                                ? AnyView(LinearGradient.accentGradient)
                                                : AnyView(Color.appElevated)
                                        )
                                        .cornerRadius(10)
                                    }
                                }
                            }
                        }

                        // Equipment list
                        VStack(alignment: .leading, spacing: 12) {
                            Text("APPARATUS / EQUIPMENT")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.appSecondary)
                            VStack(spacing: 2) {
                                ForEach(equipments, id: \.self) { equip in
                                    Button(action: { selectedEquipment = equip }) {
                                        HStack {
                                            Image(systemName: equipmentIcon(equip))
                                                .foregroundColor(selectedEquipment == equip ? .appAccent : .appSecondary)
                                                .frame(width: 24)
                                            Text(equip.uppercased())
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundColor(selectedEquipment == equip ? .white : .appSecondary)
                                            Spacer()
                                            if selectedEquipment == equip {
                                                Circle()
                                                    .fill(Color.appAccent)
                                                    .frame(width: 10, height: 10)
                                            }
                                        }
                                        .padding(14)
                                        .background(Color.appSurface)
                                        .cornerRadius(10)
                                    }
                                }
                            }
                        }

                        Spacer(minLength: 32)
                    }
                    .padding(16)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.appSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(canSave ? .appAccent : .appSecondary)
                        .disabled(!canSave)
                }
            }
        }
    }

    private func equipmentIcon(_ equip: String) -> String {
        switch equip {
        case "barbell":    return "minus.square.fill"
        case "dumbbell":   return "dumbbell.fill"
        case "cable":      return "cable.connector"
        case "machine":    return "gearshape.fill"
        case "bodyweight": return "figure.strengthtraining.traditional"
        default:           return "questionmark"
        }
    }

    private func save() {
        let exercise = Exercise(
            name: name.trimmingCharacters(in: .whitespaces),
            muscleGroup: selectedMuscle,
            equipment: selectedEquipment,
            isCustom: true
        )
        context.insert(exercise)
        try? context.save()
        dismiss()
    }
}
