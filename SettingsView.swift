import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("weightUnit") private var weightUnit = "lbs"
    @AppStorage("restTimer") private var restTimer = 90

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Weight unit", selection: $weightUnit) {
                        Text("Pounds (lb)").tag("lbs")
                        Text("Kilograms (kg)").tag("kg")
                    }
                    .pickerStyle(.inline)
                } footer: {
                    Text("Workout weights are stored consistently and converted for display.")
                }

                Section {
                    Picker("Default rest", selection: $restTimer) {
                        Text("60 seconds").tag(60)
                        Text("90 seconds").tag(90)
                        Text("2 minutes").tag(120)
                        Text("3 minutes").tag(180)
                    }
                } footer: {
                    Text("Start the timer when you’re ready between sets. It resumes if you leave the app.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
