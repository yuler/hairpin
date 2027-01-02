import { useCallback, useEffect, useState } from 'react'

interface UseStageExpandedOptions {
  stageRef: React.RefObject<HTMLDivElement | null>
  pickerOpen: boolean
  setPickerOpen: (open: boolean) => void
  focusStage: () => void
  onEnter?: () => void
}

export function useStageExpanded({
  stageRef,
  pickerOpen,
  setPickerOpen,
  focusStage,
  onEnter,
}: UseStageExpandedOptions) {
  const [systemFullscreen, setSystemFullscreen] = useState(false)
  const [overlayOpen, setOverlayOpen] = useState(false)
  const [mobileControllerOpen, setMobileControllerOpen] = useState(false)
  const expanded = systemFullscreen || overlayOpen

  useEffect(() => {
    const onChange = () => {
      const active = document.fullscreenElement === stageRef.current
      setSystemFullscreen(active)
      if (active) {
        focusStage()
      } else {
        setPickerOpen(false)
        setMobileControllerOpen(false)
      }
    }
    document.addEventListener('fullscreenchange', onChange)
    return () => document.removeEventListener('fullscreenchange', onChange)
  }, [focusStage, setPickerOpen, stageRef])

  useEffect(() => {
    if (!overlayOpen) return
    focusStage()
    const previousOverflow = document.body.style.overflow
    document.body.style.overflow = 'hidden'
    const onKey = (event: KeyboardEvent) => {
      if (event.key !== 'Escape') return
      event.preventDefault()
      if (pickerOpen) {
        setPickerOpen(false)
        return
      }
      setOverlayOpen(false)
      setMobileControllerOpen(false)
    }
    window.addEventListener('keydown', onKey)
    return () => {
      document.body.style.overflow = previousOverflow
      window.removeEventListener('keydown', onKey)
    }
  }, [overlayOpen, pickerOpen, focusStage, setPickerOpen])

  const enterExpanded = useCallback(() => {
    onEnter?.()
    focusStage()
    setPickerOpen(false)
    setMobileControllerOpen(false)
    const stage = stageRef.current
    if (!stage || typeof stage.requestFullscreen !== 'function') {
      setOverlayOpen(true)
      return
    }
    void stage.requestFullscreen().catch(() => {
      setOverlayOpen(true)
    })
  }, [focusStage, onEnter, setPickerOpen, stageRef])

  const exitExpanded = useCallback(() => {
    if (document.fullscreenElement) {
      void document.exitFullscreen().catch(() => undefined)
    }
    setOverlayOpen(false)
    setPickerOpen(false)
    setMobileControllerOpen(false)
  }, [setPickerOpen])

  return {
    expanded,
    mobileControllerOpen,
    setMobileControllerOpen,
    enterExpanded,
    exitExpanded,
  }
}
