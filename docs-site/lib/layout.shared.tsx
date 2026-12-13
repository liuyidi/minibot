import type { BaseLayoutProps } from 'fumadocs-ui/layouts/shared';
import { appName, gitConfig } from './shared';

// Plain config only — DocsLayout is a Client Component and rejects I18nAPI methods.
const i18nConfig = {
  defaultLanguage: 'zh',
  languages: ['zh', 'en'],
} as const;

export function baseOptions(locale: string): BaseLayoutProps {
  return {
    i18n: i18nConfig,
    nav: {
      title: appName,
      url: `/${locale}`,
    },
    githubUrl: `https://github.com/${gitConfig.user}/${gitConfig.repo}`,
  };
}
