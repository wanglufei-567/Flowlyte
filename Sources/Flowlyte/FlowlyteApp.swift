import AppKit
import AVFoundation
import SwiftUI

private let flowlyteAccent = Color(red: 0.58, green: 0.74, blue: 0.88)

enum InterfaceLanguage: String, CaseIterable, Identifiable {
    case chinese
    case english

    static let defaultValue: InterfaceLanguage = .chinese

    var id: String { rawValue }

    var label: String {
        switch self {
        case .chinese:
            return "中文"
        case .english:
            return "English"
        }
    }
}

enum SoundCategory: String, CaseIterable, Identifiable {
    case nature
    case indoor
    case focus

    var id: String { rawValue }

    func title(language: InterfaceLanguage) -> String {
        switch (self, language) {
        case (.nature, .chinese): return "自然"
        case (.nature, .english): return "Nature"
        case (.indoor, .chinese): return "室内"
        case (.indoor, .english): return "Indoor"
        case (.focus, .chinese): return "专注"
        case (.focus, .english): return "Focus"
        }
    }
}

enum Soundscape: String, CaseIterable, Identifiable {
    case rain
    case ocean
    case stream
    case forest
    case thunderstorm
    case fireplace
    case wind
    case fan
    case cafe

    var id: String { rawValue }

    var category: SoundCategory {
        switch self {
        case .rain, .ocean, .stream, .forest, .thunderstorm, .wind:
            return .nature
        case .fireplace, .cafe:
            return .indoor
        case .fan:
            return .focus
        }
    }

    var zhName: String {
        switch self {
        case .rain: return "雨天"
        case .ocean: return "海浪"
        case .stream: return "溪流"
        case .forest: return "森林"
        case .thunderstorm: return "雷雨"
        case .fireplace: return "壁炉"
        case .wind: return "风"
        case .fan: return "风扇"
        case .cafe: return "咖啡馆"
        }
    }

    var enName: String {
        switch self {
        case .rain: return "Rain"
        case .ocean: return "Ocean Waves"
        case .stream: return "Stream"
        case .forest: return "Forest"
        case .thunderstorm: return "Thunderstorm"
        case .fireplace: return "Fireplace"
        case .wind: return "Wind"
        case .fan: return "Fan"
        case .cafe: return "Cafe"
        }
    }

    func title(language: InterfaceLanguage) -> String {
        switch language {
        case .chinese:
            return zhName
        case .english:
            return enName
        }
    }

    func subtitle(language: InterfaceLanguage) -> String {
        switch language {
        case .chinese:
            switch self {
            case .rain: return "柔和雨声，屏蔽环境噪音"
            case .ocean: return "深海浪涌，适合放松"
            case .stream: return "轻量水声，持续专注"
            case .forest: return "林间氛围，适合短休"
            case .thunderstorm: return "低沉雷雨，安定背景"
            case .fireplace: return "温暖火焰，夜间放松"
            case .wind: return "开阔风声，清爽留白"
            case .fan: return "稳定机械声，工作专注"
            case .cafe: return "轻微人声，写作办公"
            }
        case .english:
            switch self {
            case .rain: return "Soft rain ambience"
            case .ocean: return "Deep ocean waves"
            case .stream: return "Light water flow"
            case .forest: return "Quiet forest air"
            case .thunderstorm: return "Low storm ambience"
            case .fireplace: return "Cozy fire crackle"
            case .wind: return "Open airy wind"
            case .fan: return "Steady mechanical hum"
            case .cafe: return "Low cafe atmosphere"
            }
        }
    }

    var resourceName: String {
        switch self {
        case .rain: return "rain"
        case .ocean: return "ocean"
        case .stream: return "stream"
        case .forest: return "forest"
        case .thunderstorm: return "thunderstorm"
        case .fireplace: return "fireplace"
        case .wind: return "wind"
        case .fan: return "fan"
        case .cafe: return "cafe"
        }
    }

    var resourceExtension: String { "wav" }
    var backgroundImageName: String { resourceName }

    var systemImage: String {
        switch self {
        case .rain: return "cloud.rain.fill"
        case .ocean: return "wave.3.right"
        case .stream: return "drop.fill"
        case .forest: return "leaf.fill"
        case .thunderstorm: return "cloud.bolt.rain.fill"
        case .fireplace: return "flame.fill"
        case .wind: return "wind"
        case .fan: return "fanblades.fill"
        case .cafe: return "cup.and.saucer.fill"
        }
    }

