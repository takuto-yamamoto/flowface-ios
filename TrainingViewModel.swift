import Foundation
import Combine

enum TrainingPhase { case idle, countdown, exercise, rest, complete }

class TrainingViewModel: ObservableObject {
    @Published var phase: TrainingPhase = .idle
    @Published var currentStepIndex: Int = 0
    @Published var timeRemaining: Int = 60
    @Published var isPaused: Bool = false
    @Published var countdownValue: Int = 3

    let steps = allSteps
    let restDuration = 10

    private var timer: AnyCancellable?
    private let audio = AudioManager.shared
    private var records: RecordsStore

    init(records: RecordsStore) {
        self.records = records
    }

    var currentStep: TrainingStep { steps[currentStepIndex] }
    var nextStep: TrainingStep? {
        let next = currentStepIndex + 1
        return next < steps.count ? steps[next] : nil
    }
    var totalDuration: Int { phase == .rest ? restDuration : currentStep.duration }
    var progress: Double {
        guard totalDuration > 0 else { return 0 }
        return Double(timeRemaining) / Double(totalDuration)
    }

    // MARK: - Start
    func start() {
        currentStepIndex = 0
        phase = .countdown
        countdownValue = 3
        audio.playMusic()
        audio.speak("準備してください。3、2、1、スタート！") {
            // countdown handled by timer below
        }
        runCountdown()
    }

    private func runCountdown() {
        var count = 3
        timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            guard let self else { return }
            count -= 1
            self.countdownValue = count
            if count <= 0 {
                self.timer?.cancel()
                self.beginExercise()
            }
        }
    }

    // MARK: - Exercise
    private func beginExercise() {
        phase = .exercise
        timeRemaining = currentStep.duration
        audio.speak("\(currentStep.name)、スタート！")
        runExerciseTimer()
    }

    private func runExerciseTimer() {
        timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            guard let self, !self.isPaused else { return }
            self.timeRemaining -= 1
            if self.timeRemaining == 3 {
                self.audio.speak("あと3秒！")
            }
            if self.timeRemaining <= 0 {
                self.timer?.cancel()
                self.onExerciseEnd()
            }
        }
    }

    private func onExerciseEnd() {
        let next = currentStepIndex + 1
        if next >= steps.count {
            finishAll()
        } else {
            beginRest(nextIndex: next)
        }
    }

    // MARK: - Rest
    private func beginRest(nextIndex: Int) {
        phase = .rest
        timeRemaining = restDuration
        let nextName = steps[nextIndex].name
        audio.speak("フィニッシュ！次は『\(nextName)』です。準備してください。")
        timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            guard let self, !self.isPaused else { return }
            self.timeRemaining -= 1
            if self.timeRemaining <= 0 {
                self.timer?.cancel()
                self.currentStepIndex = nextIndex
                self.beginExercise()
            }
        }
    }

    // MARK: - Complete
    private func finishAll() {
        phase = .complete
        audio.speak("コンプリート！お疲れ様でした！")
        audio.pauseMusic()
        records.recordToday()
    }

    // MARK: - Controls
    func togglePause() {
        isPaused.toggle()
        if isPaused {
            audio.pauseMusic()
            audio.speak("一時停止中")
        } else {
            audio.playMusic()
            audio.speak("再開します")
        }
    }

    func skipForward() {
        timer?.cancel()
        if phase == .rest {
            currentStepIndex += 1
            if currentStepIndex >= steps.count { finishAll(); return }
            beginExercise()
        } else {
            let next = currentStepIndex + 1
            if next >= steps.count { finishAll(); return }
            beginRest(nextIndex: next)
        }
    }

    func skipBack() {
        timer?.cancel()
        let prev = max(0, currentStepIndex - 1)
        currentStepIndex = prev
        phase = .exercise
        beginExercise()
    }

    func stop() {
        timer?.cancel()
        phase = .idle
        isPaused = false
        audio.pauseMusic()
        audio.savePosition()
    }
}
