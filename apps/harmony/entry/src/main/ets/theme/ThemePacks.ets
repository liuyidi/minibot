import { BrandPalette } from './BrandPalette';

export type ThemePackId = 'brand' | 'claude' | 'codex';

export class ThemePack {
  id: ThemePackId;
  displayNameZh: string;
  descriptionZh: string;

  constructor(id: ThemePackId, displayNameZh: string, descriptionZh: string) {
    this.id = id;
    this.displayNameZh = displayNameZh;
    this.descriptionZh = descriptionZh;
  }

  get displayNameEn(): string {
    return this.displayNameZh;
  }

  palette(dark: boolean): BrandPalette {
    if (this.id === 'claude') {
      return dark ? BrandPalette.ClaudeDark : BrandPalette.ClaudeLight;
    }
    if (this.id === 'codex') {
      return dark ? BrandPalette.CodexDark : BrandPalette.CodexLight;
    }
    return dark ? BrandPalette.Dark : BrandPalette.Light;
  }

  static Brand: ThemePack = new ThemePack('brand', 'Mini', '白底 / 近黑字，黑主按钮');
  static Claude: ThemePack = new ThemePack('claude', 'Claude', '暖奶油 / 橄榄石墨，陶土强调');
  static Codex: ThemePack = new ThemePack('codex', 'Codex', '冷白 / 石墨，墨色强调');

  static all(): ThemePack[] {
    return [ThemePack.Brand, ThemePack.Claude, ThemePack.Codex];
  }

  static fromId(id: string): ThemePack {
    const found = ThemePack.all().find((p: ThemePack) => p.id === id);
    return found ?? ThemePack.Brand;
  }
}
