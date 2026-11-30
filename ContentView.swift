import SwiftUI
import UniformTypeIdentifiers

// MARK: - Colors
extension Color {
    static let brand      = Color(red: 0.24, green: 0.74, blue: 0.48)
    static let brandDark  = Color(red: 0.16, green: 0.58, blue: 0.37)
    static let brandPale  = Color(red: 0.91, green: 0.97, blue: 0.94)
    static let accentOr   = Color(red: 1.00, green: 0.49, blue: 0.36)
    static let grayBg     = Color(red: 0.96, green: 0.98, blue: 0.96)
    static let grayText   = Color(red: 0.35, green: 0.48, blue: 0.43)
    static let grayLight  = Color(red: 0.88, green: 0.93, blue: 0.91)
    static let textMedium = Color(red: 0.25, green: 0.35, blue: 0.30)
}

struct ContentView: View {
    @StateObject private var records = RecordsStore()
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(records: records, selectedTab: $selectedTab)
                .tabItem { Label("ホーム", systemImage: "house.fill") }
                .tag(0)

            CalendarView(records: records)
                .tabItem { Label("カレンダー", systemImage: "calendar") }
                .tag(1)
        }
        .accentColor(.brand)
    }
}

// MARK: - HomeView
struct HomeView: View {
    @ObservedObject var records: RecordsStore
    @Binding var selectedTab: Int
    @StateObject private var audio = AudioManager.shared
    @State private var showTraining = false
    @State private var showFilePicker = false
    @State private var musicURL: URL?

    var body: some View {
        NavigationView {
            ZStack(alignment: .topTrailing) {
                ScrollView {
                    VStack(spacing: 16) {
                        heroCard
                        musicCard
                        stepsSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 60)
                    .padding(.bottom, 30)
                }
                .background(Color.grayBg.ignoresSafeArea())
                
                streakBadge
                    .padding(.trailing, 20)
                    .padding(.top, 10)
            }
            .navigationBarHidden(true)
        }
        .fullScreenCover(isPresented: $showTraining) {
            TrainingView(records: records)
        }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [UTType.audio],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                url.startAccessingSecurityScopedResource()
                musicURL = url
                AudioManager.shared.loadMusic(url: url)
            }
        }
    }

    var streakBadge: some View {
        HStack(spacing: 4) {
            Text("🔥").font(.system(size: 14))
            Text("\(records.currentStreak)")
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundColor(.accentOr)
            Text("日連続").font(.system(size: 11, weight: .semibold)).foregroundColor(.grayText)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white)
                .shadow(color: Color.brand.opacity(0.08), radius: 4, x: 0, y: 2)
        )
        .allowsHitTesting(false)
    }

    var heroCard: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [.brand, .brandDark], startPoint: .topLeading, endPoint: .bottomTrailing)
                .cornerRadius(20)
            VStack(alignment: .leading, spacing: 14) {
                Text("TODAY'S TRAINING").font(.system(size: 11, weight: .bold)).foregroundColor(.white.opacity(0.8)).tracking(1.5)
                Text("フェイスライン\nトレーニング")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundColor(.white).lineSpacing(2)
                HStack(spacing: 16) {
                    Label("約11分", systemImage: "clock").font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.9))
                    Label("9ステップ", systemImage: "checkmark.circle").font(.system(size: 12, weight: .semibold)).foregroundColor(.white.opacity(0.9))
                }
                Button(action: { showTraining = true }) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("トレーニング開始")
                            .font(.system(size: 16, weight: .black, design: .rounded))
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Color.white).foregroundColor(.brandDark)
                    .cornerRadius(14)
                }
            }
            .padding(24)
        }
    }

    var musicCard: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: [Color(red:0.4,green:0.49,blue:0.92), Color(red:0.46,green:0.29,blue:0.64)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 44, height: 44)
                .overlay(Image(systemName: "music.note").foregroundColor(.white))
            VStack(alignment: .leading, spacing: 2) {
                Text(audio.musicFileName.isEmpty ? "音楽未選択" : audio.musicFileName)
                    .font(.system(size: 13, weight: .bold)).foregroundColor(.black).lineLimit(1)
                Text(audio.musicFileName.isEmpty ? "MP3を選択してください" : "トレーニング中に再生").font(.system(size: 11)).foregroundColor(.textMedium)
            }
            Spacer()
            Button("選択") { showFilePicker = true }
                .font(.system(size: 12, weight: .bold)).padding(.horizontal, 14).padding(.vertical, 8)
                .background(Color.brand).foregroundColor(.white).cornerRadius(10)
        }
        .padding(16).background(Color.white).cornerRadius(18)
        .shadow(color: .brand.opacity(0.06), radius: 8, y: 2)
    }

    var stepsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("トレーニング一覧").font(.system(size: 12, weight: .bold)).foregroundColor(.grayText)
            ForEach(allSteps) { step in
                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 10).fill(Color.brand).frame(width: 32, height: 32)
                        .overlay(Text("\(step.number)").font(.system(size: 13, weight: .black)).foregroundColor(.white))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(step.name).font(.system(size: 14, weight: .bold)).foregroundColor(.black)
                        Text("60秒").font(.system(size: 11)).foregroundColor(.textMedium)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 11)).foregroundColor(.grayText)
                }
                .padding(.horizontal, 14).padding(.vertical, 10).background(Color.white).cornerRadius(14)
            }
        }
    }
}

