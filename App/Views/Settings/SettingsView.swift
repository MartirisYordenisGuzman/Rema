import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var bibleService = BibleService.shared

    @AppStorage(RemaStorageConfig.iCloudSyncEnabledKey) private var iCloudSyncEnabled = false
    @AppStorage("rema.apibible.key") private var apiBibleKey = ""

    @State private var showClearCacheAlert = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Sincronización con iCloud (CloudKit)", isOn: $iCloudSyncEnabled)
                        .tint(RemaBrand.accent)

                    HStack {
                        Text("Estado actual")
                        Spacer()
                        Label(
                            appState.isCloudKitActive ? "iCloud activo" : "Almacenamiento local",
                            systemImage: appState.isCloudKitActive ? "icloud.fill" : "internaldrive"
                        )
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(appState.isCloudKitActive ? Color(hex: "#4E8B6E") : .secondary)
                    }
                } header: {
                    Text("iPhone, iPad y Mac")
                } footer: {
                    Text("Activa iCloud para sincronizar versículos memorizados, etiquetas y subrayados entre tus dispositivos. Requiere firmar el proyecto con tu Apple Developer Team y el contenedor \(RemaStorageConfig.iCloudContainerIdentifier) en Xcode; reinicia la app tras cambiar este ajuste.")
                }

                Section {
                    HStack {
                        Text("Capítulos guardados offline")
                        Spacer()
                        Text("\(bibleService.cachedChapterCount)")
                            .foregroundStyle(.secondary)
                    }
                    Button("Actualizar catálogo de versiones online") {
                        Task { await bibleService.refreshAvailableVersions() }
                    }
                    Button("Limpiar caché de capítulos", role: .destructive) {
                        showClearCacheAlert = true
                    }
                } header: {
                    Text("Motor bíblico híbrido")
                } footer: {
                    Text("Las traducciones RV1909 y KJV incluyen capítulos clave offline. Cada capítulo que lees en RVR1960, NVI, NTV u otra versión se guarda automáticamente en tu dispositivo para lectura sin conexión.")
                }

                Section {
                    SecureField("API Key de API.Bible (opcional)", text: $apiBibleKey)
                } header: {
                    Text("API.Bible (Opcional)")
                } footer: {
                    Text("Opcional si deseas vincular tu propia clave oficial de scripture.api.bible en futuras ampliaciones.")
                }

                Section("Acerca de Rema") {
                    HStack {
                        Text("App")
                        Spacer()
                        Text("Rema · La Palabra viva y recordada")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Plataformas")
                        Spacer()
                        Text("iPhone · iPad · Mac")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("App Group")
                        Spacer()
                        Text(RemaStorageConfig.appGroupIdentifier)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Ajustes")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .alert("¿Limpiar caché bíblico?", isPresented: $showClearCacheAlert) {
                Button("Cancelar", role: .cancel) {}
                Button("Limpiar", role: .destructive) {
                    bibleService.clearDiskCache()
                }
            } message: {
                Text("Se borrarán los capítulos descargados en caché. Tus versículos memorizados, subrayados y notas no se verán afectados.")
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 500)
        #endif
    }
}
