import { FaqSection } from '@/components/FaqSection'
import { FeaturesBento } from '@/components/FeaturesBento'
import { HeroSection } from '@/components/HeroSection'
import { TestimonialsSection } from '@/components/TestimonialsSection'

interface LandingPageProps {
  testFlightOpen: boolean
  setTestFlightOpen: (open: boolean) => void
}

export function LandingPage({ testFlightOpen, setTestFlightOpen }: LandingPageProps) {
  return (
    <main>
      <HeroSection testFlightOpen={testFlightOpen} setTestFlightOpen={setTestFlightOpen} />
      <FeaturesBento />
      <TestimonialsSection />
      <FaqSection />
    </main>
  )
}
