import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import { App } from '@/App'

vi.mock('qrcode', () => ({
  default: {
    toDataURL: vi.fn().mockResolvedValue('data:image/png;base64,MOCK_QR'),
  },
}))

describe('Hairpin Website', () => {
  beforeEach(() => {
    Object.defineProperty(window.navigator, 'languages', {
      configurable: true,
      value: ['en-US'],
    })
  })

  it('renders redesigned sections with light default theme and toggles dark theme', async () => {
    const user = userEvent.setup()
    render(<App />)

    expect(screen.getByText(/Raise your wrist/i)).toBeInTheDocument()
    expect(screen.getByTestId('interactive-watch-demo')).toBeInTheDocument()
    expect(screen.getByText(/DUAL WATCH CONTROLS/i)).toBeInTheDocument()
    expect(screen.getByText(/FULL EXPERIENCE/i)).toBeInTheDocument()
    expect(screen.getByText(/Common Questions/i)).toBeInTheDocument()
    expect(screen.getByText(/JOIN TESTFLIGHT BETA/i)).toBeInTheDocument()
    expect(document.documentElement).toHaveClass('light')

    const themeButtons = screen.getAllByRole('button', { name: /toggle theme/i })
    await user.click(themeButtons[0])

    expect(document.documentElement).toHaveClass('dark')
    expect(window.localStorage.getItem('hairpin.website.theme')).toBe('dark')
  })

  it('switches language between English and Chinese and persists choice', async () => {
    const user = userEvent.setup()
    render(<App />)

    expect(screen.getByText('Common Questions')).toBeInTheDocument()

    const footerLangBtn = screen.getByRole('button', { name: /EN \/ 中/i })
    await user.click(footerLangBtn)

    expect(screen.getByRole('heading', { name: '常见问题' })).toBeInTheDocument()
    expect(window.localStorage.getItem('hairpin.website.locale')).toBe('zh')
  })

  it('takes over attract mode, opens track picker, switches controller modes, and opens TestFlight QR dialog', async () => {
    const user = userEvent.setup()
    render(<App />)

    // Attract mode takeover
    const takeoverBtn = screen.getByTestId('attract-takeover-btn')
    await user.click(takeoverBtn)
    expect(screen.queryByTestId('attract-takeover-btn')).not.toBeInTheDocument()

    // Switch controller from Wrist Roll to Digital Crown
    await user.click(screen.getByRole('tab', { name: /Digital Crown/i }))
    expect(screen.getByRole('slider', { name: /Digital Crown/i })).toBeInTheDocument()

    // Open Track Picker and click a locked chapter to open the Unlock TestFlight QR dialog
    await user.click(screen.getByRole('button', { name: /Tracks \(0\/6\)/i }))
    expect(screen.getByTestId('track-picker-panel')).toBeInTheDocument()
    await user.click(screen.getByRole('button', { name: /Unlock 100 Stages/i }))

    expect(await screen.findByText(/Unlock All 100 Campaign Stages/i)).toBeInTheDocument()
    const tfLinks = screen.getAllByRole('link', { name: /Open TestFlight Link/i })
    expect(tfLinks[0]).toHaveAttribute('href', 'https://testflight.apple.com/join/4j9VHNrr')
  })

  it('opens Scan QR dialog from Hero and renders support email is.yuler@gmail.com', async () => {
    const user = userEvent.setup()
    render(<App />)

    const mailLink = screen.getByRole('link', { name: /is\.yuler@gmail\.com/i })
    expect(mailLink).toHaveAttribute('href', 'mailto:is.yuler@gmail.com')

    await user.click(screen.getByRole('button', { name: /Scan QR on iPhone/i }))
    expect(await screen.findByText(/Install Hairpin on Apple Watch & iPhone/i)).toBeInTheDocument()
  })

  it('navigates to /privacy and /terms client routes and back home', async () => {
    const user = userEvent.setup()
    render(<App />)

    const privacyLinks = screen.getAllByRole('link', { name: 'Privacy Policy' })
    await user.click(privacyLinks[0])
    expect(screen.getByRole('heading', { name: 'Privacy Policy' })).toBeInTheDocument()
    expect(screen.getAllByText(/is\.yuler@gmail\.com/i).length).toBeGreaterThanOrEqual(2)

    const termsLinks = screen.getAllByRole('link', { name: 'Terms of Service' })
    await user.click(termsLinks[0])
    expect(screen.getByRole('heading', { name: 'Terms of Service' })).toBeInTheDocument()

    await user.click(screen.getByRole('link', { name: /Back to Home/i }))
    expect(screen.getByText(/Raise your wrist/i)).toBeInTheDocument()
  })
})
