import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("weightUnit") private var weightUnit = "lbs"
    @AppStorage("restTimer") private var restTimer = 90

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                Form {
                    Section("Weight Unit") {
                        Picker("Unit", selection: $weightUnit) {
                            Text("Pounds (lbs)").tag("lbs")
                            Text("Kilograms (kg)").tag("kg")
                        }
                        .pickerStyle(.segmented)
                    }
                    .listRowBackground(Color.appCard)

                    Section("Rest Timer") {
                        HStack {
                            Text("Default Rest")
                                .foregroundColor(.white)
                            Spacer()
                            TextField("90", value: $restTimer, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .foregroundColor(.appAccent)
                                .frame(width: 60)
                            Text("sec")
                                .foregroundColor(.appSecondary)
                        }
                    }
                    .listRowBackground(Color.appCard)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.appAccent)
                }
            }
        }
    }
}
