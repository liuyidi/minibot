import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { ThemePack } from '../theme/ThemePacks';
import { AuthUser } from './MiniAuthClient';
import { MiniAuthClient } from './MiniAuthClient';

@ObservedV2
export class PreferencesStore {
  static readonly PRODUCTION_GATEWAY_URL: string = 'https://bot.liuyidi.me';

  private static readonly KEY_BASE_URL: string = 'minibot.baseUrl';
  private static readonly KEY_AUTH_BASE_URL: string = 'minibot.authBaseUrl';
  private static readonly KEY_SECRET: string = 'minibot.gatewaySecret';
  private static readonly KEY_ACCESS_TOKEN: string = 'minibot.accessToken';
  private static readonly KEY_REFRESH_TOKEN: string = 'minibot.refreshToken';
  private static readonly KEY_TOKEN_EXPIRES_AT: string = 'minibot.tokenExpiresAt';
  private static readonly KEY_AUTH_EMAIL: string = 'minibot.authEmail';
  private static readonly KEY_GUEST: string = 'minibot.guestMode';
  private static readonly KEY_APPEARANCE: string = 'minibot.appearance';
  private static readonly KEY_THEME_PACK: string = 'minibot.themePack';
  private static readonly KEY_LANGUAGE: string = 'minibot.language';
  private static readonly KEY_NICKNAME: string = 'minibot.nickname';
  private static readonly KEY_BIO: string = 'minibot.bio';

  private prefs: preferences.Preferences | null = null;

  @Trace baseUrl: string = PreferencesStore.PRODUCTION_GATEWAY_URL;
  @Trace authBaseUrl: string = MiniAuthClient.DEFAULT_BASE_URL;
  @Trace gatewaySecret: string = '';
  @Trace accessToken: string = '';
  @Trace refreshToken: string = '';
  @Trace tokenExpiresAt: number = 0;
  @Trace authEmail: string = '';
  @Trace isGuest: boolean = false;
  @Trace appearance: string = 'system';
  @Trace themePack: string = 'brand';
  @Trace language: string = 'zh';
  @Trace nickname: string = '';
  @Trace bio: string = '';

  async init(context: common.UIAbilityContext): Promise<void> {
    this.prefs = await preferences.getPreferences(context, 'minibot_prefs');
    this.baseUrl = await this.getString(PreferencesStore.KEY_BASE_URL, PreferencesStore.PRODUCTION_GATEWAY_URL);
    this.authBaseUrl = await this.getString(PreferencesStore.KEY_AUTH_BASE_URL, MiniAuthClient.DEFAULT_BASE_URL);
    this.gatewaySecret = await this.getString(PreferencesStore.KEY_SECRET, '');
    this.accessToken = await this.getString(PreferencesStore.KEY_ACCESS_TOKEN, '');
    this.refreshToken = await this.getString(PreferencesStore.KEY_REFRESH_TOKEN, '');
    this.tokenExpiresAt = await this.getNumber(PreferencesStore.KEY_TOKEN_EXPIRES_AT, 0);
    this.authEmail = await this.getString(PreferencesStore.KEY_AUTH_EMAIL, '');
    this.isGuest = await this.getBoolean(PreferencesStore.KEY_GUEST, false);
    this.appearance = await this.getString(PreferencesStore.KEY_APPEARANCE, 'system');
    this.themePack = await this.getString(PreferencesStore.KEY_THEME_PACK, 'brand');
    this.language = await this.getString(PreferencesStore.KEY_LANGUAGE, 'zh');
    this.nickname = await this.getString(PreferencesStore.KEY_NICKNAME, '');
    this.bio = await this.getString(PreferencesStore.KEY_BIO, '');
  }

  get isZh(): boolean {
    return this.language !== 'en';
  }

  get themePackId(): ThemePack {
    return ThemePack.fromId(this.themePack);
  }

  get appearanceLabel(): string {
    if (this.appearance === 'light') {
      return this.isZh ? '浅色' : 'Light';
    }
    if (this.appearance === 'dark') {
      return this.isZh ? '深色' : 'Dark';
    }
    return this.isZh ? '跟随系统' : 'System';
  }

  get languageLabel(): string {
    return this.isZh ? '简体中文' : 'English';
  }

  get themePackLabel(): string {
    return this.isZh ? this.themePackId.displayNameZh : this.themePackId.displayNameEn;
  }

  get displayName(): string {
    const n = this.nickname.trim();
    return n.length === 0 ? (this.isZh ? 'Minibot 用户' : 'Minibot User') : n;
  }

  get profileInitial(): string {
    return this.displayName.substring(0, 1).toUpperCase();
  }

  get displayBio(): string {
    const b = this.bio.trim();
    if (b.length > 0) {
      return b;
    }
    if (this.accessToken.length > 0) {
      return this.isZh ? '已登录' : 'Signed in';
    }
    return this.isZh ? '点按编辑个人资料' : 'Tap to edit profile';
  }

  get accountHubValue(): string {
    if (this.accessToken.length === 0) {
      return this.isZh ? '未绑定' : 'Unbound';
    }
    const email = this.authEmail.trim();
    if (email.length > 0) {
      return email;
    }
    if (this.isGuest) {
      return this.isZh ? 'Demo 访客' : 'Demo guest';
    }
    const token = this.accessToken;
    if (token.length <= 10) {
      return token;
    }
    return `${token.substring(0, 6)}…${token.substring(token.length - 4)}`;
  }

