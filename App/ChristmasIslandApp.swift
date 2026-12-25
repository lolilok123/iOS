import Foundation
import SwiftUI
import ActivityKit
import UserNotifications
import UIKit

@main
struct ChristmasIslandApp: App {
    var body: some Scene {
        WindowGroup { IslandScreen() }
    }
}

struct IslandScreen: View {
    @AppStorage("note") private var note = ""
    @AppStorage("clip") private var clip = ""
    @AppStorage("festive") private var festive = true
    @AppStorage("minutes") private var minutes = 5
    @AppStorage("end") private var end = 0.0
    @State private var expanded = true
    @State private var message = ""
    @State private var busy = false
    @Environment(\.scenePhase) private var phase

    private let ink = Color(red: 0.93, green: 0.97, blue: 0.94)
    private let gold = Color(red: 0.98, green: 0.85, blue: 0.55)
    private let panel = Color(red: 0.10, green: 0.24, blue: 0.25)
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red:0.035,green:0.12,blue:0.16), panel], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            if festive && phase == .active { Snowfall().ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true) }
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("CHRISTMAS").font(.system(size: 28, weight: .heavy, design: .rounded)).foregroundStyle(gold)
                            Text("ISLAND").font(.system(size: 28, weight: .heavy, design: .rounded)).foregroundStyle(ink)
                        }
                        Spacer()
                        Image(systemName: "snowflake").font(.system(size: 38)).foregroundStyle(gold)
                    }
                    VStack(spacing: 12) {
                        HStack {
                            Label("Зимовий острівець", systemImage: "sparkle").font(.headline).foregroundStyle(gold)
                            Spacer()
                            Button { withAnimation(.easeInOut) { expanded.toggle() } } label: {
                                Image(systemName: expanded ? "minus.circle" : "plus.circle").font(.title2)
                            }.accessibilityLabel(expanded ? "Згорнути" : "Розгорнути")
                        }
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            VStack(spacing: 5) {
                                Text(context.date, style: .time).font(.system(size: 46, weight: .medium, design: .rounded)).monospacedDigit()
                                Text(context.date, format: .dateTime.weekday(.wide).day().month(.wide)).foregroundStyle(ink.opacity(0.65))
                                if expanded || end > 0 {
                                    Text(timerText(context.date)).font(.system(size: 34, weight: .semibold, design: .monospaced)).foregroundStyle(gold)
                                }
                            }
                        }
                        if expanded {
                            HStack {
                                Button { minutes = max(1, minutes-1) } label: { Image(systemName:"minus").frame(minWidth:44,minHeight:44) }.accessibilityLabel("Зменшити тривалість")
                                Spacer()
                                Text("\(minutes) хв").font(.headline)
                                Spacer()
                                Button { minutes = min(60, minutes+1) } label: { Image(systemName:"plus").frame(minWidth:44,minHeight:44) }.accessibilityLabel("Збільшити тривалість")
                            }
                            HStack {
                                Button("Старт") { Task { await startTimer() } }.frame(maxWidth:.infinity).buttonStyle(.borderedProminent).tint(gold).foregroundStyle(.black)
                                Button("Скинути") { Task { await resetTimer() } }.frame(maxWidth:.infinity).buttonStyle(.bordered)
                            }.disabled(busy)
                            Text("Таймер з’явиться у Dynamic Island, якщо Live Activities доступні.").font(.caption).foregroundStyle(ink.opacity(0.7))
                        }
                    }.padding(18).background(panel.opacity(0.92), in: RoundedRectangle(cornerRadius: 26))
                    .overlay(alignment: .top) {
                        if festive && phase == .active { Garland().frame(height: 25).offset(y: -12).allowsHitTesting(false).accessibilityHidden(true) }
                    }
                    if expanded {
                        VStack(alignment:.leading,spacing:10) {
                            Label("Нотатка", systemImage: "note.text").font(.headline).foregroundStyle(gold)
                            TextEditor(text: $note).scrollContentBackground(.hidden).frame(minHeight:100).padding(6).background(.black.opacity(0.15),in:RoundedRectangle(cornerRadius:12)).accessibilityLabel("Нотатка")
                            Label("Збережений текст", systemImage:"doc.on.clipboard").font(.headline).foregroundStyle(gold)
                            TextEditor(text:$clip).scrollContentBackground(.hidden).frame(minHeight:90).padding(6).background(.black.opacity(0.15),in:RoundedRectangle(cornerRadius:12)).accessibilityLabel("Збережений текст")
                            HStack {
                                // PasteButton invokes the system's user-authorized paste action.
                                PasteButton(payloadType: String.self) { values in if let first=values.first { clip=first;message="Текст збережено" } }.tint(gold)
                                Button("Копіювати") { UIPasteboard.general.string=clip;message="Скопійовано" }.buttonStyle(.bordered)
                                Button { clip="" } label: {Image(systemName:"trash")}.buttonStyle(.bordered).accessibilityLabel("Очистити збережений текст")
                            }
                            Toggle("Сніг і гірлянда", isOn:$festive).tint(.mint)
                            if !message.isEmpty { Text(message).font(.caption).foregroundStyle(gold) }
                            Text("Дані зберігаються локально на цьому iPhone.").font(.caption).foregroundStyle(ink.opacity(0.65))
                        }.padding(18).background(panel.opacity(0.92), in: RoundedRectangle(cornerRadius: 24))
                    }
                }.padding(20).padding(.top,12)
            }.scrollDismissesKeyboard(.interactively)
        }.foregroundStyle(ink).preferredColorScheme(.dark)
    }
    func timerText(_ now: Date) -> String {
        let seconds = end == 0 ? minutes*60 : max(0, Int(ceil(end-now.timeIntervalSince1970)))
        return String(format:"%02d:%02d", seconds/60, seconds%60)
    }
    @MainActor private func startTimer() async {
        guard !busy else {return}
        busy=true
        defer {busy=false}
        await closeActivities()
        let finish=Date().addingTimeInterval(Double(minutes*60))
        end=finish.timeIntervalSince1970
        let center=UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers:["islandTimer"])
        center.removeDeliveredNotifications(withIdentifiers:["islandTimer"])
        if ActivityAuthorizationInfo().areActivitiesEnabled {
            do {
                let content=ActivityContent(state:IslandAttributes.ContentState(end:finish),staleDate:finish)
                _ = try Activity<IslandAttributes>.request(attributes:IslandAttributes(title:"Christmas Island"),content:content,pushType:nil)
                message="Live Activity запущено."
            } catch { message="Live Activity недоступна; таймер працює в застосунку." }
        } else { message="Live Activities вимкнено; таймер працює в застосунку." }
        do {
            if try await center.requestAuthorization(options:[.alert,.sound]) {
                let notification=UNMutableNotificationContent()
                notification.title="Час вийшов!"
                notification.body="Таймер Christmas Island завершився."
                notification.sound = .default
                let trigger=UNTimeIntervalNotificationTrigger(timeInterval:max(1,finish.timeIntervalSinceNow),repeats:false)
                try await center.add(UNNotificationRequest(identifier:"islandTimer",content:notification,trigger:trigger))
            } else { message += " Сповіщення вимкнено." }
        } catch { message += " Не вдалося запланувати сповіщення." }
    }
    @MainActor private func resetTimer() async {
        guard !busy else {return}
        busy=true
        defer {busy=false}
        end=0
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers:["islandTimer"])
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers:["islandTimer"])
        await closeActivities()
        message="Таймер скинуто."
    }
    private func closeActivities() async {
        for activity in Activity<IslandAttributes>.activities {
            await activity.end(nil, dismissalPolicy:.immediate)
        }
    }
}

