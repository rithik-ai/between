import type { Metadata } from 'next';
import './globals.css';

export const metadata: Metadata = {
  title: 'Between Us — Your thoughts. Your memories. Your people.',
  description:
    'A quiet space to write about life, hold on to memories, and share what matters with the people you trust. Private personal digital diary and memory-sharing platform.',
  icons: {
    icon: '/favicon.ico',
  },
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <body className="min-h-screen bg-background text-primary selection:bg-accent/20">
        {children}
      </body>
    </html>
  );
}