  get needsLogin(): boolean {
    return this.accessToken.length === 0 && this.gatewaySecret.length === 0;
  }

  get isAccessTokenExpired(): boolean {
    if (this.tokenExpiresAt <= 0) {
      return false;
    }
    return Date.now() >= this.tokenExpiresAt - 60_000;
  }

  get isLocalGateway(): boolean {
    try {
      const withoutScheme = this.baseUrl.replace(/^https?:\/\//i, '');
      const host = withoutScheme.split('/')[0].split(':')[0].toLowerCase();
      return host === '127.0.0.1' || host === 'localhost' || host === '::1';
    } catch (_e) {
      return false;
    }
  }

  async setBaseUrl(value: string): Promise<void> {
    this.baseUrl = value;
    await this.putString(PreferencesStore.KEY_BASE_URL, value);
  }

  async setAuthBaseUrl(value: string): Promise<void> {
    this.authBaseUrl = value;
    await this.putString(PreferencesStore.KEY_AUTH_BASE_URL, value);
  }

  async setGatewaySecret(value: string): Promise<void> {
    this.gatewaySecret = value;
    await this.putString(PreferencesStore.KEY_SECRET, value);
  }

  async setAccessToken(value: string): Promise<void> {
    this.accessToken = value;
    await this.putString(PreferencesStore.KEY_ACCESS_TOKEN, value);
  }

  async setRefreshToken(value: string): Promise<void> {
    this.refreshToken = value;
    await this.putString(PreferencesStore.KEY_REFRESH_TOKEN, value);
  }

  async setTokenExpiresAt(value: number): Promise<void> {
    this.tokenExpiresAt = value;
    await this.putNumber(PreferencesStore.KEY_TOKEN_EXPIRES_AT, value);
  }

  async setAuthEmail(value: string): Promise<void> {
    this.authEmail = value;
    await this.putString(PreferencesStore.KEY_AUTH_EMAIL, value);
  }

  async setIsGuest(value: boolean): Promise<void> {
    this.isGuest = value;
    await this.putBoolean(PreferencesStore.KEY_GUEST, value);
  }

  async setAppearance(value: string): Promise<void> {
    this.appearance = value;
    await this.putString(PreferencesStore.KEY_APPEARANCE, value);
  }

  async setThemePack(value: string): Promise<void> {
    this.themePack = value;
    await this.putString(PreferencesStore.KEY_THEME_PACK, value);
  }

  async setLanguage(value: string): Promise<void> {
    this.language = value;
    await this.putString(PreferencesStore.KEY_LANGUAGE, value);
  }

  async setNickname(value: string): Promise<void> {
    this.nickname = value;
    await this.putString(PreferencesStore.KEY_NICKNAME, value);
  }

  async setBio(value: string): Promise<void> {
    this.bio = value;
    await this.putString(PreferencesStore.KEY_BIO, value);
  }

  async applyAuthSession(
    user: AuthUser,
    accessToken: string,
    refreshToken: string,
    expiresIn: number,
    asGuest: boolean = false,
  ): Promise<void> {
    await this.setAccessToken(accessToken);
    await this.setRefreshToken(refreshToken);
    await this.setTokenExpiresAt(Date.now() + expiresIn * 1000);
    await this.setAuthEmail(user.email);
    await this.setIsGuest(asGuest);
    const nick = user.nickname.trim();
    if (nick.length > 0) {
      await this.setNickname(nick);
    }
    if (user.bio && user.bio.trim().length > 0) {
      await this.setBio(user.bio.trim());
    }
    if (this.isLocalGateway) {
      await this.setBaseUrl(PreferencesStore.PRODUCTION_GATEWAY_URL);
    }
  }

  async clearAuth(): Promise<void> {
    await this.setAccessToken('');
    await this.setRefreshToken('');
    await this.setTokenExpiresAt(0);
    await this.setAuthEmail('');
    await this.setIsGuest(false);
    await this.setGatewaySecret('');
  }

  private async getString(key: string, fallback: string): Promise<string> {
    if (!this.prefs) {
      return fallback;
    }
    const value = await this.prefs.get(key, fallback);
    return typeof value === 'string' ? value : fallback;
  }

  private async getNumber(key: string, fallback: number): Promise<number> {
    if (!this.prefs) {
      return fallback;
    }
    const value = await this.prefs.get(key, fallback);
    return typeof value === 'number' ? value : fallback;
  }

  private async getBoolean(key: string, fallback: boolean): Promise<boolean> {
    if (!this.prefs) {
      return fallback;
    }
    const value = await this.prefs.get(key, fallback);
    return typeof value === 'boolean' ? value : fallback;
  }

  private async putString(key: string, value: string): Promise<void> {
    if (!this.prefs) {
      return;
    }
    await this.prefs.put(key, value);
    await this.prefs.flush();
  }

  private async putNumber(key: string, value: number): Promise<void> {
    if (!this.prefs) {
      return;
    }
    await this.prefs.put(key, value);
    await this.prefs.flush();
  }

  private async putBoolean(key: string, value: boolean): Promise<void> {
    if (!this.prefs) {
      return;
    }
    await this.prefs.put(key, value);
    await this.prefs.flush();
  }
}
