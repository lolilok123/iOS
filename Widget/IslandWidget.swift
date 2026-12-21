import Foundation
import SwiftUI
import WidgetKit
import ActivityKit

@main
struct IslandWidgets: WidgetBundle {
    var body: some Widget { IslandTimerActivity() }
}
struct IslandTimerActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for:IslandAttributes.self) { context in
            HStack {
                Image(systemName:"snowflake").font(.largeTitle).foregroundStyle(.mint)
                VStack(alignment:.leading) {
                    Text(context.attributes.title).font(.headline)
                    Text("Святковий таймер").font(.caption)
                }
                Spacer()
                countdown(context.state.end).font(.title2)
            }.padding(16).activityBackgroundTint(Color(red:0.07,green:0.19,blue:0.20)).activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Image(systemName:"snowflake").font(.title2).foregroundStyle(.mint) }
                DynamicIslandExpandedRegion(.trailing) { countdown(context.state.end) }
                DynamicIslandExpandedRegion(.bottom) { Text("Christmas Island • Таймер").font(.caption).foregroundStyle(.yellow) }
            } compactLeading: {
                Image(systemName:"snowflake").foregroundStyle(.mint)
            } compactTrailing: {
                countdown(context.state.end).font(.caption2).frame(maxWidth:48)
            } minimal: {
                Image(systemName:"snowflake").foregroundStyle(.mint)
            }.keylineTint(.mint)
        }
    }
    private func countdown(_ end:Date) -> some View {
        // At expiration the countdown remains at zero; iOS owns Live Activity lifetime.
        Text(timerInterval:min(Date(),end)...end,countsDown:true).monospacedDigit().multilineTextAlignment(.trailing)
    }
}
