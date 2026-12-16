import { act, fireEvent, render, screen } from '@testing-library/react'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { QuickReactionDemo } from '@/components/QuickReactionDemo'
import { I18nProvider } from '@/i18n/context'

function renderDemo(fixedDelayMs = 1000) {
  return render(
    <I18nProvider>
      <QuickReactionDemo fixedDelayMs={fixedDelayMs} />
    </I18nProvider>,
  )
}

describe('QuickReactionDemo', () => {
  beforeEach(() => {
    vi.useFakeTimers()
    Object.defineProperty(window.navigator, 'languages', {
      configurable: true,
      value: ['en-US'],
    })
  })

  afterEach(() => {
    vi.useRealTimers()
  })

  it('detects jump start when triggered before green signal', () => {
    renderDemo(1000)
    const stage = screen.getByTestId('demo-stage')

    expect(stage).toHaveAttribute('data-phase', 'idle')
    fireEvent.click(stage)
    expect(stage).toHaveAttribute('data-phase', 'waiting')

    act(() => {
      vi.advanceTimersByTime(400)
    })
    fireEvent.click(stage)
    expect(stage).toHaveAttribute('data-phase', 'early')
  })

  it('measures reaction time after Go signal and records Best score', () => {
    let now = 1000
    vi.spyOn(performance, 'now').mockImplementation(() => now)

    renderDemo(1000)
    const stage = screen.getByTestId('demo-stage')

    fireEvent.click(stage)
    expect(stage).toHaveAttribute('data-phase', 'waiting')

    act(() => {
      now = 2000
      vi.advanceTimersByTime(1000)
    })
    expect(stage).toHaveAttribute('data-phase', 'go')

    now = 2184
    fireEvent.click(stage)

    expect(stage).toHaveAttribute('data-phase', 'result')
    expect(screen.getByTestId('demo-ms-value')).toHaveTextContent('184 ms')
    expect(screen.getByTestId('demo-best')).toHaveTextContent('Best: 184 ms')
  })
})
