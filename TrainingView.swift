import SwiftUI

struct TrainingView: View {
    @ObservedObject var records: RecordsStore
    @StateObject private var vm: TrainingViewModel
    @Environment(\.dismiss) private var dismiss

    // ホーム画面で定義した色をここでも使えるように再定義
    private let brandColor = Color(red: 0.24, green: 0.74, blue: 0.48)
    private let brandDarkColor = Color(red: 0.16, green: 0.58, blue: 0.37)
    private let grayText = Color(red: 0.35, green: 0.48, blue: 0.43)
    private let textMedium = Color(red: 0.25, green: 0.35, blue: 0.30) // 少し濃いグレー

    init(records: RecordsStore) {
        self.records = records
        _vm = StateObject(wrappedValue: TrainingViewModel(records: records))
    }

    var body: some View {
        ZStack {
            // 背景色は薄いグレーのまま
            Color(red: 0.96, green: 0.98, blue: 0.96).ignoresSafeArea()
            
            mainContent
            
            // オーバーレイ画面（これらの中身も修正済み）
            if vm.phase == .countdown { countdownOverlay }
            if vm.phase == .complete { completeOverlay }
        }
        .onAppear { vm.start() }
        .onDisappear { vm.stop() }
    }

    // MARK: - Main Content
    var mainContent: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button(action: { vm.stop(); dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(grayText) // 閉じるボタンの色をグレーに
                        .frame(width: 36, height: 36)
                        .background(Color.white).cornerRadius(12)
                        .shadow(color: .black.opacity(0.06), radius: 4, y: 1)
                }
                Spacer()
                // 「トレーニング中」などの状態文字をグレー（grayText）に
                Text(vm.phase == .rest ? "休憩" : "トレーニング中")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(grayText)
                Spacer()
                // 「1 / 9」などのページ数をグレー（grayText）に
                Text("\(vm.currentStepIndex + 1) / \(vm.steps.count)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(grayText)
                    .frame(width: 36)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20).padding(.bottom, 16)

            // Step dots (プログレスバー)
            HStack(spacing: 6) {
                ForEach(0..<vm.steps.count, id: \.self) { i in
                    Capsule()
                        .fill(i < vm.currentStepIndex ? brandColor.opacity(0.4) :
                              i == vm.currentStepIndex ? brandColor : Color(red: 0.88, green: 0.93, blue: 0.91))
                        .frame(height: 4)
                        .animation(.easeInOut, value: vm.currentStepIndex)
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 24)

            Spacer()

            // Phase badge (「トレーニング」という緑のラベル)
            Text(vm.phase == .rest ? "休憩" : "トレーニング")
                .font(.system(size: 12, weight: .bold)).tracking(1.5)
                .padding(.horizontal, 16).padding(.vertical, 6)
                // 休憩中はオレンジ系、トレーニング中は緑系（これはそのまま）
                .background(vm.phase == .rest ? Color(red: 1.00, green: 0.49, blue: 0.36).opacity(0.12) : Color(red: 0.91, green: 0.97, blue: 0.94))
                .foregroundColor(vm.phase == .rest ? Color(red: 1.00, green: 0.49, blue: 0.36) : brandDarkColor)
                .cornerRadius(20)
                .padding(.bottom, 12)

            // Exercise name (「いういうトレーニング」) を黒（.black）に
            Text(vm.phase == .rest ? "休憩" : vm.currentStep.name)
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundColor(.black)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .padding(.bottom, 28)

            // Circular timer
            circularTimer

            Spacer()

            // Next preview
            if let next = vm.nextStep {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        // 「NEXT」をグレー（grayText）に
                        Text("NEXT")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(grayText)
                            .tracking(1)
                        // 次のトレーニング名を黒（.black）に
                        Text(next.name)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.black)
                    }
                    Spacer()
                    Image(systemName: "arrow.right.circle.fill")
                        .foregroundColor(Color(red: 0.88, green: 0.93, blue: 0.91))
                        .font(.system(size: 20))
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(Color.white).cornerRadius(16)
                .shadow(color: brandColor.opacity(0.06), radius: 6, y: 2)
                .padding(.horizontal, 20).padding(.bottom, 20)
            }

