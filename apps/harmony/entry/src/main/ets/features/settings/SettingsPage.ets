import { ConnectionStatus } from 'minibot_client';
import { AppModel } from '../../services/AppModel';
import { BrandPalette } from '../../theme/BrandPalette';
import { ChevronRightIcon, NestedNavBar } from '../../theme/AppIcons';
import { ThemePack } from '../../theme/ThemePacks';
import { AIElementsGallery } from '../chat/AIElementsGallery';
import { DevicesPage } from '../devices/DevicesPage';
import { SettingsGroup, SettingsNavRow } from './SettingsComponents';
import { ServerSettingsPage } from './ServerSettingsPage';

type SettingsRoute =
  | 'root'
  | 'server'
  | 'appearance'
  | 'theme'
  | 'language'
  | 'profile'
  | 'account'
  | 'about'
  | 'developer'
  | 'devices'
  | 'developerDevices'
  | 'aiElements';

@ComponentV2
export struct SettingsPage {
  @Param appModel: AppModel = new AppModel();
  @Param brand: BrandPalette = BrandPalette.Light;
  @Local route: SettingsRoute = 'root';
  @Local draftNickname: string = '';
  @Local draftBio: string = '';

  private get zh(): boolean {
    return this.appModel.preferences.isZh;
  }

  private statusLabel(status: ConnectionStatus): string {
    if (status === 'open') {
      return this.zh ? '已连接' : 'Connected';
    }
    if (status === 'connecting' || status === 'reconnecting') {
      return this.zh ? '连接中' : 'Connecting';
    }
    if (status === 'error') {
      return this.zh ? '错误' : 'Error';
    }
    if (status === 'closed') {
      return this.zh ? '已断开' : 'Closed';
    }
    return this.zh ? '空闲' : 'Idle';
  }

  @Builder
  SubHeader(title: string, onBack: () => void) {
    NestedNavBar({
      title: title,
      brandPrimary: this.brand.primary,
      brandHeading: this.brand.heading,
      brandBorder: this.brand.border,
      brandBackground: this.brand.background,
      onBack: onBack,
    })
  }

  @Builder
  PrefGroup() {
    SettingsGroup({ brand: this.brand, title: this.zh ? '偏好' : 'Preferences' }) {
      SettingsNavRow({
        brand: this.brand,
        title: this.zh ? '主题' : 'Theme',
        value: this.appModel.preferences.themePackLabel,
        icon: $r('app.media.ic_theme'),
        showDivider: true,
        onTap: () => {
          this.route = 'theme';
        }
      })
      SettingsNavRow({
        brand: this.brand,
        title: this.zh ? '外观' : 'Appearance',
        value: this.appModel.preferences.appearanceLabel,
        icon: $r('app.media.ic_appearance'),
        showDivider: true,
        onTap: () => {
          this.route = 'appearance';
        }
      })
      SettingsNavRow({
        brand: this.brand,
        title: this.zh ? '语言' : 'Language',
        value: this.appModel.preferences.languageLabel,
        icon: $r('app.media.ic_globe'),
        showDivider: false,
        onTap: () => {
          this.route = 'language';
        }
      })
    }
  }

  @Builder
  AccountGroup() {
    SettingsGroup({ brand: this.brand, title: this.zh ? '账号与数据' : 'Account & data' }) {
      SettingsNavRow({
        brand: this.brand,
        title: this.zh ? '账号' : 'Account',
        value: this.appModel.preferences.accountHubValue,
        icon: $r('app.media.ic_person_circle'),
        showDivider: true,
        onTap: () => {
          this.route = 'account';
        }
      })
      SettingsNavRow({
        brand: this.brand,
        title: this.zh ? '设备管理' : 'Devices',
        value: '',
        icon: $r('app.media.ic_phone'),
        showDivider: false,
        onTap: () => {
          this.route = 'devices';
        }
      })
    }
  }

  @Builder
  AboutGroup() {
    SettingsGroup({ brand: this.brand, title: this.zh ? '关于' : 'About' }) {
      SettingsNavRow({
        brand: this.brand,
        title: this.zh ? '关于 Minibot' : 'About Minibot',
        value: 'v1.0.0',
        icon: $r('app.media.ic_info'),
        showDivider: true,
        onTap: () => {
          this.route = 'about';
        }
      })
      SettingsNavRow({
        brand: this.brand,
        title: this.zh ? '开发者中心' : 'Developer',
        value: '',
        icon: $r('app.media.ic_hammer'),
        showDivider: false,
        onTap: () => {
          this.route = 'developer';
        }
      })
    }
  }

