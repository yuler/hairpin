import type { Messages } from './types'

export const en: Messages = {
  nav: {
    features: 'Features',
    testimonials: 'Testimonials',
    faq: 'FAQ',
    menuOpen: 'Open navigation menu',
    menuClose: 'Close navigation menu',
    languageLabel: 'Language',
    themeLabel: 'Toggle theme',
    dark: 'Dark',
    light: 'Light',
    backHome: 'Back to Home',
  },
  hero: {
    eyebrow: '01 // HAIRPIN · IOS & WATCHOS',
    titleLine1: 'Raise Your Wrist.',
    titleLine2: '30-Second Pure Drift.',
    description:
      'A minimalist OLED drift game built for Apple Watch. Carve consecutive hairpins with the Digital Crown or ±25° wrist roll, and feel tire grip through the Taptic Engine.',
    ctaTestFlight: 'TestFlight (iOS)',
    ctaWatchVideo: 'Watch Demo Video',
    metaPlatform: 'iOS 17+ / watchOS 10+',
    metaChannel: 'TestFlight',
    testFlightDialogTitle: 'TestFlight Beta Coming Soon',
    testFlightDialogDesc:
      'Public TestFlight enrollment for iOS & Apple Watch is currently being finalized. Check back soon or follow our GitHub repository for build announcements.',
    testFlightDialogBadge: 'PLACEHOLDER · BUILD IN PROGRESS',
    testFlightDialogClose: 'Got it',
    videoDialogTitle: 'Hairpin Gameplay Preview',
    videoDialogDesc:
      'Interactive Remotion placeholder — full Apple Watch capture coming with the MVP release.',
  },
  demo: {
    title: 'QUICK_REACTION_DEMO',
    badge: 'LIVE INTERACTIVE BLOCK',
    step1: '1. Ready',
    step2: '2. Go!',
    step3: '3. Result',
    idlePrompt: 'READY TO LAUNCH',
    idleHint: 'Click stage or press Space to start',
    waitingPrompt: 'WAIT FOR GREEN...',
    waitingHint: 'Hold steady — do not jump the start',
    goPrompt: 'GO! TAP NOW',
    goHint: 'Click or press Space immediately',
    earlyPrompt: 'JUMP START',
    earlyHint: 'Too early — click or press Space to retry',
    resultLabel: 'REACTION TIME',
    resultHint: 'Click stage or press Space to run again',
    bestLabel: 'Best',
    bestEmpty: '-- ms',
    retry: '↻ Retry',
    placeholderNote: 'Interactive placeholder — will evolve into playable drift telemetry',
  },
  features: {
    eyebrow: '02 // FEATURES · TELEMETRY BENTO',
    title: 'Core Telemetry · Seamless Grid',
    items: {
      touge: {
        index: '01 · DAILY TOUGE',
        slotTitle: '30s Track Telemetry Slot',
        slotSub: 'Daily seeded mountain pass · apex & combo trace',
        name: '30s Daily Touge',
        desc: 'One seeded mountain pass every day. Auto-throttle keeps you locked on apex kisses, counter-steering, and uninterrupted 30-second combo flow.',
      },
      controls: {
        index: '02 · INPUT CONTROLS',
        slotTitle: 'Digital Crown & ±25° Wrist Roll Slot',
        slotSub: 'Decoupled dual input · zero cross-talk',
        name: 'Crown Precision & One-Handed Roll',
        desc: 'Rate-damped Digital Crown steering for pinpoint lines, or single-axis ±25° wrist roll with auto-calibration for effortless commute runs.',
      },
      haptics: {
        index: '03 · HAPTICS',
        slotSub: 'Taptic Pulse Slot',
        name: 'Taptic Road Feel',
        desc: 'Layered 80–120ms haptic cadence conveys tire slip, apex clips, and guardrail brushes without system Crown click noise.',
      },
      hud: {
        index: '04 · OLED HUD',
        slotSub: 'Look-Ahead Slot',
        name: 'OLED Look-Ahead',
        desc: 'Pure black contrast with 25% dynamic curve look-ahead and 0.5s pre-corner chevrons tuned for 41/45mm displays.',
      },
    },
  },
  testimonials: {
    eyebrow: '03 // TESTIMONIALS',
    title: 'Early TestFlight Drivers',
    prevAria: 'Previous testimonial',
    nextAria: 'Next testimonial',
    dotAria: 'Show testimonial',
    reviews: [
      {
        id: 'driver-01',
        name: 'TestFlight Driver #01',
        role: 'Watch Ultra 2 · Crown',
        initials: '01',
        quote:
          'Turning the Digital Crown into a damped steering wheel feels shockingly natural. One 30-second run between meetings turns into five.',
      },
      {
        id: 'driver-02',
        name: 'TestFlight Driver #02',
        role: 'Series 9 · One-Handed Roll',
        initials: '02',
        quote:
          'Holding the subway rail with one hand and flicking my wrist into a hairpin without waking or dimming the screen is pure magic.',
      },
      {
        id: 'driver-03',
        name: 'TestFlight Driver #03',
        role: 'Series 8 · Daily Touge',
        initials: '03',
        quote:
          'No sudden game-overs, crisp Taptic apex ticks, and zero clutter on the OLED screen. It actually respects what a watch game should be.',
      },
    ],
  },
  faq: {
    eyebrow: '04 // FAQ',
    title: 'Frequently Asked Questions',
    items: [
      {
        id: 'install',
        question: 'How do I install the iOS / Apple Watch beta via TestFlight?',
        answer:
          'Install Apple TestFlight on your iPhone, open our public invite link once the beta opens, and accept Hairpin. The Watch app installs automatically onto your paired Apple Watch.',
      },
      {
        id: 'devices',
        question: 'Which iPhone and Apple Watch models are supported?',
        answer:
          'Hairpin targets watchOS 10.0+ (Series 7, Series 8, Series 9, Series 10, Ultra, and Ultra 2) paired with an iPhone running iOS 17.0+. Hardware Double Tap is not required.',
      },
      {
        id: 'no-watch',
        question: 'Can I play on iPhone without an Apple Watch?',
        answer:
          'Phase 1 MVP is built 100% watch-first for native Crown and wrist-roll feel. The iPhone companion app currently handles setup and future replay/ghost sync.',
      },
      {
        id: 'platforms',
        question: 'Will Android or desktop be supported in the future?',
        answer:
          'Our initial focus is perfecting the Apple Watch physics and haptic loop. Future roadmap phases explore companion replays and web big-screen party displays.',
      },
    ],
  },
  footer: {
    colProduct: 'Product',
    colLegalSupport: 'Legal & Support',
    colLegal: 'Legal',
    colSupport: 'Support',
    colOthers: 'Others',
    linkFeatures: 'Features',
    linkDemo: 'Quick Reaction Demo',
    linkTestFlight: 'TestFlight (iOS / Watch)',
    linkPrivacy: 'Privacy Policy',
    linkTerms: 'Terms of Service',
    linkHelpFaq: 'Help & FAQ',
    linkEmailSupport: 'Email Support',
    linkSupportPrefix: 'Support',
    linkGithub: 'GitHub',
    linkX: 'X (Twitter)',
    linkPress: 'Press / Contact',
  },
  legal: {
    updatedLabel: 'Last updated: 2026 · Placeholder',
    placeholderBanner:
      'This document is a placeholder for the pre-release Hairpin website and will be finalized prior to public App Store / TestFlight launch.',
    privacyTitle: 'Privacy Policy',
    privacyEyebrow: 'LEGAL // PRIVACY POLICY',
    privacySections: [
      {
        heading: '1. Data Collection',
        body: 'Hairpin is designed as an offline-first Apple Watch game. The website stores only your chosen theme and language preference locally in your browser.',
      },
      {
        heading: '2. Analytics & Cookies',
        body: 'No third-party tracking cookies or advertising SDKs are loaded on this landing page.',
      },
      {
        heading: '3. Contact',
        body: 'For privacy inquiries, reach out to support@hairpin.app.',
      },
    ],
    termsTitle: 'Terms of Service',
    termsEyebrow: 'LEGAL // TERMS OF SERVICE',
    termsSections: [
      {
        heading: '1. Beta Software',
        body: 'Hairpin TestFlight builds are pre-release software provided as-is for testing and feedback purposes.',
      },
      {
        heading: '2. Intellectual Property',
        body: 'All Hairpin branding, telemetry graphics, and gameplay code remain the property of their respective authors.',
      },
      {
        heading: '3. Updates',
        body: 'These placeholder terms will be updated before general availability on the App Store.',
      },
    ],
  },
}
