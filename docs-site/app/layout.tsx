import { Inter } from 'next/font/google';
import './global.css';
import type { Metadata } from 'next';
import type { ReactNode } from 'react';

const inter = Inter({
  subsets: ['latin'],
});

export const metadata: Metadata = {
  metadataBase: new URL('https://liuyidi.me/minibot/docs'),
  title: {
    default: 'minibot',
    template: '%s | minibot',
  },
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="zh" className={inter.className} suppressHydrationWarning>
      <body className="flex flex-col min-h-screen">{children}</body>
    </html>
  );
}
