export const adminDarkTokens = {
  background: '#08111f',
  surface: '#101b2d',
  surfaceRaised: '#17243a',
  foreground: '#f8fafc',
  muted: '#94a3b8',
  line: '#334155',
  accent: '#2dd4bf',
  accentSoft: '#0f766e',
  warning: '#f59e0b',
  danger: '#ef4444',
  success: '#22c55e',
} as const;

export type AdminDarkTokenName = keyof typeof adminDarkTokens;
