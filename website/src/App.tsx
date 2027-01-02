import { useState } from 'react'
import { Route, Switch } from 'wouter'
import { Footer } from '@/components/Footer'
import { Header } from '@/components/Header'
import { TestFlightDialog } from '@/components/TestFlightDialog'
import { I18nProvider } from '@/i18n/context'
import { LandingPage } from '@/pages/LandingPage'
import { LegalPage } from '@/pages/LegalPage'
import { ThemeProvider } from '@/theme/context'

export function AppContent() {
  const [installDialog, setInstallDialog] = useState<{ open: boolean; mode: 'install' | 'unlock' }>({
    open: false,
    mode: 'install',
  })

  const handleOpenInstall = (mode: 'install' | 'unlock') => {
    setInstallDialog({ open: true, mode })
  }

  return (
    <div className="min-h-screen bg-[var(--bg)] text-[var(--fg)]">
      <Header />
      <Switch>
        <Route path="/">
          <LandingPage onOpenInstall={handleOpenInstall} />
        </Route>
        <Route path="/privacy">
          <LegalPage kind="privacy" />
        </Route>
        <Route path="/terms">
          <LegalPage kind="terms" />
        </Route>
        <Route>
          <LandingPage onOpenInstall={handleOpenInstall} />
        </Route>
      </Switch>
      <Footer />

      <TestFlightDialog
        open={installDialog.open}
        mode={installDialog.mode}
        onOpenChange={(open) => setInstallDialog((prev) => ({ ...prev, open }))}
      />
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