    var themeColor: Color {
        switch self {
        case .fireplace: return Color(red: 0.78, green: 0.48, blue: 0.26)
        case .cafe: return Color(red: 0.70, green: 0.52, blue: 0.36)
        case .forest, .stream, .wind: return Color(red: 0.48, green: 0.64, blue: 0.58)
        default: return flowlyteAccent
        }
    }

    static let displayOrder: [Soundscape] = [
        .rain,
        .ocean,
        .stream,
        .forest,
        .thunderstorm,
        .wind,
        .fireplace,
        .cafe,
        .fan
    ]

    static func next(after sound: Soundscape, visible: [Soundscape]) -> Soundscape {
        let all = visible.isEmpty ? allCases : visible
        guard let index = all.firstIndex(of: sound) else { return all.first ?? .rain }
        return all[(index + 1) % all.count]
    }

    static func previous(before sound: Soundscape, visible: [Soundscape]) -> Soundscape {
        let all = visible.isEmpty ? allCases : visible
        guard let index = all.firstIndex(of: sound) else { return all.first ?? .rain }
        return all[(index + all.count - 1) % all.count]
    }
}

enum TimerPreset: Int, CaseIterable, Identifiable {
    case fifteen = 15
    case thirty = 30
    case fortyFive = 45
    case sixty = 60

    var id: Int { rawValue }
    var title: String { "\(rawValue) min" }
}

final class AmbientAudioPlayer {
    private var player: AVAudioPlayer?
    private var currentSound: Soundscape?
    private var fadingPlayers: [AVAudioPlayer] = []
    private var targetVolume: Float = 0.58

    func start(sound: Soundscape) throws {
        targetVolume = max(0, min(1, targetVolume))
        if currentSound != sound || player == nil {
            try replacePlayer(sound: sound, shouldPlay: true)
        } else {
            player?.play()
            player?.setVolume(targetVolume, fadeDuration: 0.25)
        }
    }

    func update(sound: Soundscape, shouldPlay: Bool) throws {
        guard currentSound != sound else { return }
        try replacePlayer(sound: sound, shouldPlay: shouldPlay)
    }

    func pause() {
        player?.setVolume(0, fadeDuration: 0.18)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            self?.player?.pause()
            self?.player?.volume = self?.targetVolume ?? 0.58
        }
    }

    func setVolume(_ volume: Float) {
        targetVolume = max(0, min(1, volume))
        player?.setVolume(targetVolume, fadeDuration: 0.08)
    }

    func fadeOutForSessionEnd(duration: TimeInterval) {
        player?.setVolume(0, fadeDuration: duration)
    }

    func stop() {
        player?.setVolume(0, fadeDuration: 0.15)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            self?.player?.stop()
            self?.player?.currentTime = 0
            self?.player?.volume = self?.targetVolume ?? 0.58
        }
    }

    private func replacePlayer(sound: Soundscape, shouldPlay: Bool) throws {
        let nextPlayer = try makePlayer(for: sound)
        nextPlayer.volume = shouldPlay ? 0 : targetVolume

        if let oldPlayer = player {
            oldPlayer.setVolume(0, fadeDuration: 0.28)
            fadingPlayers.append(oldPlayer)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self, weak oldPlayer] in
                oldPlayer?.stop()
                self?.fadingPlayers.removeAll { $0 === oldPlayer }
            }
        }

        player = nextPlayer
        currentSound = sound

        if shouldPlay {
            nextPlayer.play()
            nextPlayer.setVolume(targetVolume, fadeDuration: 0.35)
        }
    }

    private func makePlayer(for sound: Soundscape) throws -> AVAudioPlayer {
        guard let url = Bundle.main.url(
            forResource: sound.resourceName,
            withExtension: sound.resourceExtension
        ) else {
            throw CocoaError(.fileNoSuchFile)
        }

        let audioPlayer = try AVAudioPlayer(contentsOf: url)
        audioPlayer.numberOfLoops = -1
        audioPlayer.prepareToPlay()
        return audioPlayer
    }
}

@MainActor
final class PlayerViewModel: ObservableObject {
    private let sessionEndFadeSeconds = 6
    private let sessionEndFadeDuration: TimeInterval = 6

