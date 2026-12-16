import { useState } from 'react'
import { Route, Switch } from 'wouter'
import { Footer } from '@/components/Footer'
import { Header } from '@/components/Header'
import { I18nProvider } from '@/i18n/context'
import { LandingPage } from '@/pages/LandingPage'
import { LegalPage } from '@/pages/LegalPage'
import { ThemeProvider } from '@/theme/context'

export function AppContent() {
  const [testFlightOpen, setTestFlightOpen] = useState(false)

  return (
    <div className="min-h-screen bg-[var(--bg)] text-[var(--fg)]">
      <Header />
      <Switch>
        <Route path="/">
          <LandingPage testFlightOpen={testFlightOpen} setTestFlightOpen={setTestFlightOpen} />
        </Route>
        <Route path="/privacy">
          <LegalPage kind="privacy" />
        </Route>
        <Route path="/terms">
          <LegalPage kind="terms" />
        </Route>
        <Route>
          <LandingPage testFlightOpen={testFlightOpen} setTestFlightOpen={setTestFlightOpen} />
        </Route>
      </Switch>
      <Footer onOpenTestFlight={() => setTestFlightOpen(true)} />
    </div>
  )
}

export function App() {
  return (
    <ThemeProvider>
      <I18nProvider>
        <AppContent />
      </I18nProvider>
    </ThemeProvider>
  )
}

export default App
