import re
import unittest
import wave
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
APP_SOURCE = ROOT / "Sources" / "Flowlyte" / "FlowlyteApp.swift"
BUILD_RELEASE_SCRIPT = ROOT / "tools" / "scripts" / "build_release.sh"
PROCESS_AUDIO_SCRIPT = ROOT / "tools" / "scripts" / "process_audio_assets.py"
README = ROOT / "README.md"
VISUAL_SCRIPT = ROOT / "tools" / "scripts" / "generate_visual_assets.py"
THIRD_PARTY_NOTICES = ROOT / "THIRD_PARTY_NOTICES.md"
APP_ICON_SOURCE_IN_CATALOG = ROOT / "Sources" / "Flowlyte" / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "icon-source.png"
APP_AUDIO_DIR = ROOT / "Sources" / "Flowlyte" / "Resources" / "Audio"
PRODUCT_SPEC = ROOT / "docs" / "specs" / "flowlyte-v0.1.md"


class FlowlyteProjectTests(unittest.TestCase):
    def test_repository_uses_clear_engineering_directory_layout(self):
        self.assertTrue((ROOT / "Sources" / "Flowlyte" / "FlowlyteApp.swift").is_file())
        self.assertTrue((ROOT / "Sources" / "Flowlyte" / "Resources" / "Audio").is_dir())
        self.assertTrue((ROOT / "tools" / "scripts" / "build_release.sh").is_file())
        self.assertTrue((ROOT / "tools" / "scripts" / "create_dmg.sh").is_file())
        self.assertTrue(PRODUCT_SPEC.is_file())

        self.assertFalse((ROOT / "Flowlyte").exists())
        self.assertFalse((ROOT / "scripts").exists())
        self.assertFalse((ROOT / "sounds").exists())
        self.assertFalse((ROOT / "Resources" / "Screenshots").exists())

    def test_local_conversation_and_source_assets_are_ignored(self):
        gitignore = (ROOT / ".gitignore").read_text()
        self.assertIn("_local/", gitignore)
        self.assertIn(".build/", gitignore)
        self.assertIn("dist/", gitignore)
        self.assertIn("__pycache__/", gitignore)
        self.assertIn("*.pyc", gitignore)

    def test_soundscape_catalog_contains_nine_offline_themes(self):
        source = APP_SOURCE.read_text()
        enum_body = re.search(r"enum Soundscape:.*?\{(.*?)\n    var id:", source, re.S).group(1)
        cases = []
        for line in enum_body.splitlines():
            line = line.strip()
            if not line.startswith("case "):
                continue
            cases.extend(item.strip() for item in line.removeprefix("case ").split(","))

        self.assertEqual(cases, [
            "rain",
            "ocean",
            "stream",
            "forest",
            "thunderstorm",
            "fireplace",
            "wind",
            "fan",
            "cafe",
        ])

    def test_soundscape_display_order_matches_settings_group_order(self):
        source = APP_SOURCE.read_text()
        display_order_body = re.search(r"static let displayOrder: \[Soundscape\] = \[(.*?)\n    \]", source, re.S).group(1)
        display_order = re.findall(r"\.([A-Za-z]+)", display_order_body)
        self.assertEqual(display_order, [
            "rain",
            "ocean",
            "stream",
            "forest",
            "thunderstorm",
            "wind",
            "fireplace",
            "cafe",
            "fan",
        ])
        self.assertIn("Soundscape.displayOrder.filter { visibleSoundIDs.contains($0.rawValue) }", source)
        self.assertIn("Soundscape.displayOrder.filter { $0.category == category }", source)

    def test_audio_generator_has_been_removed(self):
        self.assertFalse((ROOT / "scripts" / "generate_audio_assets.py").exists())

    def test_audio_processing_script_uses_ffmpeg_and_project_source_mapping(self):
        script = PROCESS_AUDIO_SCRIPT.read_text()
        self.assertIn('FFMPEG = shutil.which("ffmpeg")', script)
        self.assertIn('"_local/project-inputs/audio-sources/cafe-noise.mp3": "cafe"', script)
        self.assertIn('"_local/project-inputs/audio-sources/chimney-fire.wav": "fireplace"', script)
        self.assertIn('"_local/project-inputs/audio-sources/flowing-water.mp3": "stream"', script)
        self.assertIn('"_local/project-inputs/audio-sources/forest-bird.mp3": "forest"', script)
        self.assertIn('"_local/project-inputs/audio-sources/light-rain-in-a-field-of-bananas-trees.wav": "rain"', script)
        self.assertIn('"_local/project-inputs/audio-sources/my-room-and-its-noisy-fan.mp3": "fan"', script)
        self.assertIn('"_local/project-inputs/audio-sources/oceanwavescrushing.wav": "ocean"', script)
        self.assertIn('"_local/project-inputs/audio-sources/rain-and-thunder.mp3": "thunderstorm"', script)
        self.assertIn('"_local/project-inputs/audio-sources/wind-grass.mp3": "wind"', script)
        self.assertNotIn('"_local/project-inputs/audio-sources/field-ambience-szelestamas.flac": "wind"', script)
        self.assertNotIn('"_local/project-inputs/audio-sources/railway-train.mp3": "train"', script)
        self.assertNotIn('"_local/project-inputs/audio-sources/wind-with-birds-singing.mp3": "wind"', script)
        self.assertNotIn('"pink-noise"', script)
        self.assertNotIn('"brown-noise"', script)
        self.assertNotIn("POST_FILTERS", script)
        self.assertNotIn("normalize_for_background", script)
        self.assertNotIn("acompressor", script)
        self.assertNotIn("alimiter", script)

    def test_audio_processing_script_writes_only_app_assets(self):
        script = PROCESS_AUDIO_SCRIPT.read_text()
        self.assertIn("Sources/Flowlyte/Resources/Audio", script)
        self.assertIn("write_app_asset", script)
        self.assertIn("choose_segment", script)
        self.assertIn("crossfade_tail_to_head", script)
        self.assertIn("endpoint_match", script)
        self.assertNotIn("MASTER_DIR", script)
        self.assertNotIn("processed-masters", script)
        self.assertNotIn("processing-report", script)

    def test_release_build_does_not_regenerate_audio_assets(self):
        script = BUILD_RELEASE_SCRIPT.read_text()
        self.assertNotIn("generate_audio_assets.py", script)
        self.assertIn("Sources/Flowlyte/Resources/Audio/${audio_file}", script)

    def test_release_build_does_not_mutate_project_resources(self):
        script = BUILD_RELEASE_SCRIPT.read_text()
        self.assertNotIn("generate_visual_assets.py", script)
        self.assertIn("Sources/Flowlyte/Resources/Assets.xcassets/AppIcon.appiconset/${icon_file}", script)

    def test_release_build_ad_hoc_signs_app_bundle(self):
        script = BUILD_RELEASE_SCRIPT.read_text()
        self.assertIn('codesign --force --deep --sign - "${APP_DEST}"', script)

    def test_packaged_app_audio_uses_expected_wav_format(self):
        for name in [
            "rain",
            "ocean",
            "stream",
            "forest",
            "thunderstorm",
            "fireplace",
            "wind",
            "fan",
            "cafe",
        ]:
            path = APP_AUDIO_DIR / f"{name}.wav"
            with wave.open(str(path), "rb") as audio:
                self.assertEqual(audio.getframerate(), 22050)
                self.assertEqual(audio.getnchannels(), 1)
                self.assertEqual(audio.getsampwidth(), 2)
                duration = audio.getnframes() / audio.getframerate()

            self.assertGreater(duration, 1.0)

    def test_default_language_is_chinese_only_english_is_alternative(self):
        source = APP_SOURCE.read_text()
        self.assertIn("enum InterfaceLanguage", source)
        self.assertIn("case chinese", source)
        self.assertIn("case english", source)
        self.assertIn("static let defaultValue: InterfaceLanguage = .chinese", source)
        self.assertNotIn("bilingual", source.lower())

    def test_settings_copy_uses_sound_effects_label(self):
        source = APP_SOURCE.read_text()
        self.assertIn('case (.visibleSounds, .chinese): return "音效"', source)
        self.assertNotIn('return "可见音景"', source)

    def test_settings_actions_avoid_nested_published_observers(self):
        source = APP_SOURCE.read_text()
        self.assertIn("@MainActor\nfinal class PlayerViewModel", source)
        self.assertIn("func setTimerPreset(_ preset: TimerPreset)", source)
        self.assertIn("func useCustomTimer()", source)
        self.assertIn("func setCustomMinutes(_ minutes: Int)", source)
        self.assertIn("func setLanguage(_ language: InterfaceLanguage)", source)
        self.assertIn("Button(action: { viewModel.setTimerPreset(preset) })", source)
        self.assertIn("Button(action: { viewModel.setLanguage(language) })", source)
        self.assertNotIn("Button(action: { viewModel.selectedPreset = preset })", source)
        self.assertNotIn("Button(action: { viewModel.language = language })", source)

    def test_production_timer_presets_do_not_include_temporary_one_minute_option(self):
        source = APP_SOURCE.read_text()
        timer_preset = source[source.index("enum TimerPreset"):source.index("final class AmbientAudioPlayer")]
        self.assertNotIn("case one = 1", timer_preset)
        self.assertIn('var title: String { "\\(rawValue) min" }', timer_preset)

    def test_settings_sound_effects_use_compact_grouped_chips(self):
        source = APP_SOURCE.read_text()
        chip_body = source[source.index("struct SoundEffectChip"):source.index("struct StatusPopoverView")]
        self.assertIn("struct SoundEffectChip: View", source)
        self.assertIn("ForEach(SoundCategory.allCases)", source)
        self.assertIn("category.title(language: viewModel.language)", source)
        self.assertIn("Image(systemName: sound.systemImage)", source)
        self.assertIn('Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")', source)
        self.assertIn(".foregroundColor(isSelected ? flowlyteAccent : .white.opacity(0.32))", chip_body)
        self.assertNotIn(".foregroundColor(isSelected ? sound.themeColor : .white.opacity(0.32))", chip_body)
        self.assertIn(".stroke(isSelected ? flowlyteAccent.opacity(0.62) : Color.white.opacity(0.12), lineWidth: 1)", chip_body)
        self.assertNotIn(".stroke(isSelected ? sound.themeColor.opacity(0.62) : Color.white.opacity(0.12), lineWidth: 1)", chip_body)
        self.assertIn("viewModel.visibleSoundIDs.count == 1", source)
        self.assertNotIn(".toggleStyle(CheckboxToggleStyle())", source)

    def test_settings_overlay_dismisses_outside_and_scrolls_panel_content(self):
        source = APP_SOURCE.read_text()
        self.assertIn("Color.black.opacity(0.001)", source)
        self.assertIn(".contentShape(Rectangle())", source)
        self.assertIn("viewModel.showSettings = false", source)
        self.assertIn("SettingsPanel(viewModel: viewModel)", source)
        self.assertIn(".frame(width: 340, height: 472)", source)
        self.assertIn(".padding(.top, 92)", source)
        self.assertNotIn(".padding(.top, 66)", source)
        self.assertIn("ScrollView(.vertical, showsIndicators: true)", source)

    def test_segmented_controls_use_full_rectangular_hit_targets(self):
        source = APP_SOURCE.read_text()
        timer_section = source[source.index("private var timerSection"):source.index("private var soundVisibilitySection")]
        language_section = source[source.index("private var languageSection"):source.index("struct SoundEffectChip")]
        self.assertIn(".frame(maxWidth: .infinity, minHeight:", timer_section)
        self.assertIn(".contentShape(Rectangle())", timer_section)
        self.assertIn(".frame(maxWidth: .infinity, minHeight:", language_section)
        self.assertIn(".contentShape(Rectangle())", language_section)

    def test_custom_timer_stepper_remains_enabled_and_switches_to_custom(self):
        source = APP_SOURCE.read_text()
        timer_section = source[source.index("private var timerSection"):source.index("private var soundVisibilitySection")]
        init_body = source[source.index("init()"):source.index("var visibleSoundscapes")]
        set_custom_body = re.search(r"func setCustomMinutes\(_ minutes: Int\).*?\n    \}", source, re.S).group(0)
        duration_line = re.search(r"var durationSeconds: Int \{.*?\}", source).group(0)
        self.assertIn("Stepper(value: Binding(", timer_section)
        self.assertIn("set: viewModel.setCustomMinutes", timer_section)
        self.assertIn("in: 5...180, step: 5", timer_section)
        self.assertIn("min(max(storedMinutes, 5), 180)", init_body)
        self.assertIn("max(customMinutes, 5) * 60", duration_line)
        self.assertIn("selectedPreset = nil", set_custom_body)
        self.assertIn("min(max(minutes, 5), 180)", set_custom_body)
        self.assertNotIn(".disabled(viewModel.selectedPreset != nil)", timer_section)
        self.assertNotIn(".opacity(viewModel.selectedPreset == nil ? 1 : 0.55)", timer_section)
        self.assertNotIn("in: 1...180", timer_section)
        self.assertNotIn("min(max(minutes, 1), 180)", set_custom_body)

    def test_volume_slider_uses_explicit_setter_without_published_self_write(self):
        source = APP_SOURCE.read_text()
        view_model_section = source[source.index("@MainActor\nfinal class PlayerViewModel"):source.index("private enum DefaultsKey")]
        bottom_controls = source[source.index("private var bottomControls"):source.index("private var settingsOverlay")]
        status_popover = source[source.index("struct StatusPopoverView"):source.index("struct SoundThumb")]
        custom_slider_start = source.find("struct FlowlyteVolumeSlider")
        custom_slider = "" if custom_slider_start == -1 else source[custom_slider_start:source.index("struct ContentView")]
        self.assertIn("@Published private(set) var volume: Double", view_model_section)
        self.assertIn("func setVolume(_ volume: Double)", view_model_section)
        self.assertNotIn("@Published var volume: Double {\n        didSet", view_model_section)
        self.assertNotIn("volume = min(max(volume, 0), 1)", view_model_section)
        self.assertIn("Binding(\n                    get: { viewModel.volume },\n                    set: viewModel.setVolume\n                )", source)
        self.assertIn("struct FlowlyteVolumeSlider", source)
        self.assertIn("RoundedRectangle(cornerRadius: 3)", custom_slider)
        self.assertIn(".fill(tint)", custom_slider)
        self.assertIn("DragGesture(minimumDistance: 0)", custom_slider)
        self.assertIn("FlowlyteVolumeSlider(", bottom_controls)
        self.assertIn("FlowlyteVolumeSlider(", status_popover)
        self.assertNotRegex(bottom_controls, r"(?m)^\s+Slider\(value:")
        self.assertNotRegex(status_popover, r"(?m)^\s+Slider\(value:")
        self.assertNotIn("Slider(value: $viewModel.volume", source)

    def test_player_bottom_controls_do_not_show_progress_bar(self):
        source = APP_SOURCE.read_text()
        bottom_controls = source[source.index("private var bottomControls"):source.index("private var settingsOverlay")]
        self.assertNotIn("ProgressView", bottom_controls)
        self.assertNotIn("viewModel.progress", bottom_controls)
        self.assertNotIn("var progress: Double", source)

    def test_timer_completion_fades_audio_and_pauses_without_alert(self):
        source = APP_SOURCE.read_text()
        tick_body = re.search(r"private func tick\(\).*?\n    \}", source, re.S).group(0)
        finish_body = re.search(r"private func finishSession\(\).*?\n    \}", source, re.S).group(0)
        reset_body = re.search(r"private func resetRemainingTime\(\).*?\n    \}", source, re.S).group(0)
        fade_match = re.search(r"func fadeOutForSessionEnd\(duration: TimeInterval\).*?\n    \}", source, re.S)
        fade_method = "" if fade_match is None else fade_match.group(0)
        set_volume_body = re.search(r"func setVolume\(_ volume: Double\).*?\n    \}", source, re.S).group(0)
        self.assertIn("finishSession()", tick_body)
        self.assertIn("remainingSeconds -= 1", tick_body)
        self.assertIn("if remainingSeconds <= 0", tick_body)
        self.assertIn("beginSessionEndFadeIfNeeded()", tick_body)
        self.assertIn("audioPlayer.fadeOutForSessionEnd(duration: sessionEndFadeDuration)", source)
        self.assertIn("sessionEndFadeStarted = true", source)
        self.assertIn("isPlaying = false", finish_body)
        self.assertIn("audioPlayer.stop()", finish_body)
        self.assertIn("stopTimer()", finish_body)
        self.assertIn("resetRemainingTime()", finish_body)
        self.assertIn("sessionEndFadeStarted = false", reset_body)
        self.assertIn("player?.setVolume(0, fadeDuration: duration)", fade_method)
        self.assertIn("audioPlayer.setVolume(Float(clampedVolume))", set_volume_body)
        self.assertNotIn("showRestReminder", source)
        self.assertNotIn(".alert(isPresented:", source)
        self.assertNotIn("sendRestReminder", source)

    def test_readme_documents_nine_built_in_soundscapes(self):
        readme = README.read_text()
        self.assertNotIn("8 built-in soundscapes", readme)
        self.assertRegex(readme, r"9 built-in soundscapes|9 个内置音景")
        self.assertNotIn("Train", readme)
        self.assertNotIn("火车", readme)
        self.assertNotIn("Pink Noise", readme)
        self.assertNotIn("Brown Noise", readme)
        self.assertIn("默认中文", readme)

    def test_product_spec_records_release_boundaries(self):
        spec = PRODUCT_SPEC.read_text()
        self.assertIn("Flowlyte v0.1 Spec", spec)
        self.assertIn("Default language is Chinese", spec)
        self.assertIn("The user-facing download asset is the DMG file", spec)
        self.assertIn("The first release intentionally excludes Train, Pink Noise, Brown Noise, and White Noise", spec)
        self.assertIn("codesign --verify --deep --strict", spec)

    def test_generated_noise_soundscapes_have_been_removed(self):
        source = APP_SOURCE.read_text()
        readme = README.read_text()
        build_script = BUILD_RELEASE_SCRIPT.read_text()
        project = (ROOT / "Flowlyte.xcodeproj" / "project.pbxproj").read_text()

        for token in ["pinkNoise", "brownNoise", "pink-noise", "brown-noise", "Pink Noise", "Brown Noise"]:
            self.assertNotIn(token, source)
            self.assertNotIn(token, readme)
            self.assertNotIn(token, build_script)
            self.assertNotIn(token, project)
        self.assertFalse((APP_AUDIO_DIR / "pink-noise.wav").exists())
        self.assertFalse((APP_AUDIO_DIR / "brown-noise.wav").exists())

    def test_docs_do_not_describe_app_audio_as_generated_by_placeholder_script(self):
        readme = README.read_text()
        self.assertNotIn("音频由本地脚本生成后作为 WAV 循环文件本地打包", readme)
        self.assertIn("process_audio_assets.py", readme)
        self.assertIn("ffmpeg", readme)
        self.assertNotIn("THIRD_PARTY_NOTICES.md", readme)
        self.assertFalse(THIRD_PARTY_NOTICES.exists())

    def test_menu_bar_icon_uses_project_minimal_template_art(self):
        source = APP_SOURCE.read_text()
        self.assertIn("makeStatusIcon()", source)
        self.assertIn("image.isTemplate = true", source)
        self.assertIn("let landscapeLine = NSBezierPath()", source)
        self.assertIn("for bar in soundBars", source)
        self.assertNotIn('NSImage(systemSymbolName: "waveform.circle"', source)
        self.assertNotIn("appendArc(", source)

    def test_menu_bar_popover_stays_compact_and_does_not_raise_main_window(self):
        source = APP_SOURCE.read_text()
        self.assertIn("popover.contentSize = NSSize(width: 300, height: 205)", source)
        toggle_body = re.search(r"@objc private func togglePopover.*?\n    \}", source, re.S).group(0)
        self.assertNotIn("NSApp.activate", toggle_body)
        self.assertIn("startOutsideClickMonitor()", source)
        self.assertIn("stopOutsideClickMonitor()", source)

    def test_menu_bar_popover_uses_switch_icons_for_sound_changes(self):
        source = APP_SOURCE.read_text()
        popover_body = re.search(r"struct StatusPopoverView: View.*?\nstruct SoundThumb", source, re.S).group(0)
        self.assertIn('popoverIconButton("backward.end", action: viewModel.previousSound)', popover_body)
        self.assertIn('popoverIconButton("forward.end", action: viewModel.nextSound)', popover_body)
        self.assertNotIn('popoverIconButton("arrow.left"', popover_body)
        self.assertNotIn('popoverIconButton("arrow.right"', popover_body)
        self.assertNotIn("Button(action: onBrowse)", popover_body)
        self.assertNotIn("Text(viewModel.text(.browseSounds))", popover_body)
        self.assertNotIn("var onBrowse", popover_body)

    def test_visual_generator_does_not_add_unreferenced_icon_source_to_catalog(self):
        script = VISUAL_SCRIPT.read_text()
        self.assertNotIn('os.path.join(ICON_DIR, "icon-source.png")', script)
        self.assertFalse(APP_ICON_SOURCE_IN_CATALOG.exists())


if __name__ == "__main__":
    unittest.main()