    @Published var selectedSound: Soundscape {
        didSet {
            persistSelectedSound()
            do {
                try audioPlayer.update(sound: selectedSound, shouldPlay: isPlaying)
            } catch {
                errorMessage = text(.audioUnavailable)
                isPlaying = false
            }
        }
    }

    @Published private(set) var selectedPreset: TimerPreset?
    @Published private(set) var customMinutes: Int
    @Published private(set) var language: InterfaceLanguage

    @Published var visibleSoundIDs: Set<String> {
        didSet {
            if visibleSoundIDs.isEmpty {
                visibleSoundIDs = [selectedSound.rawValue]
            }
            if !visibleSoundIDs.contains(selectedSound.rawValue) {
                selectedSound = visibleSoundscapes.first ?? .rain
            }
            UserDefaults.standard.set(Array(visibleSoundIDs), forKey: DefaultsKey.visibleSounds)
        }
    }

    @Published private(set) var isPlaying = false
    @Published private(set) var remainingSeconds: Int
    @Published var showSettings = false
    @Published var errorMessage: String?
    @Published private(set) var volume: Double

    private let audioPlayer = AmbientAudioPlayer()
    private var timer: Timer?
    private var sessionEndFadeStarted = false

    init() {
        let defaults = UserDefaults.standard
        let rawLanguage = defaults.string(forKey: DefaultsKey.language)
        language = InterfaceLanguage(rawValue: rawLanguage ?? "") ?? .defaultValue

        let initialVisibleIDs: Set<String>
        if let storedIDs = defaults.array(forKey: DefaultsKey.visibleSounds) as? [String], !storedIDs.isEmpty {
            initialVisibleIDs = Set(storedIDs)
        } else {
            initialVisibleIDs = Set(Soundscape.allCases.map(\.rawValue))
        }
        visibleSoundIDs = initialVisibleIDs

        let rawSound = defaults.string(forKey: DefaultsKey.selectedSound)
        var initialSound = Soundscape(rawValue: rawSound ?? "") ?? .rain
        if !initialVisibleIDs.contains(initialSound.rawValue) {
            initialSound = Soundscape.allCases.first { initialVisibleIDs.contains($0.rawValue) } ?? .rain
        }
        selectedSound = initialSound

        let storedMinutes = defaults.integer(forKey: DefaultsKey.customMinutes)
        let initialMinutes: Int
        if let preset = TimerPreset(rawValue: defaults.integer(forKey: DefaultsKey.selectedPreset)) {
            selectedPreset = preset
            initialMinutes = preset.rawValue
            customMinutes = initialMinutes
        } else {
            selectedPreset = .thirty
            initialMinutes = storedMinutes == 0 ? 30 : min(max(storedMinutes, 5), 180)
            customMinutes = initialMinutes
        }

        let storedVolume = defaults.object(forKey: DefaultsKey.volume) as? Double
        volume = storedVolume ?? 0.58
        remainingSeconds = initialMinutes * 60
        audioPlayer.setVolume(Float(volume))
    }

    var visibleSoundscapes: [Soundscape] {
        Soundscape.displayOrder.filter { visibleSoundIDs.contains($0.rawValue) }
    }

    var durationSeconds: Int { max(customMinutes, 5) * 60 }

    var remainingText: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    func togglePlayback() {
        isPlaying ? pause() : play()
    }

    func setTimerPreset(_ preset: TimerPreset) {
        selectedPreset = preset
        customMinutes = preset.rawValue
        persistTimer()
        resetRemainingTime()
    }

    func useCustomTimer() {
        selectedPreset = nil
        persistTimer()
        resetRemainingTime()
    }

    func setCustomMinutes(_ minutes: Int) {
        selectedPreset = nil
        customMinutes = min(max(minutes, 5), 180)
        persistTimer()
        resetRemainingTime()
    }

    func setLanguage(_ language: InterfaceLanguage) {
        self.language = language
        UserDefaults.standard.set(language.rawValue, forKey: DefaultsKey.language)
    }

    func setVolume(_ volume: Double) {
        let clampedVolume = min(max(volume, 0), 1)
        self.volume = clampedVolume
        audioPlayer.setVolume(Float(clampedVolume))
        UserDefaults.standard.set(clampedVolume, forKey: DefaultsKey.volume)
    }

    func select(_ sound: Soundscape) {
        guard visibleSoundIDs.contains(sound.rawValue) else { return }
        selectedSound = sound
    }

