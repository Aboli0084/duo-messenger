import type { Config } from 'tailwindcss';

const config: Config = {
  content: ['./src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        canvas: '#09090B',
        surface: '#111115',
        surfaceMuted: '#18181E',
        borderSubtle: 'rgba(255,255,255,0.08)',
        ink: '#FAFAFA',
        inkMuted: '#8E8E93',
        accent: '#FF5E7E',
        accentEnd: '#FF8A65',
        slateAccent: '#6E8BFF',
        ok: '#30D158',
        warn: '#FFB340',
        danger: '#FF453A',
      },
    },
  },
  plugins: [],
};

export default config;
