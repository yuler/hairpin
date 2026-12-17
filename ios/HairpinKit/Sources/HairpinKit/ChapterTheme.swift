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
    /// Off-road mountain-pass environment backdrop behind the road.
    public let background: RGBAColor
    public let asphalt: RGBAColor
    public let rail: RGBAColor
    public let accent: RGBAColor

    public init(
        chapter: CampaignChapter,
        background: RGBAColor = RGBAColor(r: 0.02, g: 0.02, b: 0.03),
        asphalt: RGBAColor,
        rail: RGBAColor,
        accent: RGBAColor
    ) {
        self.chapter = chapter
        self.background = background
        self.asphalt = asphalt
        self.rail = rail
        self.accent = accent
    }

    public static func theme(for chapter: CampaignChapter) -> ChapterTheme {
        switch chapter {
        case .academy:
            // Ch 1: Classic Night Touge (deep midnight slate off-road, dark asphalt, crisp white rails, cyan accent)
            return ChapterTheme(
                chapter: .academy,
                background: RGBAColor(r: 0.02, g: 0.025, b: 0.04),
                asphalt: RGBAColor(r: 0.055, g: 0.06, b: 0.08),
                rail: RGBAColor(r: 0.92, g: 0.94, b: 0.98, a: 0.90),
                accent: RGBAColor(r: 0.22, g: 0.74, b: 0.97)
            )
        case .canyon:
            // Ch 2: Mist Canyon (warm canyon dusk off-road, warm charcoal asphalt, amber rails, golden accent)
            return ChapterTheme(
                chapter: .canyon,
                background: RGBAColor(r: 0.075, g: 0.045, b: 0.025),
                asphalt: RGBAColor(r: 0.11, g: 0.085, b: 0.065),
                rail: RGBAColor(r: 0.98, g: 0.78, b: 0.36, a: 0.92),
                accent: RGBAColor(r: 0.98, g: 0.75, b: 0.14)
            )
        case .monsoon:
            // Ch 3: Monsoon Pass (stormy deep indigo off-road, wet slate asphalt, rain-silver rails, electric cyan accent)
            return ChapterTheme(
                chapter: .monsoon,
                background: RGBAColor(r: 0.02, g: 0.045, b: 0.095),
                asphalt: RGBAColor(r: 0.05, g: 0.08, b: 0.13),
                rail: RGBAColor(r: 0.56, g: 0.84, b: 0.99, a: 0.90),
                accent: RGBAColor(r: 0.14, g: 0.83, b: 0.93)
            )
        case .gorge:
            // Ch 4: Razor Gorge (crimson-obsidian canyon off-road, dark basalt asphalt, fiery crimson-orange rails)
            return ChapterTheme(
                chapter: .gorge,
                background: RGBAColor(r: 0.08, g: 0.025, b: 0.03),
                asphalt: RGBAColor(r: 0.115, g: 0.05, b: 0.055),
                rail: RGBAColor(r: 0.99, g: 0.42, b: 0.34, a: 0.92),
                accent: RGBAColor(r: 1.00, g: 0.34, b: 0.24)
            )
        case .summit:
            // Ch 5: Frost Summit (arctic midnight blue off-road, frost-slate asphalt, glacial white rails, ice-blue accent)
            return ChapterTheme(
                chapter: .summit,
                background: RGBAColor(r: 0.03, g: 0.065, b: 0.115),
                asphalt: RGBAColor(r: 0.065, g: 0.105, b: 0.16),
                rail: RGBAColor(r: 0.86, g: 0.96, b: 1.00, a: 0.94),
                accent: RGBAColor(r: 0.49, g: 0.89, b: 1.00)
            )
        }
    }
}