    func nextSound() {
        selectedSound = Soundscape.next(after: selectedSound, visible: visibleSoundscapes)
    }

    func previousSound() {
        selectedSound = Soundscape.previous(before: selectedSound, visible: visibleSoundscapes)
    }

    func toggleVisible(_ sound: Soundscape) {
        if visibleSoundIDs.contains(sound.rawValue) {
            if visibleSoundIDs.count > 1 {
                visibleSoundIDs.remove(sound.rawValue)
            }
        } else {
            visibleSoundIDs.insert(sound.rawValue)
        }
    }

    func play() {
        do {
            try audioPlayer.start(sound: selectedSound)
            audioPlayer.setVolume(Float(volume))
            isPlaying = true
            errorMessage = nil
            startTimer()
        } catch {
            errorMessage = text(.playbackUnavailable)
            NSSound.beep()
        }
    }

    func pause() {
        isPlaying = false
        audioPlayer.pause()
        stopTimer()
    }

    func stopAndReset() {
        isPlaying = false
        audioPlayer.stop()
        stopTimer()
        resetRemainingTime()
    }

    func text(_ key: CopyKey) -> String {
        Copy.text(key, language: language)
    }

    func title(for sound: Soundscape) -> String {
        sound.title(language: language)
    }

    func subtitle(for sound: Soundscape) -> String {
        sound.subtitle(language: language)
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard remainingSeconds > 0 else {
            finishSession()
            return
        }

        beginSessionEndFadeIfNeeded()
        remainingSeconds -= 1

        if remainingSeconds <= 0 {
            finishSession()
        }
    }

    private func beginSessionEndFadeIfNeeded() {
        guard isPlaying, !sessionEndFadeStarted, remainingSeconds <= sessionEndFadeSeconds else {
            return
        }
        sessionEndFadeStarted = true
        audioPlayer.fadeOutForSessionEnd(duration: sessionEndFadeDuration)
    }

    private func finishSession() {
        isPlaying = false
        audioPlayer.stop()
        stopTimer()
        resetRemainingTime()
    }

    private func resetRemainingTime() {
        remainingSeconds = durationSeconds
        sessionEndFadeStarted = false
        if isPlaying {
            audioPlayer.setVolume(Float(volume))
        }
    }

    private func persistSelectedSound() {
        UserDefaults.standard.set(selectedSound.rawValue, forKey: DefaultsKey.selectedSound)
    }

    private func persistTimer() {
        UserDefaults.standard.set(selectedPreset?.rawValue ?? 0, forKey: DefaultsKey.selectedPreset)
        UserDefaults.standard.set(customMinutes, forKey: DefaultsKey.customMinutes)
    }
}

private enum DefaultsKey {
    static let language = "flowlyte.language"
    static let visibleSounds = "flowlyte.visibleSounds"
    static let selectedSound = "flowlyte.selectedSound"
    static let selectedPreset = "flowlyte.selectedPreset"
    static let customMinutes = "flowlyte.customMinutes"
    static let volume = "flowlyte.volume"
}

enum CopyKey {
    case appSubtitle
    case settings
    case loopTimer
    case custom
    case visibleSounds
    case language
    case browseSounds
    case playing
    case paused
    case restTitle
    case restMessage
    case done
    case audioUnavailable
    case playbackUnavailable
}

enum Copy {
    static func text(_ key: CopyKey, language: InterfaceLanguage) -> String {
        switch (key, language) {
        case (.appSubtitle, .chinese): return "专注与休息的声音空间"
        case (.appSubtitle, .english): return "Sound spaces for focus and rest"
        case (.settings, .chinese): return "设置"
        case (.settings, .english): return "Settings"
        case (.loopTimer, .chinese): return "循环计时"
        case (.loopTimer, .english): return "Loop timer"
        case (.custom, .chinese): return "自定义"
        case (.custom, .english): return "Custom"
        case (.visibleSounds, .chinese): return "音效"
        case (.visibleSounds, .english): return "Sound Effects"
        case (.language, .chinese): return "界面语言"
        case (.language, .english): return "Language"
        case (.browseSounds, .chinese): return "浏览音景"
        case (.browseSounds, .english): return "Browse Sounds"
        case (.playing, .chinese): return "播放中"
        case (.playing, .english): return "Playing"
        case (.paused, .chinese): return "已暂停"
        case (.paused, .english): return "Paused"
        case (.restTitle, .chinese): return "休息时间到了"
        case (.restTitle, .english): return "Time to rest"
        case (.restMessage, .chinese): return "暂停声音，离开屏幕活动一下"
        case (.restMessage, .english): return "Pause the sound and step away from the screen."
        case (.done, .chinese): return "知道了"
        case (.done, .english): return "OK"
        case (.audioUnavailable, .chinese): return "无法加载音频资源"
        case (.audioUnavailable, .english): return "Audio resource unavailable"
        case (.playbackUnavailable, .chinese): return "无法播放当前音景"
        case (.playbackUnavailable, .english): return "Unable to play this sound"
        }
    }
}

