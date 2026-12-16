import Foundation

/// Platform-agnostic RGBA color tuple shared across watchOS and iOS renderers.
public struct RGBAColor: Sendable, Equatable, Codable {
    public let r: Double
    public let g: Double
    public let b: Double
    public let a: Double

    public init(r: Double, g: Double, b: Double, a: Double = 1.0) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }
}

/// Visual mountain-pass palette for each of the 5 Campaign chapters.
public struct ChapterTheme: Sendable, Equatable, Codable {
    public let chapter: CampaignChapter
    public let asphalt: RGBAColor
    public let rail: RGBAColor
    public let accent: RGBAColor

    public init(
        chapter: CampaignChapter,
        asphalt: RGBAColor,
        rail: RGBAColor,
        accent: RGBAColor
    ) {
        self.chapter = chapter
        self.asphalt = asphalt
        self.rail = rail
        self.accent = accent
    }

    public static func theme(for chapter: CampaignChapter) -> ChapterTheme {
        switch chapter {
        case .academy:
            // Ch 1: Classic Night Touge (OLED black asphalt, crisp white rails, cyan accent)
            return ChapterTheme(
                chapter: .academy,
                asphalt: RGBAColor(r: 0.02, g: 0.02, b: 0.03),
                rail: RGBAColor(r: 0.92, g: 0.94, b: 0.98, a: 0.88),
                accent: RGBAColor(r: 0.22, g: 0.74, b: 0.97)
            )
        case .canyon:
            // Ch 2: Mist Canyon (warm charcoal asphalt, amber rails, golden accent)
            return ChapterTheme(
                chapter: .canyon,
                asphalt: RGBAColor(r: 0.06, g: 0.05, b: 0.04),
                rail: RGBAColor(r: 0.98, g: 0.78, b: 0.36, a: 0.88),
                accent: RGBAColor(r: 0.98, g: 0.75, b: 0.14)
            )
        case .monsoon:
            // Ch 3: Monsoon Pass (deep indigo asphalt, rain-silver rails, electric cyan accent)
            return ChapterTheme(
                chapter: .monsoon,
                asphalt: RGBAColor(r: 0.03, g: 0.05, b: 0.09),
                rail: RGBAColor(r: 0.56, g: 0.84, b: 0.99, a: 0.86),
                accent: RGBAColor(r: 0.14, g: 0.83, b: 0.93)
            )
        case .gorge:
            // Ch 4: Razor Gorge (obsidian asphalt, fiery crimson-orange rails)
            return ChapterTheme(
                chapter: .gorge,
                asphalt: RGBAColor(r: 0.07, g: 0.03, b: 0.04),
                rail: RGBAColor(r: 0.99, g: 0.42, b: 0.34, a: 0.90),
                accent: RGBAColor(r: 1.00, g: 0.34, b: 0.24)
            )
        case .summit:
            // Ch 5: Frost Summit (arctic midnight asphalt, frost-white rails, glacial blue accent)
            return ChapterTheme(
                chapter: .summit,
                asphalt: RGBAColor(r: 0.04, g: 0.07, b: 0.11),
                rail: RGBAColor(r: 0.86, g: 0.96, b: 1.00, a: 0.92),
                accent: RGBAColor(r: 0.49, g: 0.89, b: 1.00)
            )
        }
    }
}
