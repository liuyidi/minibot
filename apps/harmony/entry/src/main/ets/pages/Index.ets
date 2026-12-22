import { common } from '@kit.AbilityKit';
import { LoginPage } from '../features/auth/LoginPage';
import { SessionsPage } from '../features/sessions/SessionsPage';
import { SettingsPage } from '../features/settings/SettingsPage';
import { AppModel } from '../services/AppModel';
import { BrandPalette } from '../theme/BrandPalette';
import { TabChatIcon, TabMeIcon } from '../theme/AppIcons';

type MainTab = 'chat' | 'me';

@Entry
@ComponentV2
struct Index {
  @Local appModel: AppModel = new AppModel();
  @Local tab: MainTab = 'chat';
  @Local systemDark: boolean = false;
  @Local statusBarVp: number = 0;
  @Local navBarVp: number = 0;

  aboutToAppear(): void {
    this.statusBarVp = AppStorage.get<number>('statusBarHeightVp') ?? 0;
    this.navBarVp = AppStorage.get<number>('navBarHeightVp') ?? 0;
    const host = this.getUIContext().getHostContext();
    if (host) {
      void this.appModel.init(host as common.UIAbilityContext);
    }
  }

  private get brand(): BrandPalette {
    // Touch authEpoch so login/logout re-renders the root gate.
    if (this.appModel.authEpoch < 0) {
      return BrandPalette.Light;
    }
    const appearance = this.appModel.preferences.appearance;
    let dark = this.systemDark;
    if (appearance === 'light') {
      dark = false;
    } else if (appearance === 'dark') {
      dark = true;
    }
    return this.appModel.preferences.themePackId.palette(dark);
  }

  private get zh(): boolean {
    return this.appModel.preferences.isZh;
  }

  private get showLogin(): boolean {
    return this.appModel.authEpoch >= 0 && this.appModel.needsLogin;
  }

  @Builder
  TabItem(id: MainTab, titleZh: string, titleEn: string) {
    Column({ space: 4 }) {
      if (id === 'chat') {
        TabChatIcon({
          color: this.tab === id ? this.brand.tabIconSelected : this.brand.tabIconDefault,
          iconSize: 22
        })
      } else {
        TabMeIcon({
          color: this.tab === id ? this.brand.tabIconSelected : this.brand.tabIconDefault,
          iconSize: 22
        })
      }
      Text(this.zh ? titleZh : titleEn)
        .fontSize(11)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.tab === id ? this.brand.tabIconSelected : this.brand.tabIconDefault)
    }
    .layoutWeight(1)
    .padding({ top: 8, bottom: 4 })
    .onClick(() => {
      this.tab = id;
    })
  }

  build() {
    Column() {
      // Status-bar spacer (edge-to-edge window).
      Column()
        .width('100%')
        .height(this.statusBarVp)
        .backgroundColor(this.brand.background)

      if (!this.appModel.ready) {
        Column() {
          LoadingProgress().width(40).height(40)
          Text(this.zh ? '加载中…' : 'Loading…')
            .fontSize(14)
            .fontColor(this.brand.textSecondary)
            .margin({ top: 12 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.brand.background)
      } else if (this.showLogin) {
        Column() {
          LoginPage({ appModel: this.appModel, brand: this.brand })
        }
        .width('100%')
        .layoutWeight(1)
      } else {
        Column() {
          if (this.tab === 'chat') {
            SessionsPage({ appModel: this.appModel, brand: this.brand })
          } else {
            SettingsPage({ appModel: this.appModel, brand: this.brand })
          }
        }
        .width('100%')
        .layoutWeight(1)

        Column() {
          Divider().color(this.brand.border).height(0.5)
          Row() {
            this.TabItem('chat', '对话', 'Chat')
            this.TabItem('me', '我的', 'Me')
          }
          .width('100%')
          Column()
            .width('100%')
            .height(this.navBarVp)
            .backgroundColor(this.brand.card)
        }
        .width('100%')
        .backgroundColor(this.brand.card)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.brand.background)
  }
}