struct VisualEffectBlur: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
    }
}

struct SoundBackgroundView: View {
    let sound: Soundscape

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if let image = backgroundImage(for: sound) {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                } else {
                    LinearGradient(
                        colors: [Color(red: 0.08, green: 0.13, blue: 0.17), sound.themeColor.opacity(0.55)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(width: proxy.size.width, height: proxy.size.height)
                }

                LinearGradient(
                    colors: [
                        Color.black.opacity(0.28),
                        Color.black.opacity(0.18),
                        Color.black.opacity(0.54)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
    }

    private func backgroundImage(for sound: Soundscape) -> NSImage? {
        guard let url = Bundle.main.url(forResource: sound.backgroundImageName, withExtension: "png") else {
            return nil
        }
        return NSImage(contentsOf: url)
    }
}

struct GlassButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .background(
                ZStack {
                    VisualEffectBlur(material: .hudWindow, blendingMode: .withinWindow)
                    Color.white.opacity(configuration.isPressed ? 0.16 : 0.08)
                }
            )
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.white.opacity(0.26), lineWidth: 1))
    }
}

struct FlowlyteVolumeSlider: View {
    @Binding var value: Double
    let tint: Color

    private let trackHeight: CGFloat = 6
    private let thumbSize: CGFloat = 20

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.white.opacity(0.18))
                    .frame(height: trackHeight)

                RoundedRectangle(cornerRadius: 3)
                    .fill(tint)
                    .frame(width: fillWidth(in: proxy.size.width), height: trackHeight)

                Circle()
                    .fill(Color.white)
                    .frame(width: thumbSize, height: thumbSize)
                    .shadow(color: .black.opacity(0.18), radius: 3, x: 0, y: 1)
                    .offset(x: thumbOffset(in: proxy.size.width))
            }
            .frame(height: thumbSize)
            .contentShape(Rectangle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        setVolume(at: gesture.location.x, width: proxy.size.width)
                    }
            )
        }
        .frame(height: thumbSize)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Volume"))
        .accessibilityValue(Text("\(Int(clampedValue * 100))%"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                value = min(clampedValue + 0.05, 1)
            case .decrement:
                value = max(clampedValue - 0.05, 0)
            default:
                break
            }
        }
    }

    private var clampedValue: Double {
        min(max(value, 0), 1)
    }

    private func fillWidth(in width: CGFloat) -> CGFloat {
        max(0, width * CGFloat(clampedValue))
    }

    private func thumbOffset(in width: CGFloat) -> CGFloat {
        min(max(fillWidth(in: width) - thumbSize / 2, 0), max(width - thumbSize, 0))
    }

    private func setVolume(at location: CGFloat, width: CGFloat) {
        guard width > 0 else { return }
        value = min(max(Double(location / width), 0), 1)
    }
}

struct ContentView: View {
    @ObservedObject var viewModel: PlayerViewModel
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                SoundBackgroundView(sound: viewModel.selectedSound)
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
                    .animation(.easeInOut(duration: 0.32), value: viewModel.selectedSound)

                VStack {
                    topBar
                    Spacer()
                    centerPlayer
                    Spacer()
                    bottomControls
                }
                .padding(34)
                .frame(width: proxy.size.width, height: proxy.size.height)

