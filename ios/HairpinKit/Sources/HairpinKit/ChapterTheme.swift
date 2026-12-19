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

/// Visual mountain-pass palette for each of the 10 Campaign chapters.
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
        case .volcano:
            // Ch 6: Ember Caldera (volcanic charcoal off-road, obsidian asphalt, molten orange rails, ember gold accent)
            return ChapterTheme(
                chapter: .volcano,
                background: RGBAColor(r: 0.095, g: 0.035, b: 0.015),
                asphalt: RGBAColor(r: 0.13, g: 0.06, b: 0.04),
                rail: RGBAColor(r: 1.00, g: 0.54, b: 0.18, a: 0.92),
                accent: RGBAColor(r: 1.00, g: 0.45, b: 0.12)
            )
        case .glacier:
            // Ch 7: Glacier Ridge (deep teal-arctic off-road, glacier-slate asphalt, frost-mint rails, cyan-teal accent)
            return ChapterTheme(
                chapter: .glacier,
                background: RGBAColor(r: 0.015, g: 0.075, b: 0.095),
                asphalt: RGBAColor(r: 0.045, g: 0.11, b: 0.135),
                rail: RGBAColor(r: 0.68, g: 0.97, b: 0.95, a: 0.92),
                accent: RGBAColor(r: 0.20, g: 0.90, b: 0.85)
            )
        case .eclipse:
            // Ch 8: Eclipse Cliff (deep violet-obsidian off-road, plum-charcoal asphalt, orchid-violet rails)
            return ChapterTheme(
                chapter: .eclipse,
                background: RGBAColor(r: 0.055, g: 0.025, b: 0.09),
                asphalt: RGBAColor(r: 0.085, g: 0.05, b: 0.125),
                rail: RGBAColor(r: 0.82, g: 0.62, b: 1.00, a: 0.92),
                accent: RGBAColor(r: 0.72, g: 0.46, b: 1.00)
            )
        case .tempest:
            // Ch 9: Tempest Spire (storm-emerald pine off-road, wet dark-jade asphalt, neon-jade rails)
            return ChapterTheme(
                chapter: .tempest,
                background: RGBAColor(r: 0.018, g: 0.068, b: 0.048),
                asphalt: RGBAColor(r: 0.045, g: 0.10, b: 0.075),
                rail: RGBAColor(r: 0.44, g: 0.96, b: 0.68, a: 0.92),
                accent: RGBAColor(r: 0.22, g: 0.92, b: 0.56)
            )
        case .zenith:
            // Ch 10: Apex Zenith (obsidian-gold summit off-road, jet asphalt, championship gold rails)
            return ChapterTheme(
                chapter: .zenith,
                background: RGBAColor(r: 0.06, g: 0.05, b: 0.02),
                asphalt: RGBAColor(r: 0.085, g: 0.075, b: 0.045),
                rail: RGBAColor(r: 1.00, g: 0.85, b: 0.32, a: 0.96),
                accent: RGBAColor(r: 1.00, g: 0.80, b: 0.20)
            )
        }
    }
}
