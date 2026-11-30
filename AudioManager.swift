import AVFoundation
import MediaPlayer
import UIKit
import Combine

class AudioManager: NSObject, ObservableObject {
    static let shared = AudioManager()
    
    private var musicPlayer: AVAudioPlayer?
    private var synthesizer = AVSpeechSynthesizer()
    
    @Published var musicFileName: String = ""
    @Published var isPlaying: Bool = false
    
    private let posKey = "flowface_music_position"
    private let nameKey = "flowface_music_name"
    
    // BGMの通常時の音量と、読み上げ時の音量
    private let normalVolume: Float = 0.6
    private let duckedVolume: Float = 0.15
    
    override init() {
        super.init()
        setupAudioSession()
        synthesizer.delegate = self
        loadSavedMusicName()
    }
    
    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback,
                options: [.mixWithOthers, .duckOthers]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("AudioSession error: \(error)")
        }
        UIApplication.shared.beginReceivingRemoteControlEvents()
    }
    
    func loadMusic(url: URL) {
        let savedPos = UserDefaults.standard.double(forKey: posKey)
        do {
            musicPlayer = try AVAudioPlayer(contentsOf: url)
            musicPlayer?.delegate = self
            musicPlayer?.prepareToPlay()
            musicPlayer?.volume = normalVolume
            if savedPos < (musicPlayer?.duration ?? 0) {
                musicPlayer?.currentTime = savedPos
            }
            musicFileName = url.lastPathComponent
            UserDefaults.standard.set(musicFileName, forKey: nameKey)
        } catch {
            print("Failed to load music: \(error)")
        }
    }
    
    func playMusic() {
        musicPlayer?.play()
        isPlaying = true
        updateNowPlaying()
    }
    
    func pauseMusic() {
        savePosition() // 中断時に位置を保存
        musicPlayer?.pause()
        isPlaying = false
        updateNowPlaying()
    }
    
    func stopMusic() {
        musicPlayer?.stop()
        musicPlayer?.currentTime = 0
        UserDefaults.standard.removeObject(forKey: posKey)
        isPlaying = false
        updateNowPlaying()
    }

    // 【復活】エラーの原因となっていた再生位置保存メソッド
    func savePosition() {
        if let player = musicPlayer {
            UserDefaults.standard.set(player.currentTime, forKey: posKey)
        }
    }
    
    private func loadSavedMusicName() {
        if let savedName = UserDefaults.standard.string(forKey: nameKey) {
            self.musicFileName = savedName
        }
    }

    func speak(_ text: String, completion: (() -> Void)? = nil) {
        // 女性が話し始めたらBGMを下げる
        musicPlayer?.setVolume(duckedVolume, fadeDuration: 0.3)
        
        let utterance = AVSpeechUtterance(string: text)
        if let kyoko = AVSpeechSynthesisVoice(language: "ja-JP") {
            utterance.voice = kyoko
        }
        utterance.rate = 0.48
        utterance.pitchMultiplier = 1.15
        utterance.volume = 1.0
        speechCompletion = completion
        synthesizer.speak(utterance)
    }
    
    private var speechCompletion: (() -> Void)?
    
    private func updateNowPlaying() {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: "FlowFace トレーニング",
            MPMediaItemPropertyArtist: musicFileName.isEmpty ? "BGM未選択" : musicFileName,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        if let player = musicPlayer {
            info[MPMediaItemPropertyPlaybackDuration] = player.duration
            info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = player.currentTime
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}

extension AudioManager: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if flag {
            UserDefaults.standard.removeObject(forKey: posKey)
            isPlaying = false
        }
    }
}

extension AudioManager: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        // 話し終わったら音量を戻す
        musicPlayer?.setVolume(normalVolume, fadeDuration: 0.5)
        speechCompletion?()
        speechCompletion = nil
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        musicPlayer?.setVolume(normalVolume, fadeDuration: 0.5)
    }
}