                if viewModel.showSettings {
                    settingsOverlay
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .topTrailing)))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .frame(minWidth: 860, idealWidth: 980, minHeight: 580, idealHeight: 660)
        .gesture(
            DragGesture(minimumDistance: 35)
                .onChanged { value in
                    dragOffset = value.translation.width
                }
                .onEnded { value in
                    if value.translation.width < -80 {
                        viewModel.nextSound()
                    } else if value.translation.width > 80 {
                        viewModel.previousSound()
                    }
                    dragOffset = 0
                }
        )
    }

    private var topBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Flowlyte")
                    .font(.system(size: 22, weight: .semibold))
                Text(viewModel.text(.appSubtitle))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.72))
            }
            .foregroundColor(.white)

            Spacer()

            Button(action: {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                    viewModel.showSettings.toggle()
                }
            }) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(GlassButtonStyle())
            .help(viewModel.text(.settings))
        }
    }

    private var centerPlayer: some View {
        HStack {
            switchButton(systemName: "arrow.left", action: viewModel.previousSound)

            Spacer()

            VStack(spacing: 20) {
                VStack(spacing: 6) {
                    Text(viewModel.title(for: viewModel.selectedSound))
                        .font(.system(size: 56, weight: .light))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(viewModel.subtitle(for: viewModel.selectedSound))
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white.opacity(0.70))
                }

                Button(action: viewModel.togglePlayback) {
                    Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 42, weight: .semibold))
                        .frame(width: 118, height: 118)
                        .padding(.leading, viewModel.isPlaying ? 0 : 6)
                }
                .buttonStyle(GlassButtonStyle())
                .help(viewModel.isPlaying ? viewModel.text(.playing) : viewModel.text(.paused))

                Text(viewModel.isPlaying ? viewModel.text(.playing) : viewModel.text(.paused))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.68))
            }
            .foregroundColor(.white)
            .offset(x: dragOffset * 0.08)
            .animation(.easeOut(duration: 0.16), value: dragOffset)

            Spacer()

            switchButton(systemName: "arrow.right", action: viewModel.nextSound)
        }
    }

    private func switchButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 34, weight: .light))
                .frame(width: 78, height: 78)
        }
        .buttonStyle(PlainButtonStyle())
        .foregroundColor(.white.opacity(0.82))
        .help(viewModel.text(.browseSounds))
    }

    private var bottomControls: some View {
        HStack(spacing: 16) {
            Image(systemName: "speaker.fill")
            FlowlyteVolumeSlider(value: Binding(
                get: { viewModel.volume },
                set: viewModel.setVolume
            ), tint: viewModel.selectedSound.themeColor)
                .frame(maxWidth: 420)
            Image(systemName: "speaker.wave.2.fill")
            Text(viewModel.remainingText)
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .frame(width: 70, alignment: .trailing)
        }
        .foregroundColor(.white.opacity(0.82))
        .frame(maxWidth: 640)
    }

    private var settingsOverlay: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.opacity(0.001)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        viewModel.showSettings = false
                    }
                }

            SettingsPanel(viewModel: viewModel)
                .frame(width: 340, height: 472)
                .padding(.top, 92)
                .padding(.trailing, 16)
        }
    }
}

