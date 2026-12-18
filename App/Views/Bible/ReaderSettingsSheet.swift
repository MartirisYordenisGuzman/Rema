import SwiftUI

struct ReaderSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            Form {
                Section("Tema de lectura") {
                    HStack(spacing: 12) {
                        ForEach(ReaderThemeMode.allCases) { theme in
                            Button {
                                appState.readerTheme = theme
                            } label: {
                                VStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(theme.backgroundColor)
                                        .frame(height: 46)
                                        .overlay(
                                            Text("Aa")
                                                .font(.headline.weight(.semibold))
                                                .foregroundStyle(theme.textColor)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .strokeBorder(
                                                    appState.readerTheme == theme ? RemaBrand.accent : Color.gray.opacity(0.25),
                                                    lineWidth: appState.readerTheme == theme ? 2.5 : 1
                                                )
                                        )
                                    Text(theme.displayName)
                                        .font(.caption2.weight(appState.readerTheme == theme ? .bold : .regular))
                                        .foregroundStyle(appState.readerTheme == theme ? RemaBrand.accent : .secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Tipografía") {
                    Picker("Estilo", selection: $appState.readerFont) {
                        ForEach(ReaderFontChoice.allCases) { choice in
                            Text(choice.displayName).tag(choice)
                        }
                    }
                    .pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Tamaño de letra")
                            Spacer()
                            Text("\(Int(appState.readerFontSize)) pt")
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $appState.readerFontSize, in: 14...30, step: 1)
                            .tint(RemaBrand.accent)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Interlineado")
                            Spacer()
                            Text("\(Int(appState.readerLineSpacing)) pt")
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $appState.readerLineSpacing, in: 3...16, step: 1)
                            .tint(RemaBrand.accent)
                    }
                }

                Section("Vista previa") {
                    Text("Jehová es mi pastor; nada me faltará. En lugares de delicados pastos me hará yacer.")
                        .font(.system(size: appState.readerFontSize, design: appState.readerFont.fontDesign))
                        .lineSpacing(appState.readerLineSpacing)
                        .foregroundStyle(appState.readerTheme.textColor)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(appState.readerTheme.backgroundColor)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .navigationTitle("Apariencia de lectura")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 460)
        #endif
    }
}
