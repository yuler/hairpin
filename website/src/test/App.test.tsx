import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import { App } from '@/App'

// Mock @remotion/player in jsdom to keep tests fast and avoid media element warnings
vi.mock('@remotion/player', () => ({
  Player: () => <div data-testid="mock-remotion-player">Remotion Player Mock</div>,
}))

describe('Hairpin Website', () => {
  beforeEach(() => {
    Object.defineProperty(window.navigator, 'languages', {
      configurable: true,
      value: ['en-US'],
    })
  })

  it('renders landing page sections and toggles theme with persistence', async () => {
    const user = userEvent.setup()
    render(<App />)

    expect(screen.getByText(/01 \/\/ HAIRPIN/i)).toBeInTheDocument()
    expect(screen.getByText(/02 \/\/ FEATURES/i)).toBeInTheDocument()
    expect(screen.getByText(/03 \/\/ TESTIMONIALS/i)).toBeInTheDocument()
    expect(screen.getByText(/04 \/\/ FAQ/i)).toBeInTheDocument()
    expect(document.documentElement).toHaveClass('dark')

    const themeButtons = screen.getAllByRole('button', { name: /toggle theme/i })
    await user.click(themeButtons[0])

    expect(document.documentElement).toHaveClass('light')
    expect(window.localStorage.getItem('hairpin.website.theme')).toBe('light')
  })

  it('switches language between English and Chinese and persists choice', async () => {
    const user = userEvent.setup()
    render(<App />)

    expect(screen.getByText('Core Telemetry · Seamless Grid')).toBeInTheDocument()

    const footerLangBtn = screen.getByRole('button', { name: /EN \/ 中/i })
    await user.click(footerLangBtn)

    expect(screen.getByText('核心特性 · 无缝网格瓦块')).toBeInTheDocument()
    expect(window.localStorage.getItem('hairpin.website.locale')).toBe('zh')
  })

  it('opens Video Demo dialog with Remotion Player and TestFlight invite link', async () => {
    const user = userEvent.setup()
    const openSpy = vi.spyOn(window, 'open').mockImplementation(() => null)
    render(<App />)

    await user.click(screen.getByRole('button', { name: /Watch Demo Video/i }))
    expect(await screen.findByTestId('remotion-player-container')).toBeInTheDocument()
    expect(screen.getByTestId('mock-remotion-player')).toBeInTheDocument()

    await user.click(screen.getByRole('button', { name: 'Close' }))
    expect(screen.queryByTestId('remotion-player-container')).not.toBeInTheDocument()

    await user.click(screen.getByRole('button', { name: /TestFlight \(iOS\)/i }))
    expect(openSpy).toHaveBeenCalledWith(
      'https://testflight.apple.com/join/4j9VHNrr',
      '_blank',
      'noopener,noreferrer',
    )
    expect(screen.queryByText('TestFlight Beta Coming Soon')).not.toBeInTheDocument()
    openSpy.mockRestore()
  })

  it('expands first FAQ item by default and toggles another item on click', async () => {
    const user = userEvent.setup()
    render(<App />)

    expect(screen.getByText(/Install Apple TestFlight on your iPhone/i)).toBeVisible()

    const secondFaq = screen.getByRole('button', {
      name: /Which iPhone and Apple Watch models are supported/i,
    })
    await user.click(secondFaq)
    expect(screen.getByText(/Hairpin targets watchOS 10.0\+/i)).toBeVisible()
  })

  it('navigates to /privacy and /terms client routes and back home', async () => {
    const user = userEvent.setup()
    render(<App />)

    const privacyLinks = screen.getAllByRole('link', { name: 'Privacy Policy' })
    await user.click(privacyLinks[0])
    expect(screen.getByRole('heading', { name: 'Privacy Policy' })).toBeInTheDocument()

    const termsLinks = screen.getAllByRole('link', { name: 'Terms of Service' })
    await user.click(termsLinks[0])
    expect(screen.getByRole('heading', { name: 'Terms of Service' })).toBeInTheDocument()

    await user.click(screen.getByRole('link', { name: /Back to Home/i }))
    expect(screen.getByText(/01 \/\/ HAIRPIN/i)).toBeInTheDocument()
  })
})
