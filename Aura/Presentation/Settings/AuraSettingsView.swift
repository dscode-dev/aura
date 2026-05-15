import SwiftUI

struct AuraSettingsView: View {
    @EnvironmentObject private var runtime: AuraRuntime

    var body: some View {
        ZStack {
            AuraBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header

                    settingsSection("Idioma e voz") {
                        SettingRow(title: "Idioma", value: "Portugues do Brasil")
                        SettingRow(title: "Voz", value: runtime.voiceProfile)
                        Toggle("Resposta por voz", isOn: .constant(true))
                            .tint(Color(red: 0.3, green: 0.9, blue: 0.82))
                    }

                    settingsSection("Percepcao") {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Sensibilidade")
                                Spacer()
                                Text("\(Int(runtime.perceptionSensitivity * 100))%")
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                            Slider(value: $runtime.perceptionSensitivity, in: 0.35...0.85)
                                .tint(Color(red: 0.3, green: 0.9, blue: 0.82))
                        }
                        SettingRow(title: "Camera frontal", value: "Presenca e atencao")
                        SettingRow(title: "Audio", value: "Escuta passiva")
                    }

                    settingsSection("Modelo local") {
                        SettingRow(title: "Atual", value: runtime.preferredModelName)
                        SettingRow(title: "Futuro", value: "MLX / llama.cpp Metal")
                    }

                    settingsSection("Privacidade") {
                        SettingRow(title: "Execucao", value: "Local-first")
                        SettingRow(title: "Memoria", value: "Somente sessao atual")
                    }
                }
                .font(.system(size: 15, weight: .regular, design: .rounded))
                .foregroundStyle(.white.opacity(0.82))
                .padding(.horizontal, 42)
                .padding(.vertical, 34)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Configuracoes")
                .font(.system(size: 34, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)

            Text("Estrutura inicial para ajustes de percepcao, voz e modelos locais.")
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundStyle(.white.opacity(0.54))
        }
    }

    private func settingsSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)

            VStack(spacing: 14) {
                content()
            }
        }
        .padding(22)
        .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.09), lineWidth: 1)
        }
    }
}

private struct SettingRow: View {
    var title: String
    var value: String

    var body: some View {
        HStack(spacing: 20) {
            Text(title)
                .foregroundStyle(.white.opacity(0.8))

            Spacer()

            Text(value)
                .foregroundStyle(.white.opacity(0.48))
                .multilineTextAlignment(.trailing)
        }
    }
}