  build() {
    if (this.route === 'server') {
      ServerSettingsPage({
        appModel: this.appModel,
        brand: this.brand,
        onBack: () => {
          this.route = 'account';
        }
      })
    } else if (this.route === 'devices') {
      DevicesPage({
        appModel: this.appModel,
        brand: this.brand,
        showExit: true,
        onExit: () => {
          this.route = 'root';
        }
      })
    } else if (this.route === 'developerDevices') {
      DevicesPage({
        appModel: this.appModel,
        brand: this.brand,
        showExit: true,
        onExit: () => {
          this.route = 'developer';
        }
      })
    } else if (this.route === 'aiElements') {
      AIElementsGallery({
        brand: this.brand,
        zh: this.zh,
        onBack: () => {
          this.route = 'developer';
        }
      })
    } else if (this.route === 'developer') {
      Column() {
        this.SubHeader(this.zh ? '开发者中心' : 'Developer', () => {
          this.route = 'root';
        })
        Column({ space: 0 }) {
          SettingsGroup({ brand: this.brand, title: '' }) {
            SettingsNavRow({
              brand: this.brand,
              title: this.zh ? '设备' : 'Devices',
              value: '',
              icon: $r('app.media.ic_phone'),
              showDivider: true,
              onTap: () => {
                this.route = 'developerDevices';
              }
            })
            SettingsNavRow({
              brand: this.brand,
              title: 'AI Elements',
              value: '',
              icon: $r('app.media.ic_theme'),
              showDivider: false,
              onTap: () => {
                this.route = 'aiElements';
              }
            })
          }
          Text(this.zh ? '原生能力目录与 UI 组件预览，仅供开发调试。' :
            'Native capability catalog and UI component gallery for development.')
            .fontSize(13)
            .fontColor(this.brand.textSecondary)
            .margin({ top: 16 })
            .width('100%')
        }
        .padding(20)
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)
      .backgroundColor(this.brand.background)
    } else if (this.route === 'appearance') {
      Column() {
        this.SubHeader(this.zh ? '外观' : 'Appearance', () => {
          this.route = 'root';
        })
        ForEach(['system', 'light', 'dark'], (mode: string) => {
          Row() {
            Text(mode === 'light' ? (this.zh ? '浅色' : 'Light') :
              mode === 'dark' ? (this.zh ? '深色' : 'Dark') :
                (this.zh ? '跟随系统' : 'System'))
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.brand.text)
            Blank()
            if (this.appModel.preferences.appearance === mode) {
              Text('✓').fontColor(this.brand.primary)
            }
          }
          .width('100%')
          .padding(16)
          .onClick(() => {
            void this.appModel.preferences.setAppearance(mode);
          })
        }, (mode: string) => mode)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.brand.background)
    } else if (this.route === 'theme') {
      Column() {
        this.SubHeader(this.zh ? '主题' : 'Theme', () => {
          this.route = 'root';
        })
        ForEach(ThemePack.all(), (pack: ThemePack) => {
          Column({ space: 4 }) {
            Row() {
              Text(this.zh ? pack.displayNameZh : pack.displayNameEn)
                .fontSize(16)
                .fontColor(this.brand.heading)
                .fontWeight(FontWeight.Medium)
              Blank()
              if (this.appModel.preferences.themePack === pack.id) {
                Text('✓').fontColor(this.brand.primary)
              }
            }
            Text(pack.descriptionZh)
              .fontSize(13)
              .fontColor(this.brand.textSecondary)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(16)
          .onClick(() => {
            void this.appModel.preferences.setThemePack(pack.id);
          })
        }, (pack: ThemePack) => pack.id)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.brand.background)
    } else if (this.route === 'language') {
      Column() {
        this.SubHeader(this.zh ? '语言' : 'Language', () => {
          this.route = 'root';
        })
        ForEach(['zh', 'en'], (lang: string) => {
          Row() {
            Text(lang === 'zh' ? '简体中文' : 'English')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.brand.text)
            Blank()
            if (this.appModel.preferences.language === lang) {
              Text('✓').fontColor(this.brand.primary)
            }
          }
          .width('100%')
          .padding(16)
          .onClick(() => {
            void this.appModel.preferences.setLanguage(lang);
          })
        }, (lang: string) => lang)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.brand.background)
    } else if (this.route === 'profile') {
      Column({ space: 12 }) {
        this.SubHeader(this.zh ? '个人资料' : 'Profile', () => {
          this.route = 'root';
        })
        TextInput({
          placeholder: this.zh ? '昵称' : 'Nickname',
          text: this.draftNickname.length > 0 ? this.draftNickname : this.appModel.preferences.nickname
        })
          .width('90%')
          .height(44)
          .margin({ left: 16 })
          .onChange((v: string) => {
            this.draftNickname = v;
          })
        TextInput({
          placeholder: this.zh ? '简介' : 'Bio',
          text: this.draftBio.length > 0 ? this.draftBio : this.appModel.preferences.bio
        })
          .width('90%')
          .height(44)
          .margin({ left: 16 })
          .onChange((v: string) => {
            this.draftBio = v;
          })
        Button(this.zh ? '保存' : 'Save')
          .margin({ left: 16, top: 8 })
          .backgroundColor(this.brand.primary)
          .fontColor(this.brand.onPrimary)
          .onClick(() => {
            void (async () => {
              await this.appModel.preferences.setNickname(
                this.draftNickname.length > 0 ? this.draftNickname : this.appModel.preferences.nickname);
              await this.appModel.preferences.setBio(
                this.draftBio.length > 0 ? this.draftBio : this.appModel.preferences.bio);
              this.route = 'root';
            })();
          })
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)
      .backgroundColor(this.brand.background)
    } else if (this.route === 'account') {
      Column() {
        this.SubHeader(this.zh ? '账号' : 'Account', () => {
          this.route = 'root';
        })
        Column({ space: 12 }) {
          Text(this.appModel.preferences.accountHubValue)
            .fontSize(15)
            .fontColor(this.brand.text)
            .width('100%')
          Text(this.zh ?
            '云端登录走 mini-auth。也可在服务器设置中粘贴 Access Token / Gateway secret。' :
            'Cloud login via mini-auth. Or paste Access Token / Gateway secret under Server.')
            .fontSize(13)
            .fontColor(this.brand.textSecondary)
            .width('100%')
          Button(this.zh ? '打开服务器设置' : 'Open server settings')
            .width('100%')
            .height(44)
            .backgroundColor(Color.Transparent)
            .fontColor(this.brand.primary)
            .border({ width: 1, color: this.brand.border })
            .onClick(() => {
              this.route = 'server';
            })
        }
        .padding(20)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)
      .backgroundColor(this.brand.background)
    } else if (this.route === 'about') {
      Column({ space: 8 }) {
        this.SubHeader(this.zh ? '关于 Minibot' : 'About Minibot', () => {
          this.route = 'root';
        })
        Text('Minibot')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.brand.heading)
          .padding({ left: 16, top: 16 })
        Text(this.zh ? 'HarmonyOS 客户端 · 合同对齐 docs/client-api.md' :
          'HarmonyOS client · contract docs/client-api.md')
          .fontSize(14)
          .fontColor(this.brand.textSecondary)
          .padding({ left: 16, right: 16 })
        Text('v1.0.0')
          .fontSize(13)
          .fontColor(this.brand.muted)
          .padding({ left: 16 })
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)
      .backgroundColor(this.brand.background)
    } else {
      // Me root — mirrors iOS SettingsView (profile header + grouped cards).
      Scroll() {
        Column({ space: 28 }) {
          Row({ space: 16 }) {
            Text(this.appModel.preferences.profileInitial)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.brand.onPrimary)
              .width(64)
              .height(64)
              .textAlign(TextAlign.Center)
              .borderRadius(32)
              .backgroundColor(this.brand.primary)

            Column({ space: 4 }) {
              Text(this.appModel.preferences.displayName)
                .fontSize(24)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.brand.heading)
              Text(this.appModel.preferences.displayBio)
                .fontSize(14)
                .fontColor(this.brand.textSecondary)
                .maxLines(2)
              Row({ space: 6 }) {
                Column()
                  .width(6)
                  .height(6)
                  .borderRadius(3)
                  .backgroundColor(this.appModel.connectionStatus === 'open' ?
                    this.brand.green : this.brand.textSecondary)
                  .margin({ top: 4 })
                Text(this.statusLabel(this.appModel.connectionStatus))
                  .fontSize(13)
                  .fontColor(this.brand.textSecondary)
                  .margin({ top: 4 })
              }
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)

            ChevronRightIcon({ color: this.brand.textSecondary, iconSize: 16 })
          }
          .width('100%')
          .padding({ top: 4, bottom: 4 })
          .onClick(() => {
            this.route = 'profile';
          })

          this.PrefGroup()
          this.AccountGroup()
          this.AboutGroup()

          Text(this.zh ? '退出登录' : 'Log out')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.brand.red)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ top: 14, bottom: 14 })
            .onClick(() => {
              void this.appModel.logout();
            })
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 12, bottom: 24 })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
      .align(Alignment.TopStart)
      .scrollBar(BarState.Off)
      .backgroundColor(this.brand.background)
    }
  }
}
