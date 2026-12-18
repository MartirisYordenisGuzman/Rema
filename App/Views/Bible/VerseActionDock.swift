import SwiftUI

struct VerseActionDock: View {
    let reference: String
    let combinedText: String
    let versionShortName: String
    let hasExistingHighlight: Bool
    let onSelectHighlight: (HighlightColor) -> Void
    let onClearHighlight: () -> Void
    let onMemorize: () -> Void
    let onAddNote: () -> Void
    let onCopy: () -> Void
    let onDismiss: () -> Void

    private var shareText: String {
        "“\(combinedText)”\n— \(reference) (\(versionShortName)) · Rema"
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text(reference)
                    .font(.subheadline.weight(.bold))
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            // Primary CTA: Memorizar (core purpose of Rema)
            Button(action: onMemorize) {
                HStack(spacing: 8) {
                    Image(systemName: "brain.head.profile")
                    Text("Añadir a Memorizar y Widgets")
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(RemaBrand.accent)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)

            // Highlight Swatches Row (YouVersion signature)
            HStack(spacing: 12) {
                ForEach(HighlightColor.allCases) { color in
                    Button {
                        onSelectHighlight(color)
                    } label: {
                        Circle()
                            .fill(color.swatchColor)
                            .frame(width: 30, height: 30)
                            .overlay(
                                Circle().strokeBorder(Color.black.opacity(0.12), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Subrayar \(color.displayName)")
                }

                if hasExistingHighlight {
                    Button(action: onClearHighlight) {
                        Image(systemName: "eraser.fill")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(width: 30, height: 30)
                            .background(RemaBrand.platformTertiaryBackground)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Quitar subrayado")
                }

                Spacer()
            }

            // Secondary Actions Row
            HStack(spacing: 10) {
                dockSecondaryButton(title: "Nota", icon: "note.text", action: onAddNote)
                dockSecondaryButton(title: "Copiar", icon: "doc.on.doc", action: onCopy)
                ShareLink(item: shareText) {
                    Label("Compartir", systemImage: "square.and.arrow.up")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(RemaBrand.platformTertiaryBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.16), radius: 20, y: 6)
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
        .frame(maxWidth: 560)
    }

    private func dockSecondaryButton(title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(RemaBrand.platformTertiaryBackground)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
