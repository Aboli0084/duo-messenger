import type { Config } from 'tailwindcss';

const config: Config = {
  content: ['./src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        canvas: '#0D1117',
        surface: '#151B23',
        surfaceMuted: '#1C232D',
        borderSubtle: '#262F3C',
        ink: '#F5F4F0',
        inkMuted: '#9BA3B0',
        accent: '#DF8266',
        slateAccent: '#5C74A6',
        ok: '#2E9E6E',
        warn: '#D8962E',
        danger: '#DC4C4C',
      },
    },
  },
  plugins: [],
};

export default config;
