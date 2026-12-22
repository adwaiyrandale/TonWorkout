import Foundation
import SwiftUI
import UIKit

enum CSVExporter {
    static func workouts(_ workouts: [Workout], weightUnit: String) throws -> URL {
        var rows = [[
            "Workout", "Started", "Finished", "Exercise", "Set",
            "Weight (\(weightUnit))", "Reps", "Completed", "Notes"
        ]]

        for workout in workouts.sorted(by: { $0.startedAt < $1.startedAt }) {
            for item in workout.workoutExercises.sorted(by: { $0.order < $1.order }) {
                for (index, set) in item.sets.sorted(by: { $0.timestamp < $1.timestamp }).enumerated() {
                    let weight = weightUnit == "kg" ? set.weight * 0.45359237 : set.weight
                    rows.append([
                        workout.template?.name ?? "Open workout",
                        isoDate(workout.startedAt),
                        workout.completedAt.map(isoDate) ?? "",
                        item.exercise?.name ?? "Exercise unavailable",
                        "\(index + 1)",
                        weight.formatted(.number.precision(.fractionLength(0...2))),
                        "\(set.reps)",
                        set.isCompleted ? "Yes" : "No",
                        workout.notes ?? ""
                    ])
                }
            }
        }
        return try write(rows: rows, filename: "TON-workouts")
    }

    static func routines(_ templates: [WorkoutTemplate], weightUnit: String) throws -> URL {
        var rows = [[
            "Routine", "Exercise order", "Exercise", "Target sets",
            "Target reps", "Target weight (\(weightUnit))"
        ]]

        for template in templates.sorted(by: { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }) {
            for item in template.templateExercises.sorted(by: { $0.order < $1.order }) {
                let pounds = item.targetWeight ?? 0
                let weight = weightUnit == "kg" ? pounds * 0.45359237 : pounds
                rows.append([
                    template.name,
                    "\(item.order + 1)",
                    item.exercise?.name ?? "Exercise unavailable",
                    "\(item.targetSets)",
                    "\(item.targetReps)",
                    pounds > 0 ? weight.formatted(.number.precision(.fractionLength(0...2))) : ""
                ])
            }
        }
        return try write(rows: rows, filename: "TON-routines")
    }

    private static func write(rows: [[String]], filename: String) throws -> URL {
        let csv = rows.map { row in
            row.map { "\"\($0.replacingOccurrences(of: "\"", with: "\"\""))\"" }
                .joined(separator: ",")
        }
        .joined(separator: "\r\n")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(filename)-\(UUID().uuidString.prefix(8)).csv")
        try Data(("\u{FEFF}" + csv).utf8).write(to: url, options: .atomic)
        return url
    }

    private static func isoDate(_ date: Date) -> String {
        ISO8601DateFormatter().string(from: date)
    }
}

struct CSVFile: Identifiable {
    let url: URL
    var id: URL { url }
}

struct CSVShareSheet: UIViewControllerRepresentable {
    let fileURL: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
        if let popover = controller.popoverPresentationController {
            popover.sourceView = controller.view
            popover.sourceRect = CGRect(
                x: controller.view.bounds.midX,
                y: controller.view.bounds.midY,
                width: 0,
                height: 0
            )
            popover.permittedArrowDirections = []
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