struct SettingsPanel: View {
    @ObservedObject var viewModel: PlayerViewModel

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 18) {
                Text(viewModel.text(.settings))
                    .font(.system(size: 21, weight: .semibold))

                timerSection
                Divider().background(Color.white.opacity(0.25))
                soundVisibilitySection
                Divider().background(Color.white.opacity(0.25))
                languageSection
            }
            .padding(22)
        }
        .foregroundColor(.white)
        .background(
            ZStack {
                VisualEffectBlur(material: .hudWindow, blendingMode: .withinWindow)
                Color.black.opacity(0.18)
            }
        )
        .cornerRadius(20)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.20), lineWidth: 1))
        .shadow(color: .black.opacity(0.22), radius: 24, x: 0, y: 16)
    }

    private var timerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(viewModel.text(.loopTimer))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.78))

            HStack(spacing: 0) {
                ForEach(TimerPreset.allCases) { preset in
                    Button(action: { viewModel.setTimerPreset(preset) }) {
                        Text(preset.title)
                            .font(.system(size: 12, weight: .semibold))
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                    .foregroundColor(.white)
                    .background(viewModel.selectedPreset == preset ? viewModel.selectedSound.themeColor.opacity(0.68) : Color.white.opacity(0.05))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.18), lineWidth: 1))

            HStack {
                Button(action: viewModel.useCustomTimer) {
                    Text(viewModel.text(.custom))
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .background(viewModel.selectedPreset == nil ? viewModel.selectedSound.themeColor.opacity(0.72) : Color.white.opacity(0.08))
                .cornerRadius(8)

                Stepper(value: Binding(
                    get: { viewModel.customMinutes },
                    set: viewModel.setCustomMinutes
                ), in: 5...180, step: 5) {
                    Text("\(viewModel.customMinutes) min")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                }
            }
        }
    }

    private var soundVisibilitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(viewModel.text(.visibleSounds))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.78))

            VStack(alignment: .leading, spacing: 10) {
                ForEach(SoundCategory.allCases) { category in
                    let sounds = sounds(for: category)

                    if !sounds.isEmpty {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(category.title(language: viewModel.language))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white.opacity(0.50))

                            LazyVGrid(columns: soundChipColumns, spacing: 8) {
                                ForEach(sounds) { sound in
                                    let isSelected = viewModel.visibleSoundIDs.contains(sound.rawValue)

                                    SoundEffectChip(
                                        sound: sound,
                                        title: viewModel.title(for: sound),
                                        isSelected: isSelected,
                                        isLocked: isSelected && viewModel.visibleSoundIDs.count == 1,
                                        language: viewModel.language
                                    ) {
                                        viewModel.toggleVisible(sound)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var soundChipColumns: [GridItem] {
        [
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8)
        ]
    }

    private func sounds(for category: SoundCategory) -> [Soundscape] {
        Soundscape.displayOrder.filter { $0.category == category }
    }

    private var languageSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(viewModel.text(.language))
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.78))

            HStack(spacing: 0) {
                ForEach(InterfaceLanguage.allCases) { language in
                    Button(action: { viewModel.setLanguage(language) }) {
                        Text(language.label)
                            .font(.system(size: 12, weight: .semibold))
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                    .foregroundColor(.white)
                    .background(viewModel.language == language ? viewModel.selectedSound.themeColor.opacity(0.70) : Color.white.opacity(0.05))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.18), lineWidth: 1))
        }
    }
}

struct SoundEffectChip: View {
    let sound: Soundscape
    let title: String
    let isSelected: Bool
    let isLocked: Bool
    let language: InterfaceLanguage
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: sound.systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 17)
                    .foregroundColor(isSelected ? sound.themeColor : .white.opacity(0.70))

                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 4)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(isSelected ? flowlyteAccent : .white.opacity(0.32))
            }
            .padding(.horizontal, 10)
            .frame(height: 34)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Color.white.opacity(0.16) : Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? flowlyteAccent.opacity(0.62) : Color.white.opacity(0.12), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(PlainButtonStyle())
        .foregroundColor(isSelected ? .white : .white.opacity(0.74))
        .opacity(isLocked ? 0.74 : 1)
        .help(sound.subtitle(language: language))
    }
}

struct StatusPopoverView: View {
    @ObservedObject var viewModel: PlayerViewModel

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                SoundThumb(sound: viewModel.selectedSound)
                    .frame(width: 62, height: 62)
                    .cornerRadius(12)

                VStack(alignment: .leading, spacing: 5) {
                    Text(viewModel.title(for: viewModel.selectedSound))
                        .font(.system(size: 18, weight: .semibold))
                    Text(viewModel.subtitle(for: viewModel.selectedSound))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.68))
                        .lineLimit(1)
                }

                Spacer()
            }

            HStack(spacing: 24) {
                popoverIconButton("backward.end", action: viewModel.previousSound)
                Button(action: viewModel.togglePlayback) {
                    Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 22, weight: .bold))
                        .frame(width: 58, height: 58)
                        .padding(.leading, viewModel.isPlaying ? 0 : 4)
                }
                .buttonStyle(GlassButtonStyle())
                popoverIconButton("forward.end", action: viewModel.nextSound)
            }

            HStack(spacing: 12) {
                Image(systemName: "speaker.fill")
                FlowlyteVolumeSlider(value: Binding(
                    get: { viewModel.volume },
                    set: viewModel.setVolume
                ), tint: viewModel.selectedSound.themeColor)
                Image(systemName: "speaker.wave.2.fill")
            }
        }
        .foregroundColor(.white)
        .padding(18)
        .frame(width: 300)
        .background(
            ZStack {
                VisualEffectBlur(material: .hudWindow, blendingMode: .behindWindow)
                Color.black.opacity(0.18)
            }
        )
    }

    private func popoverIconButton(_ systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 20, weight: .semibold))
                .frame(width: 40, height: 40)
        }
        .buttonStyle(PlainButtonStyle())
        .foregroundColor(.white)
    }
}