struct Snowfall: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0/25)) { timeline in
            Canvas { context, size in
                let t=timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<70 {
                    let d=Double(i)
                    let x=size.width*CGFloat((i*37%101))/101 + CGFloat(sin(t*0.6+d)*9)
                    let speed: Double = 8.0 + Double(i % 6) * 3.0
                    let offset: Double = Double(d) * 91.0
                    let movement: Double = Double(t) * speed
                    let height: Double = max(1.0, Double(size.height))
                    let position: Double = offset + movement
                    let y: CGFloat = CGFloat(position.truncatingRemainder(dividingBy: height))
                    let r=CGFloat(1+i%3)
                    context.fill(Path(ellipseIn:CGRect(x:x,y:y,width:r*2,height:r*2)),with:.color(.white.opacity(0.18+Double(i%4)*0.09)))
                }
            }
        }
    }
}
struct Garland: View {
    private let colors:[Color]=[.yellow,.pink,.mint,.cyan]
    var body: some View {
        TimelineView(.animation(minimumInterval:0.1)) { timeline in
            Canvas { context,size in
                var wire=Path();wire.move(to:CGPoint(x:10,y:3));wire.addQuadCurve(to:CGPoint(x:size.width-10,y:3),control:CGPoint(x:size.width/2,y:27))
                context.stroke(wire,with:.color(.mint.opacity(0.45)),lineWidth:1)
                let t=timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<12 {
                    let f=CGFloat(i)/11
                    let x=10+(size.width-20)*f
                    let y=3+48*f*(1-f)
                    let opacity=0.65+0.35*sin(t*2+Double(i))
                    context.fill(Path(ellipseIn:CGRect(x:x-3,y:y-3,width:6,height:6)),with:.color(colors[i%4].opacity(opacity)))
                }
            }
        }
    }
}
