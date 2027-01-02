export type Locale = 'en' | 'zh'

export interface FaqItem {
  id: string
  question: string
  answer: string
}

export interface LegalSection {
  heading: string
  body: string
}

export interface MechanismSwatchCopy {
  id: 'apex' | 'boostPad' | 'wet' | 'gravel' | 'ice' | 'obstacle'
  name: string
  desc: string
}

export interface InstallStep {
  step: string
  title: string
  desc: string
}

export interface Messages {
  nav: {
    demo: string
    controls: string
    features: string
    faq: string
    install: string
    getTestFlight: string
    getTestFlightShort: string
    menuOpen: string
    menuClose: string
    languageLabel: string
    themeLabel: string
    dark: string
    light: string
    backHome: string
  }
  hero: {
    badgeBeta: string
    badgePlatforms: string
    titleLine1: string
    titleLine2: string
    subtitleBefore: string
    subtitleHighlight: string
    subtitleAfter: string
    ctaPrimary: string
    ctaQr: string
    metaLine: string
  }
  qr: {
    alt: string
    loading: string
    caption: string
  }
  testFlightDialog: {
    badge: string
    title: string
    desc: string
    lockedTitle: string
    lockedDesc: string
    openDirect: string
    continueDemo: string
  }
  demo: {
    trialBadge: string
    dailyTag: string
    stagesCountLabel: (cleared: number, total: number) => string
    prevTrackAria: string
    nextTrackAria: string
    muteAria: string
    unmuteAria: string
    fullscreenLabel: string
    exitFullscreenLabel: string
    showController: string
    hideController: string
    attractLabel: string
    attractCta: string
    attractSub: string
    handbrakeLabel: string
    nitroLabel: string
    nitroReady: string
    restartAria: string
    selectStageAria: string
    controlModeRoll: string
    controlModeCrown: string
    rollHint: string
    crownHint: string
    rollAngleLabel: string
    crownDialLabel: string
    keyboardTitleFocused: string
    keyboardTitleIdle: string
    keyboardBody: string
    touchHint: string
    banners: {
      apex: string
      wallTap: string
      nitro: string
      boostPad: string
      wallHit: string
    }
    result: {
      titleDaily: string
      titleTrial: string
      score: string
      time: string
      maxCombo: string
      apexes: string
      retry: string
      nextStage: string
      ctaWatch: string
    }
    picker: {
      title: string
      dailyHeading: string
      showcaseHeading: string
      campaignHeading: string
      campaignNote: string
      lockedTag: string
      unlockCta: string
      bestLabel: string
    }
  }
  mechanic: {
    eyebrow: string
    heading: string
    lead: string
    card1Tag: string
    card1Title: string
    card1Body: string
    card1Note: string
    card2Tag: string
    card2Title: string
    card2Body: string
    card2Note: string
  }
  features: {
    eyebrow: string
    heading: string
    lead: string
    mechanicsBadge: string
    mechanicsTitle: string
    mechanicsDesc: string
    mechanics: MechanismSwatchCopy[]
    ecosystemTitle: string
    ecosystemDesc: string
    ecosystemMeta: string
    campaignCount: string
    campaignTitle: string
    campaignDesc: string
    hapticsTitle: string
    hapticsDesc: string
    pkTitle: string
    pkDesc: string
  }
  faq: {
    eyebrow: string
    title: string
    items: FaqItem[]
  }
  install: {
    badge: string
    heading: string
    lead: string
    steps: InstallStep[]
    primaryCta: string
    issuesCta: string
  }
  footer: {
    colProduct: string
    colLegalSupport: string
    colCommunity: string
    linkDemo: string
    linkControls: string
    linkFeatures: string
    linkTestFlight: string
    linkPrivacy: string
    linkTerms: string
    linkFaq: string
    linkEmail: string
    linkGithub: string
    linkIssues: string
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
