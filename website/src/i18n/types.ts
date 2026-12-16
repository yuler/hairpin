export type Locale = 'en' | 'zh'

export interface ReviewItem {
  id: string
  name: string
  role: string
  initials: string
  quote: string
}

export interface FaqItem {
  id: string
  question: string
  answer: string
}

export interface LegalSection {
  heading: string
  body: string
}

export interface Messages {
  nav: {
    features: string
    testimonials: string
    faq: string
    menuOpen: string
    menuClose: string
    languageLabel: string
    themeLabel: string
    dark: string
    light: string
    backHome: string
  }
  hero: {
    eyebrow: string
    titleLine1: string
    titleLine2: string
    description: string
    ctaTestFlight: string
    ctaWatchVideo: string
    metaPlatform: string
    metaChannel: string
    testFlightDialogTitle: string
    testFlightDialogDesc: string
    testFlightDialogBadge: string
    testFlightDialogClose: string
    videoDialogTitle: string
    videoDialogDesc: string
  }
  demo: {
    title: string
    badge: string
    step1: string
    step2: string
    step3: string
    idlePrompt: string
    idleHint: string
    waitingPrompt: string
    waitingHint: string
    goPrompt: string
    goHint: string
    earlyPrompt: string
    earlyHint: string
    resultLabel: string
    resultHint: string
    bestLabel: string
    bestEmpty: string
    retry: string
    placeholderNote: string
  }
  features: {
    eyebrow: string
    title: string
    items: {
      touge: { index: string; slotTitle: string; slotSub: string; name: string; desc: string }
      controls: { index: string; slotTitle: string; slotSub: string; name: string; desc: string }
      haptics: { index: string; slotSub: string; name: string; desc: string }
      hud: { index: string; slotSub: string; name: string; desc: string }
    }
  }
  testimonials: {
    eyebrow: string
    title: string
    prevAria: string
    nextAria: string
    dotAria: string
    reviews: ReviewItem[]
  }
  faq: {
    eyebrow: string
    title: string
    items: FaqItem[]
  }
  footer: {
    colProduct: string
    colLegalSupport: string
    colLegal: string
    colSupport: string
    colOthers: string
    linkFeatures: string
    linkDemo: string
    linkTestFlight: string
    linkPrivacy: string
    linkTerms: string
    linkHelpFaq: string
    linkEmailSupport: string
    linkSupportPrefix: string
    linkGithub: string
    linkX: string
    linkPress: string
  }
  legal: {
    updatedLabel: string
    placeholderBanner: string
    privacyTitle: string
    privacyEyebrow: string
    privacySections: LegalSection[]
    termsTitle: string
    termsEyebrow: string
    termsSections: LegalSection[]
  }
}