// MARK: - CalendarView
struct CalendarView: View {
    @ObservedObject var records: RecordsStore
    @State private var viewDate = Date()
    private let cal = Calendar.current

    init(records: RecordsStore) {
        self.records = records
        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.black]
        appearance.titleTextAttributes = [.foregroundColor: UIColor.black]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        statCard(value: "\(records.currentStreak)", label: "🔥 連続日数", color: .brand)
                        statCard(value: "\(records.bestStreak)", label: "🏆 最高記録", color: .accentOr)
                        statCard(value: "\(records.totalDays)", label: "✅ 総日数", color: .brand)
                    }
                    calendarCard
                }
                .padding(.horizontal, 20).padding(.bottom, 30)
            }
            .background(Color.grayBg.ignoresSafeArea())
            .navigationTitle("記録カレンダー")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    func statCard(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 28, weight: .black, design: .rounded)).foregroundColor(color)
            Text(label).font(.system(size: 10, weight: .semibold)).foregroundColor(.grayText).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 16)
        .background(Color.white).cornerRadius(16)
        .shadow(color: .brand.opacity(0.08), radius: 6, y: 2)
    }

    var calendarCard: some View {
        VStack(spacing: 20) {
            HStack {
                Button(action: { changeMonth(-1) }) {
                    Image(systemName: "chevron.left").font(.system(size: 16, weight: .bold)).foregroundColor(.grayText)
                }
                Spacer()
                Text(monthLabel).font(.system(size: 18, weight: .black, design: .rounded)).foregroundColor(.black)
                Spacer()
                Button(action: { changeMonth(1) }) {
                    Image(systemName: "chevron.right").font(.system(size: 16, weight: .bold)).foregroundColor(.grayText)
                }
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 4) {
                ForEach(["日","月","火","水","木","金","土"], id: \.self) { d in
                    Text(d).font(.system(size: 11, weight: .bold)).foregroundColor(.grayText).frame(maxWidth: .infinity)
                }
            }
            
            let days = generateDisplayDays()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 10) {
                ForEach(0..<days.count, id: \.self) { index in
                    if let date = days[index] {
                        dayCell(date: date)
                    } else {
                        Color.clear.aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
        .padding(20)
        .background(Color.white).cornerRadius(20)
        .shadow(color: .brand.opacity(0.08), radius: 8, y: 2)
    }

    func dayCell(date: Date) -> some View {
        let day = cal.component(.day, from: date)
        let done = records.isDone(date: date)
        let isToday = cal.isDateInToday(date)
        
        return ZStack {
            if done {
                Circle().fill(Color.brand)
            } else if isToday {
                Circle().stroke(Color.brand, lineWidth: 2)
            }
            
            Text("\(day)")
                .font(.system(size: 14, weight: done || isToday ? .bold : .medium))
                .foregroundColor(done ? .white : (isToday ? .brand : .black))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(1, contentMode: .fit)
    }

    // --- ロジック ---
    
    private func generateDisplayDays() -> [Date?] {
        guard let monthRange = cal.range(of: .day, in: .month, for: viewDate),
              let firstDay = firstDayOfMonth else { return [] }
        
        let weekday = cal.component(.weekday, from: firstDay)
        let leadingSpaces = weekday - 1
        
        var days: [Date?] = Array(repeating: nil, count: leadingSpaces)
        
        for day in 0..<monthRange.count {
            if let date = cal.date(byAdding: .day, value: day, to: firstDay) {
                days.append(date)
            }
        }
        return days
    }

    private var firstDayOfMonth: Date? {
        cal.date(from: cal.dateComponents([.year, .month], from: viewDate))
    }

    var monthLabel: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "yyyy年M月"
        return f.string(from: viewDate)
    }

    func changeMonth(_ n: Int) {
        if let newDate = cal.date(byAdding: .month, value: n, to: viewDate) {
            viewDate = newDate
        }
    }
}

func formatTime(_ seconds: Int) -> String {
    let m = seconds / 60, s = seconds % 60
    return String(format: "%d:%02d", m, s)
}