            // Controls (ボタン類の色はそのまま)
            controls
                .padding(.horizontal, 20).padding(.bottom, 40)
        }
    }

    // MARK: - Circular Timer
    var circularTimer: some View {
        ZStack {
            // 背景の円
            Circle()
                .stroke(Color(red: 0.88, green: 0.93, blue: 0.91), lineWidth: 8)
                .frame(width: 220, height: 220)

            // 進捗の円
            Circle()
                .trim(from: 0, to: vm.progress)
                .stroke(
                    vm.phase == .rest ? Color(red: 1.00, green: 0.49, blue: 0.36) : brandColor,
                    style: StrokeStyle(lineWidth: 8, lineCap: .round)
                )
                .frame(width: 220, height: 220)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: vm.progress)

            VStack(spacing: 4) {
                // 秒数の数字（「58」）を黒（.black）に
                Text("\(vm.timeRemaining)")
                    .font(.system(size: 64, weight: .black, design: .rounded))
                    .foregroundColor(.black)
                    .monospacedDigit()
                // 「秒」をグレー（grayText）に
                Text("秒")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(grayText)
            }
        }
        .padding(.bottom, 24)
    }

    // MARK: - Controls
    var controls: some View {
        HStack(spacing: 16) {
            controlBtn(icon: "backward.end.fill") { vm.skipBack() }
            // Play/Pause
            Button(action: { vm.togglePause() }) {
                Image(systemName: vm.isPaused ? "play.fill" : "pause.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 70, height: 70)
                    .background(LinearGradient(colors: [brandColor, brandDarkColor], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .cornerRadius(20)
                    .shadow(color: brandColor.opacity(0.4), radius: 12, y: 4)
            }
            controlBtn(icon: "forward.end.fill") { vm.skipForward() }
        }
    }

    func controlBtn(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(grayText) // コントロールボタンのアイコンをグレーに
                .frame(width: 54, height: 54)
                .background(Color.white).cornerRadius(16)
                .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
        }
    }

    // MARK: - Countdown Overlay (開始前の3,2,1)
    var countdownOverlay: some View {
        ZStack {
            // 【修正：不自然な透けを改善】
            // 背景色を「真っ白（Color.white）」にして、後ろのトレーニング画面を完全に隠します。
            // これにより、文字の重なりがなくなり、スッキリしたカウントダウンになります。
            // （以前はColor.white.opacity(0.97)で少し透けていました）
            Color.white.ignoresSafeArea()
            
            VStack(spacing: 16) {
                // カウントダウンの数字（「3」）を緑（brandColor）に
                Text("\(vm.countdownValue)")
                    .font(.system(size: 120, weight: .black, design: .rounded))
                    .foregroundColor(brandColor)
                    .scaleEffect(vm.countdownValue > 0 ? 1 : 0.5)
                    .animation(.spring(response: 0.3), value: vm.countdownValue)
                // 「準備してください」をグレー（grayText）に
                Text("準備してください")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(grayText)
            }
        }
    }

    // MARK: - Complete Overlay (終了画面)
    var completeOverlay: some View {
        ZStack {
            // 背景グラデーション（薄い緑系、ここも透けないようにignoresSafeAreaを追加）
            LinearGradient(colors: [Color(red:0.94,green:0.99,blue:0.96), Color(red:0.91,green:0.97,blue:0.94)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                Text("🎉").font(.system(size: 72)).padding(.bottom, 16)
                // 「コンプリート！」を黒（.black）に
                Text("コンプリート！")
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundColor(.black)
                    .padding(.bottom, 8)
                // お疲れ様メッセージをグレー（grayText）に
                Text("お疲れ様でした！\n今日もフェイスラインを鍛えました。")
                    .font(.system(size: 15))
                    .foregroundColor(grayText)
                    .multilineTextAlignment(.center).lineSpacing(4).padding(.bottom, 32)
                
                HStack(spacing: 16) {
                    completeStat(value: "\(records.currentStreak)", label: "🔥 連続日数")
                    completeStat(value: "\(records.bestStreak)", label: "🏆 最高記録")
                }
                .padding(.bottom, 32)
                
                Button(action: { vm.stop(); dismiss() }) {
                    Text("ホームに戻る")
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundColor(.white).frame(maxWidth: .infinity).padding(.vertical, 18)
                        .background(LinearGradient(colors: [brandColor, brandDarkColor], startPoint: .leading, endPoint: .trailing))
                        .cornerRadius(18)
                        .shadow(color: brandColor.opacity(0.35), radius: 12, y: 4)
                }
                .padding(.horizontal, 24)
            }
        }
    }

    func completeStat(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            // 記録の数字を緑（brandColor）に
            Text(value)
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundColor(brandColor)
            // 記録のラベルをグレー（grayText）に
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(grayText)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 16)
        .background(Color.white).cornerRadius(16)
        .shadow(color: brandColor.opacity(0.08), radius: 6, y: 2)
    }
}
