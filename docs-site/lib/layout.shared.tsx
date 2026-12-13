import type { BaseLayoutProps } from 'fumadocs-ui/layouts/shared';
import type { I18nConfig } from 'fumadocs-core/i18n';
import { appName, gitConfig } from './shared';

// Plain config only — DocsLayout is a Client Component and rejects I18nAPI methods.
const i18nConfig: I18nConfig = {
  defaultLanguage: 'zh',
  languages: ['zh', 'en'],
};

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
