import { SITE } from '../data/site';

export function extractRouteCode(prefix: string[]): string | null {
  const parts = window.location.pathname.split('/').filter(Boolean);
  if (parts.length >= 2 && prefix.includes(parts[0].toLowerCase())) {
    let decoded = parts[1];
    try {
      decoded = decodeURIComponent(parts[1]);
    } catch (_) {}
    const cleaned = decoded.trim().toUpperCase().replace(/[^A-Z0-9_-]/g, '');
    return cleaned.length >= 2 ? cleaned : null;
  }

  const params = new URLSearchParams(window.location.search);
  const raw = params.get('code') || params.get('roomCode');
  if (raw) {
    const cleaned = raw.trim().toUpperCase().replace(/[^A-Z0-9_-]/g, '');
    return cleaned.length >= 2 ? cleaned : null;
  }

  return null;
}

export function isAndroidDevice(): boolean {
  return /Android/i.test(navigator.userAgent);
}

export function isMobileDevice(): boolean {
  return /Android|iPhone|iPad|iPod/i.test(navigator.userAgent);
}

/**
 * Launches the native app via custom URI or Android Intent and only falls back
 * to Google Play if the browser tab stayed visible/active (preventing false
 * redirects when the OS app-chooser or Vowl app takes foreground).
 *
 * Uses `intentScheme = 'https'` only for paths registered as Android App Links
 * (`/duel`, `/invite`), and `'vowl'` for in-app custom-scheme routes (`verify-email`, `login`).
 */
export function launchAppSafely(
  customSchemeUrl: string,
  intentHostAndPath: string,
  intentScheme: 'https' | 'vowl' = 'https',
  fallbackUrl: string = SITE.playStoreUrl,
): void {
  if (!isMobileDevice()) {
    window.open(fallbackUrl, '_blank', 'noopener,noreferrer');
    return;
  }

  let appOpened = false;
  let timer: number | undefined;

  const markOpened = () => {
    if (document.hidden) {
      appOpened = true;
      if (timer) window.clearTimeout(timer);
      cleanup();
    }
  };

  const onPageHide = () => {
    appOpened = true;
    if (timer) window.clearTimeout(timer);
    cleanup();
  };

  const cleanup = () => {
    document.removeEventListener('visibilitychange', markOpened);
    window.removeEventListener('pagehide', onPageHide);
  };

  document.addEventListener('visibilitychange', markOpened);
  window.addEventListener('pagehide', onPageHide);

  if (isAndroidDevice()) {
    const cleanTarget = intentHostAndPath.replace(/^\/+/, '');
    const intentUrl = `intent://${cleanTarget}#Intent;scheme=${intentScheme};package=${SITE.androidPackageId};S.browser_fallback_url=${encodeURIComponent(fallbackUrl)};end`;
    window.location.href = intentUrl;
    return;
  }

  window.location.href = customSchemeUrl;
  timer = window.setTimeout(() => {
    cleanup();
    if (!appOpened && !document.hidden) {
      window.location.href = fallbackUrl;
    }
  }, 1500);
}

export async function copyCodeWithFeedback(
  code: string,
  buttonEl: HTMLElement | null,
  statusEl: HTMLElement | null,
  defaultLabel: string,
): Promise<void> {
  try {
    await navigator.clipboard.writeText(code);
    if (buttonEl) buttonEl.textContent = '✓ Copied!';
    if (statusEl) statusEl.textContent = `Copied "${code}" to clipboard.`;
  } catch (_) {
    if (statusEl) statusEl.textContent = `Copy manually: ${code}`;
  }

  window.setTimeout(() => {
    if (buttonEl) buttonEl.textContent = defaultLabel;
  }, 2200);
}
