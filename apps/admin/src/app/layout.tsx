import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'DUO Operations Console',
  description: 'Zero-knowledge administrative dashboard for DUO Private Couple Messenger',
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className="dark">
      <body className="min-h-screen bg-canvas text-ink antialiased">{children}</body>
    </html>
  );
}
