import { source } from '@/lib/source';
import { DocsLayout } from 'fumadocs-ui/layouts/docs';
import { baseOptions } from '@/lib/layout.shared';
import { Provider } from '@/components/provider';
import { i18n } from '@/lib/i18n';
import { notFound } from 'next/navigation';
import type { ReactNode } from 'react';

export default async function Layout({
  params,
  children,
}: {
  params: Promise<{ lang: string }>;
  children: ReactNode;
}) {
  const { lang } = await params;
  if (!i18n.languages.includes(lang as 'zh' | 'en')) notFound();
  const locale = lang as 'zh' | 'en';

  return (
    <Provider locale={locale}>
      <DocsLayout tree={source.getPageTree(locale)} {...baseOptions(locale)}>
        {children}
      </DocsLayout>
    </Provider>
  );
}

export function generateStaticParams() {
  return i18n.languages.map((lang) => ({ lang }));
}
