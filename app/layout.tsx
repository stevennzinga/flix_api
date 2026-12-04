import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'FLIX AFRICA — Fondation backend',
  description: 'Fondation Next.js et TypeScript du backend FLIX AFRICA.',
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="fr">
      <body>{children}</body>
    </html>
  );
}
