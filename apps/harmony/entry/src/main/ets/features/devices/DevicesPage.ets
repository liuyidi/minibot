import { pasteboard } from '@kit.BasicServicesKit';
import { vibrator } from '@kit.SensorServiceKit';
import { common } from '@kit.AbilityKit';
import { Want } from '@kit.AbilityKit';
import { AppModel } from '../../services/AppModel';
import { NestedNavBar } from '../../theme/AppIcons';
import { BrandPalette } from '../../theme/BrandPalette';
import {
  categoryTitle,
  DEVICE_CATEGORIES,
  DeviceToolCategoryId,
  DeviceToolItem,
  toolsInCategory,
} from './DeviceTool';

@ComponentV2
export struct DevicesPage {
  @Param appModel: AppModel = new AppModel();
  @Param brand: BrandPalette = BrandPalette.Light;
  /** When provided (e.g. from Developer center), show a back affordance on the catalog root. */
  @Param showExit: boolean = false;
  @Param onExit: () => void = () => {
  };
  @Local selected: DeviceToolItem | null = null;
  @Local trialResult: string = '';

  private get zh(): boolean {
    return this.appModel.preferences.isZh;
  }

  private async tryTool(tool: DeviceToolItem): Promise<void> {
    this.trialResult = '';
    try {
      if (tool.id === 'haptics') {
        await vibrator.startVibration({ type: 'time', duration: 40 }, { id: 0, usage: 'touch' });
        this.trialResult = this.zh ? '已触发短震' : 'Vibrated';
        return;
      }
      if (tool.id === 'pasteboard') {
        const pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, 'Hello from Minibot Harmony');
        const board = pasteboard.getSystemPasteboard();
        await board.setData(pasteData);
        const read = await board.getData();
        const primary: string = read.getPrimaryText();
        this.trialResult = this.zh ? `剪贴板: ${primary}` : `Pasteboard: ${primary}`;
        return;
      }
      if (tool.id === 'localStorage' || tool.id === 'keychain') {
        this.trialResult = this.zh ?
          `语言=${this.appModel.preferences.language} · 主题=${this.appModel.preferences.themePack}` :
          `lang=${this.appModel.preferences.language} · theme=${this.appModel.preferences.themePack}`;
        return;
      }
      if (tool.id === 'network') {
        this.trialResult =
          `${this.appModel.preferences.baseUrl} · ${this.appModel.connectionStatus} · bootstrap=${this.appModel.bootstrapped}`;
        return;
      }
      if (tool.id === 'brightness') {
        this.trialResult = this.zh ?
          '亮度读写需 settings 权限 / Display Kit，当前为目录占位。' :
          'Brightness needs settings permission / Display Kit (catalog placeholder).';
        return;
      }
      if (tool.id === 'share') {
        const text = this.zh ? '来自 Minibot Harmony 的分享试用' : 'Share trial from Minibot Harmony';
        const shareData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
        await pasteboard.getSystemPasteboard().setData(shareData);
        this.trialResult = this.zh ? '已写入剪贴板（系统分享 Kit 可后续接入）' :
          'Copied to clipboard (system share Kit later)';
        return;
      }
      if (tool.id === 'deepLink' || tool.id === 'maps' || tool.id === 'phoneSms') {
        const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
        const want: Want = {
          action: 'ohos.want.action.viewData',
          uri: tool.id === 'phoneSms' ? 'tel:10086' :
            tool.id === 'maps' ? 'https://maps.apple.com/?q=Beijing' :
              'https://bot.liuyidi.me',
        };
        await ctx.startAbility(want);
        this.trialResult = this.zh ? '已唤起系统能力' : 'Opened system capability';
        return;
      }
      if (tool.id === 'location') {
        this.trialResult = this.zh ? '定位试用需额外权限与 Location Kit，当前为目录占位。' :
          'Location try needs Location Kit + permission (catalog placeholder).';
        return;
      }
      if (tool.id === 'photos') {
        this.trialResult = this.zh ? '相册试用：聊天页已支持选图附件。' :
          'Photos: chat page supports image attachments.';
        return;
      }
      this.trialResult = this.zh ? '此能力目前仅作目录占位，后续可接系统 Kit。' :
        'Catalog placeholder — wire system Kit later.';
    } catch (e) {
      this.trialResult = e instanceof Error ? e.message : `${e}`;
    }
  }

  @Builder
  DetailView() {
    Column({ space: 12 }) {
      NestedNavBar({
        title: this.selected ? this.selected.title(this.zh) : '',
        brandPrimary: this.brand.primary,
        brandHeading: this.brand.heading,
        brandBorder: this.brand.border,
        brandBackground: this.brand.background,
        onBack: () => {
          this.selected = null;
          this.trialResult = '';
        },
      })

      if (this.selected) {
        Text(this.selected.subtitle(this.zh))
          .fontSize(15)
          .fontColor(this.brand.text)
          .padding({ left: 16, right: 16 })
        Text(this.selected.note(this.zh))
          .fontSize(13)
          .fontColor(this.brand.textSecondary)
          .padding({ left: 16, right: 16 })
        Text(this.zh ? `示例：${this.selected.examplesZh}` : `Examples: ${this.selected.examplesEn}`)
          .fontSize(13)
          .fontColor(this.brand.muted)
          .padding({ left: 16, right: 16 })

        Button(this.zh ? '试用' : 'Try')
          .margin({ left: 16, top: 8 })
          .backgroundColor(this.brand.primary)
          .fontColor(this.brand.onPrimary)
          .enabled(this.selected.tryable)
          .onClick(() => {
            void this.tryTool(this.selected as DeviceToolItem);
          })

        if (!this.selected.tryable) {
          Text(this.zh ? '当前为目录项，完整试用需额外 Kit / 权限。' :
            'Catalog entry — full try needs extra Kit / permission.')
            .fontSize(12)
            .fontColor(this.brand.muted)
            .padding({ left: 16, right: 16 })
        }

        if (this.trialResult.length > 0) {
          Text(this.trialResult)
            .fontSize(13)
            .fontColor(this.brand.muted)
            .padding({ left: 16, right: 16 })
        }
      }
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(this.brand.background)
  }

  build() {
    if (this.selected) {
      this.DetailView()
    } else {
      Column() {
        if (this.showExit) {
          NestedNavBar({
            title: this.zh ? '设备' : 'Devices',
            brandPrimary: this.brand.primary,
            brandHeading: this.brand.heading,
            brandBorder: this.brand.border,
            brandBackground: this.brand.background,
            onBack: () => {
              this.onExit();
            },
          })
        }

        Text(this.zh ? '能力目录（对齐 Android / iOS Devices）' :
          'Capability catalog (parity with Android / iOS)')
          .fontSize(13)
          .fontColor(this.brand.textSecondary)
          .padding({ left: 20, right: 20, top: this.showExit ? 8 : 16, bottom: 8 })
          .width('100%')

        List() {
          ForEach(DEVICE_CATEGORIES, (cat: DeviceToolCategoryId) => {
            ListItemGroup({ header: this.CategoryHeader(cat) }) {
              ForEach(toolsInCategory(cat), (tool: DeviceToolItem) => {
                ListItem() {
                  Column({ space: 4 }) {
                    Row() {
                      Text(tool.title(this.zh))
                        .fontSize(16)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(this.brand.heading)
                      Blank()
                      if (tool.tryable) {
                        Text(this.zh ? '可试用' : 'Try')
                          .fontSize(11)
                          .fontColor(this.brand.green)
                      }
                    }
                    .width('100%')
                    Text(tool.subtitle(this.zh))
                      .fontSize(13)
                      .fontColor(this.brand.textSecondary)
                  }
                  .width('100%')
                  .alignItems(HorizontalAlign.Start)
                  .padding({ left: 16, right: 16, top: 12, bottom: 12 })
                }
                .onClick(() => {
                  this.selected = tool;
                  this.trialResult = '';
                })
              }, (tool: DeviceToolItem) => tool.id)
            }
          }, (cat: DeviceToolCategoryId) => cat)
        }
        .width('100%')
        .layoutWeight(1)
        .divider({ strokeWidth: 0.5, color: this.brand.border, startMargin: 16, endMargin: 16 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.brand.background)
    }
  }

  @Builder
  CategoryHeader(cat: DeviceToolCategoryId) {
    Text(categoryTitle(cat, this.zh))
      .fontSize(12)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.brand.muted)
      .width('100%')
      .padding({ left: 16, right: 16, top: 14, bottom: 6 })
      .backgroundColor(this.brand.background)
  }
}
