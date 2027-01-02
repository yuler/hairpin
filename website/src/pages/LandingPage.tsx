import { FaqSection } from '@/components/FaqSection'
import { FeaturesBento } from '@/components/FeaturesBento'
import { HeroSection } from '@/components/HeroSection'
import { InstallBanner } from '@/components/InstallBanner'
import { MechanicSection } from '@/components/MechanicSection'

interface LandingPageProps {
  onOpenInstall: (mode: 'install' | 'unlock') => void
}

export function LandingPage({ onOpenInstall }: LandingPageProps) {
  return (
    <main>
      <HeroSection onOpenInstall={onOpenInstall} />
      <MechanicSection />
      <FeaturesBento />
      <FaqSection />
      <InstallBanner />
    </main>
  )
}
