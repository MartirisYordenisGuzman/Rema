import SwiftUI
import WidgetKit
import AppIntents

struct RemaWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: RemaWidgetEntry

    private var palette: WidgetThemePalette {
        WidgetThemePalette.palette(for: entry.theme)
    }

    private var practiceDeepLink: URL? {
        URL(string: "rema://practice/\(entry.verse.id.uuidString)")
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallHomeView
            case .systemMedium:
                mediumHomeView
            case .systemLarge:
                largeHomeView
            #if os(iOS)
            case .accessoryRectangular:
                lockScreenRectangularView
            case .accessoryInline:
                lockScreenInlineView
            case .accessoryCircular:
                lockScreenCircularView
            #endif
            default:
                mediumHomeView
            }
        }
        .widgetURL(practiceDeepLink)
        .containerBackground(for: .widget) {
            widgetBackground
        }
    }

    @ViewBuilder
    private var widgetBackground: some View {
        #if os(iOS)
        if family == .accessoryRectangular || family == .accessoryInline || family == .accessoryCircular {
            Color.clear
        } else {
            LinearGradient(
                colors: palette.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        #else
        LinearGradient(
            colors: palette.gradientColors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        #endif
    }

    // MARK: - Home Screen / Desktop Small

    private var smallHomeView: some View {
        VStack(alignment: .leading, spacing: 6) {
            if entry.showTagBadge, let tag = entry.verse.tagNames.first {
                Text(tag.uppercased())
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(palette.accent)
                    .lineLimit(1)
            }

            Text(entry.verse.text)
                .font(.system(size: 13 * entry.fontScale, weight: .medium, design: entry.typography.fontDesign))
                .foregroundStyle(palette.primaryText)
                .lineLimit(5)
                .minimumScaleFactor(0.75)

            Spacer(minLength: 2)

            HStack(spacing: 4) {
                Text(entry.verse.shortReference)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)

                Spacer()

                if entry.totalInPool > 1 {
                    Button(intent: NextVerseWidgetIntent(tagID: entry.activeTagID)) {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(palette.accent)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(2)
    }

    // MARK: - Home Screen / Desktop Medium (Interactive)

    private var mediumHomeView: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Text(entry.verse.reference)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.accent)

                if entry.showVersionBadge {
                    Text(entry.verse.versionShortName)
                        .font(.system(size: 9.5, weight: .semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(palette.badgeBackground)
                        .foregroundStyle(palette.primaryText)
                        .clipShape(Capsule())
                }

                Spacer()

                if entry.showTagBadge, let tag = entry.verse.tagNames.first {
                    Text(tag)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(1)
                }
            }

            Text("“\(entry.verse.text)”")
                .font(.system(size: 14.5 * entry.fontScale, weight: .medium, design: entry.typography.fontDesign))
                .lineSpacing(2)
                .foregroundStyle(palette.primaryText)
                .lineLimit(3)
                .minimumScaleFactor(0.78)

            Spacer(minLength: 2)

            HStack(spacing: 8) {
                if entry.showMasteryBar {
                    VStack(alignment: .leading, spacing: 2) {
                        ProgressView(value: Double(entry.verse.masteryLevel), total: 100)
                            .tint(palette.accent)
                    }
                } else {
                    Spacer()
                }

                Button(intent: MarkReviewedWidgetIntent(verseID: entry.verse.id)) {
                    Label("Repasado", systemImage: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(palette.badgeBackground)
                        .foregroundStyle(palette.primaryText)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                if entry.totalInPool > 1 {
                    Button(intent: NextVerseWidgetIntent(tagID: entry.activeTagID)) {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10, weight: .bold))
                            .padding(5)
                            .background(palette.accent)
                            .foregroundStyle(.white)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(2)
    }

    // MARK: - Home Screen / Desktop Large (Interactive)

    private var largeHomeView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                if entry.showTagBadge, let tag = entry.verse.tagNames.first {
                    Label(tag, systemImage: "sparkles")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(palette.badgeBackground)
                        .foregroundStyle(palette.accent)
                        .clipShape(Capsule())
                } else {
                    Text("REMA")
                        .font(.caption2.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(palette.secondaryText)
                }

                Spacer()

                if entry.showVersionBadge {
                    Text(entry.verse.versionShortName)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(palette.secondaryText)
                }
            }

            Spacer(minLength: 4)

            Text("“\(entry.verse.text)”")
                .font(.system(size: 19 * entry.fontScale, weight: .medium, design: entry.typography.fontDesign))
                .lineSpacing(5)
                .foregroundStyle(palette.primaryText)
                .lineLimit(8)
                .minimumScaleFactor(0.75)

            Text("— \(entry.verse.reference)")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(palette.accent)

            Spacer(minLength: 4)

            if entry.showMasteryBar {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Progreso de memorización")
                            .font(.caption2)
                            .foregroundStyle(palette.secondaryText)
                        Spacer()
                        Text("\(entry.verse.masteryLevel)% · \(entry.verse.reviewCount) repasos")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(palette.primaryText)
                    }
                    ProgressView(value: Double(entry.verse.masteryLevel), total: 100)
                        .tint(palette.accent)
                }
            }

            HStack(spacing: 8) {
                Button(intent: MarkReviewedWidgetIntent(verseID: entry.verse.id)) {
                    Label("Marcar repasado", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(palette.badgeBackground)
                        .foregroundStyle(palette.primaryText)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)

                if entry.totalInPool > 1 {
                    Button(intent: NextVerseWidgetIntent(tagID: entry.activeTagID)) {
                        Label("Siguiente", systemImage: "arrow.right")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(palette.accent)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(4)
    }

    // MARK: - iOS / iPadOS Lock Screen Widgets

    #if os(iOS)
    private var lockScreenRectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "book.closed.fill")
                    .font(.caption2)
                Text(entry.verse.reference)
                    .font(.caption2.weight(.bold))
                    .lineLimit(1)
            }
            Text(entry.verse.text)
                .font(.caption2)
                .lineLimit(3)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var lockScreenInlineView: some View {
        Text("\(entry.verse.shortReference) · \(entry.verse.text)")
            .lineLimit(1)
    }

    private var lockScreenCircularView: some View {
        Gauge(value: Double(max(5, entry.verse.masteryLevel)), in: 0...100) {
            Image(systemName: "book.fill")
        } currentValueLabel: {
            Text("\(entry.verse.masteryLevel)%")
                .font(.system(size: 11, weight: .bold))
        }
        .gaugeStyle(.accessoryCircular)
    }
    #endif
}