struct SoundThumb: View {
    let sound: Soundscape

    var body: some View {
        ZStack {
            SoundBackgroundView(sound: sound)
            Color.black.opacity(0.22)
            Image(systemName: sound.systemImage)
                .font(.system(size: 25, weight: .semibold))
                .foregroundColor(.white)
        }
        .clipped()
    }
}

final class StatusBarController: NSObject, NSPopoverDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()
    private weak var viewModel: PlayerViewModel?
    private var globalOutsideClickMonitor: Any?
    private var localOutsideClickMonitor: Any?

    init(viewModel: PlayerViewModel) {
        self.viewModel = viewModel
        super.init()

        if let button = statusItem.button {
            button.image = Self.makeStatusIcon()
            button.action = #selector(togglePopover(_:))
            button.target = self
        }

        popover.behavior = .transient
        popover.delegate = self
        popover.contentSize = NSSize(width: 300, height: 205)
        popover.contentViewController = NSHostingController(
            rootView: StatusPopoverView(viewModel: viewModel)
        )
    }

    private static func makeStatusIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size)
        image.lockFocus()
        NSColor.black.setStroke()

        let landscapeLine = NSBezierPath()
        landscapeLine.lineWidth = 2.0
        landscapeLine.lineCapStyle = .round
        landscapeLine.lineJoinStyle = .round
        landscapeLine.move(to: NSPoint(x: 2.0, y: 6.9))
        landscapeLine.curve(
            to: NSPoint(x: 8.9, y: 6.8),
            controlPoint1: NSPoint(x: 4.1, y: 8.0),
            controlPoint2: NSPoint(x: 6.5, y: 4.9)
        )
        landscapeLine.curve(
            to: NSPoint(x: 16.0, y: 6.9),
            controlPoint1: NSPoint(x: 11.3, y: 8.6),
            controlPoint2: NSPoint(x: 13.8, y: 8.0)
        )
        landscapeLine.stroke()

        let soundBars: [(x: CGFloat, y1: CGFloat, y2: CGFloat, width: CGFloat)] = [
            (5.2, 10.0, 11.0, 1.5),
            (7.1, 9.5, 12.7, 1.6),
            (9.0, 8.9, 14.0, 1.9),
            (10.9, 9.5, 12.7, 1.6),
            (12.8, 10.0, 11.0, 1.5)
        ]

        for bar in soundBars {
            let path = NSBezierPath()
            path.lineWidth = bar.width
            path.lineCapStyle = .round
            path.move(to: NSPoint(x: bar.x, y: bar.y1))
            path.line(to: NSPoint(x: bar.x, y: bar.y2))
            path.stroke()
        }

        image.unlockFocus()
        image.isTemplate = true
        image.accessibilityDescription = "Flowlyte"
        return image
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            startOutsideClickMonitor()
        }
    }

    func popoverDidClose(_ notification: Notification) {
        stopOutsideClickMonitor()
    }

    private func startOutsideClickMonitor() {
        stopOutsideClickMonitor()

        globalOutsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.popover.performClose(nil)
        }

        localOutsideClickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self, self.popover.isShown else { return event }
            if let popoverWindow = self.popover.contentViewController?.view.window, event.window === popoverWindow {
                return event
            }
            self.popover.performClose(nil)
            return event
        }
    }

    private func stopOutsideClickMonitor() {
        if let globalOutsideClickMonitor {
            NSEvent.removeMonitor(globalOutsideClickMonitor)
            self.globalOutsideClickMonitor = nil
        }

        if let localOutsideClickMonitor {
            NSEvent.removeMonitor(localOutsideClickMonitor)
            self.localOutsideClickMonitor = nil
        }
    }

    deinit {
        stopOutsideClickMonitor()
        NSStatusBar.system.removeStatusItem(statusItem)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?

    func configure(with viewModel: PlayerViewModel) {
        guard statusBarController == nil else { return }
        statusBarController = StatusBarController(viewModel: viewModel)
    }
}

@main
struct FlowlyteApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var viewModel = PlayerViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .onAppear {
                    appDelegate.configure(with: viewModel)
                }
        }
        .windowStyle(HiddenTitleBarWindowStyle())
    }
}
