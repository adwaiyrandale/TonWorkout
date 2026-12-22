import ActivityKit
import SwiftUI
import WidgetKit

struct WorkoutLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            HStack(spacing: 14) {
                TonLiveBolt()
                VStack(alignment: .leading, spacing: 4) {
                    Text(context.attributes.workoutName)
                        .font(.headline)
                        .lineLimit(1)
                    Text(context.state.currentExercise)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 4) {
                    Text(context.state.restEndsAt ?? context.state.startedAt, style: .timer)
                        .font(.system(.title3, design: .rounded).monospacedDigit().weight(.semibold))
                        .foregroundStyle(Color.yellow)
                        .accessibilityLabel(context.state.restEndsAt == nil ? "Workout elapsed" : "Rest remaining")
                    Text("\(context.state.completedSets)/\(context.state.totalSets) sets")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .activityBackgroundTint(Color.black)
            .activitySystemActionForegroundColor(Color.yellow)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    TonLiveBolt()
                        .frame(width: 28, height: 28)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.restEndsAt ?? context.state.startedAt, style: .timer)
                        .font(.system(.title3, design: .rounded).monospacedDigit().weight(.semibold))
                        .foregroundStyle(Color.yellow)
                        .accessibilityLabel(context.state.restEndsAt == nil ? "Workout elapsed" : "Rest remaining")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(context.attributes.workoutName)
                                .font(.headline)
                                .lineLimit(1)
                            Text(context.state.currentExercise)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Label(
                            "\(context.state.completedSets)/\(context.state.totalSets)",
                            systemImage: "checkmark.circle"
                        )
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.yellow)
                    }
                }
            } compactLeading: {
                TonLiveBolt()
                    .frame(width: 18, height: 18)
            } compactTrailing: {
                Text(context.state.restEndsAt ?? context.state.startedAt, style: .timer)
                    .font(.system(.caption, design: .rounded).monospacedDigit().weight(.semibold))
                    .frame(maxWidth: 42)
                    .accessibilityLabel(context.state.restEndsAt == nil ? "Workout elapsed" : "Rest remaining")
            } minimal: {
                TonLiveBolt()
                    .frame(width: 18, height: 18)
            }
            .keylineTint(Color.yellow)
        }
    }
}

@main
struct TonWorkoutWidgetBundle: WidgetBundle {
    var body: some Widget {
        WorkoutLiveActivityWidget()
    }
}

private struct TonLiveBolt: View {
    var body: some View {
        LiveBoltShape()
            .fill(Color.black)
            .padding(5)
            .frame(width: 30, height: 30)
            .background(Color.yellow)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .accessibilityHidden(true)
    }
}

private struct LiveBoltShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.width * 0.58, y: rect.height * 0.02))
        path.addLine(to: CGPoint(x: rect.width * 0.18, y: rect.height * 0.56))
        path.addLine(to: CGPoint(x: rect.width * 0.45, y: rect.height * 0.56))
        path.addLine(to: CGPoint(x: rect.width * 0.36, y: rect.height * 0.98))
        path.addLine(to: CGPoint(x: rect.width * 0.84, y: rect.height * 0.39))
        path.addLine(to: CGPoint(x: rect.width * 0.57, y: rect.height * 0.39))
        path.closeSubpath()
        return path
    }
}
