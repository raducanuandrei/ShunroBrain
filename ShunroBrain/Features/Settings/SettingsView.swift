import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(LanguageManager.self) private var languageManager
    @Environment(ShunroStore.self) private var store

    @AppStorage("shunro_haptics_enabled") private var hapticsEnabled: Bool = true
    @AppStorage("shunro_sound_enabled") private var soundEnabled: Bool = true
    @AppStorage("shunro_music_enabled") private var musicEnabled: Bool = true
    @AppStorage("shunro_selected_track") private var selectedTrackID: String = "auto"
    @AppStorage("shunro_reminder_enabled") private var reminderEnabled: Bool = false
    @AppStorage("shunro_reminder_hour") private var reminderHour: Int = 9
    @AppStorage("shunro_reminder_minute") private var reminderMinute: Int = 0

    @State private var reminderDate: Date = Date()

    private var lang: AppLanguage { languageManager.current }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: ShunroSpacing.lg) {
                    languageCard
                    preferencesCard
                    privacyCard

                    Text(L10n.t(.aboutFooter, lang))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(ShunroColor.subtleText)
                        .padding(.top, 4)
                }
                .padding(ShunroSpacing.lg)
            }
            .background(ShunroColor.washi.ignoresSafeArea())
            .navigationTitle(L10n.t(.settingsTitle, lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t(.done, lang)) {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(ShunroColor.vermilion)
                }
            }
            .onAppear {
                var comps = DateComponents()
                comps.hour = reminderHour
                comps.minute = reminderMinute
                reminderDate = Calendar.current.date(from: comps) ?? Date()
            }
        }
    }

    private var languageCard: some View {
        ShunroCard(padding: 16, cornerRadius: ShunroRadius.md) {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.t(.languageSection, lang).uppercased())
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(ShunroColor.muted)

                let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
                LazyVGrid(columns: cols, spacing: 8) {
                    ForEach(AppLanguage.allCases) { option in
                        let selected = languageManager.current == option
                        Button {
                            HapticsEngine.tap()
                            languageManager.current = option
                            rescheduleReminderIfActive()
                        } label: {
                            HStack {
                                Text(option.nativeName)
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 15))
                                }
                            }
                            .foregroundStyle(selected ? Color.white : ShunroColor.sumi)
                            .padding(.horizontal, 12)
                            .frame(height: 44)
                            .background(selected ? ShunroColor.sumi : ShunroColor.washi)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(ShunroPressButtonStyle())
                    }
                }
            }
        }
    }

    private var preferencesCard: some View {
        ShunroCard(padding: 16, cornerRadius: ShunroRadius.md) {
            VStack(alignment: .leading, spacing: 14) {
                Text(L10n.t(.preferencesSection, lang).uppercased())
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(ShunroColor.muted)

                Toggle(isOn: $hapticsEnabled) {
                    Text(L10n.t(.hapticsToggle, lang))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(ShunroColor.sumi)
                }
                .tint(ShunroColor.vermilion)

                Divider().overlay(ShunroColor.hairline)

                Toggle(isOn: $soundEnabled) {
                    Text(L10n.t(.soundToggle, lang))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(ShunroColor.sumi)
                }
                .tint(ShunroColor.vermilion)
                .onChange(of: soundEnabled) { _, newValue in
                    if newValue {
                        ZenSoundEngine.shared.playWoodTap()
                    }
                }

                Divider().overlay(ShunroColor.hairline)

                Toggle(isOn: $musicEnabled) {
                    Text(L10n.t(.musicToggle, lang))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(ShunroColor.sumi)
                }
                .tint(ShunroColor.vermilion)
                .onChange(of: musicEnabled) { _, _ in
                    ZenSoundEngine.shared.syncAmbientPlayback()
                }

                if musicEnabled, !ZenSoundEngine.shared.availableBundledTracks.isEmpty {
                    HStack {
                        Text(L10n.t(.soundtrackLabel, lang))
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(ShunroColor.muted)
                        Spacer()
                        Picker(L10n.t(.soundtrackLabel, lang), selection: $selectedTrackID) {
                            Text(L10n.t(.soundtrackAuto, lang)).tag("auto")
                            ForEach(ZenSoundEngine.shared.availableBundledTracks) { track in
                                Text(track.title(lang)).tag(track.id)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(ShunroColor.vermilion)
                        .onChange(of: selectedTrackID) { _, newValue in
                            ZenSoundEngine.shared.selectedTrackID = newValue
                        }
                    }
                }

                Divider().overlay(ShunroColor.hairline)

                Toggle(isOn: $reminderEnabled) {
                    Text(L10n.t(.dailyReminderToggle, lang))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(ShunroColor.sumi)
                }
                .tint(ShunroColor.vermilion)
                .onChange(of: reminderEnabled) { _, newValue in
                    Task {
                        let ok = await store.configureDailyReminder(
                            enabled: newValue,
                            hour: reminderHour,
                            minute: reminderMinute,
                            lang: lang
                        )
                        if newValue && !ok {
                            reminderEnabled = false
                        }
                    }
                }

                if reminderEnabled {
                    DatePicker(
                        L10n.t(.reminderTimeLabel, lang),
                        selection: $reminderDate,
                        displayedComponents: .hourAndMinute
                    )
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .tint(ShunroColor.vermilion)
                    .onChange(of: reminderDate) { _, newDate in
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                        reminderHour = comps.hour ?? 9
                        reminderMinute = comps.minute ?? 0
                        rescheduleReminderIfActive()
                    }
                }
            }
        }
    }

    private var privacyCard: some View {
        ShunroCard(padding: 16, cornerRadius: ShunroRadius.md) {
            VStack(alignment: .leading, spacing: 14) {
                Text(L10n.t(.privacySection, lang).uppercased())
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(ShunroColor.muted)

                if ConsentAndATTManager.shared.isPrivacyOptionsRequired {
                    Button {
                        ConsentAndATTManager.shared.presentPrivacyOptions()
                    } label: {
                        HStack {
                            Text(L10n.t(.manageAdConsent, lang))
                                .font(.system(size: 15, weight: .medium, design: .rounded))
                                .foregroundStyle(ShunroColor.sumi)
                            Spacer()
                            Image(systemName: "hand.raised")
                                .foregroundStyle(ShunroColor.muted)
                        }
                    }
                    Divider().overlay(ShunroColor.hairline)
                }

                Link(destination: AdConfig.privacyPolicyURL) {
                    HStack {
                        Text(L10n.t(.privacyPolicyLink, lang))
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundStyle(ShunroColor.sumi)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(ShunroColor.muted)
                    }
                }

                Divider().overlay(ShunroColor.hairline)

                Link(destination: AdConfig.supportURL) {
                    HStack {
                        Text(L10n.t(.supportLink, lang))
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundStyle(ShunroColor.sumi)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(ShunroColor.muted)
                    }
                }
            }
        }
    }

    private func rescheduleReminderIfActive() {
        guard reminderEnabled else { return }
        Task {
            _ = await store.configureDailyReminder(
                enabled: true,
                hour: reminderHour,
                minute: reminderMinute,
                lang: languageManager.current
            )
        }
    }
}
