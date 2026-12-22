import { ConnectionStatus } from 'minibot_client';
import { AppModel } from '../../services/AppModel';
import { NestedNavBar } from '../../theme/AppIcons';
import { BrandPalette } from '../../theme/BrandPalette';
import { PreferencesStore } from '../../services/PreferencesStore';

@ComponentV2
export struct ServerSettingsPage {
  @Param appModel: AppModel = new AppModel();
  @Param brand: BrandPalette = BrandPalette.Light;
  @Param onBack: () => void = () => {
  };

  @Local baseUrl: string = '';
  @Local authBase: string = '';
  @Local secret: string = '';
  @Local accessToken: string = '';
  @Local busy: boolean = false;

  aboutToAppear(): void {
    this.baseUrl = this.appModel.preferences.baseUrl;
    this.authBase = this.appModel.preferences.authBaseUrl;
    this.secret = this.appModel.preferences.gatewaySecret;
    this.accessToken = this.appModel.preferences.accessToken;
  }

  private get zh(): boolean {
    return this.appModel.preferences.isZh;
  }

  private statusLabel(status: ConnectionStatus): string {
    if (status === 'open') {
      return this.zh ? '已连接' : 'Connected';
    }
    if (status === 'connecting') {
      return this.zh ? '连接中' : 'Connecting';
    }
    if (status === 'reconnecting') {
      return this.zh ? '重连中' : 'Reconnecting';
    }
    if (status === 'error') {
      return this.zh ? '错误' : 'Error';
    }
    if (status === 'closed') {
      return this.zh ? '已断开' : 'Closed';
    }
    return this.zh ? '空闲' : 'Idle';
  }

  private async saveAndReconnect(): Promise<void> {
    this.busy = true;
    try {
      await this.appModel.preferences.setBaseUrl(this.baseUrl.trim());
      await this.appModel.preferences.setAuthBaseUrl(this.authBase.trim());
      await this.appModel.preferences.setGatewaySecret(this.secret.trim());
      await this.appModel.preferences.setAccessToken(this.accessToken.trim());
      this.appModel.rebuildClient();
      await this.appModel.ensureReady();
    } finally {
      this.busy = false;
    }
  }

  build() {
    Scroll() {
      Column({ space: 12 }) {
        NestedNavBar({
          title: this.zh ? '服务器' : 'Server',
          brandPrimary: this.brand.primary,
          brandHeading: this.brand.heading,
          brandBorder: this.brand.border,
          brandBackground: this.brand.background,
          onBack: () => {
            this.onBack();
          },
        })

        Text('Gateway')
          .fontSize(13)
          .fontColor(this.brand.muted)
          .padding({ left: 16 })

        TextInput({ placeholder: 'Base URL', text: this.baseUrl })
          .width('92%')
          .height(44)
          .margin({ left: 16 })
          .onChange((v: string) => {
            this.baseUrl = v;
          })

        TextInput({
          placeholder: this.zh ? 'Auth Base URL（mini-auth）' : 'Auth Base URL',
          text: this.authBase
        })
          .width('92%')
          .height(44)
          .margin({ left: 16 })
          .onChange((v: string) => {
            this.authBase = v;
          })

        TextInput({
          placeholder: this.zh ? 'Gateway secret（可选）' : 'Gateway secret',
          text: this.secret
        })
          .width('92%')
          .height(44)
          .margin({ left: 16 })
          .onChange((v: string) => {
            this.secret = v;
          })

        TextInput({ placeholder: 'Access Token', text: this.accessToken })
          .width('92%')
          .height(44)
          .margin({ left: 16 })
          .onChange((v: string) => {
            this.accessToken = v;
          })

        Text(this.zh ? '状态' : 'Status')
          .fontSize(13)
          .fontColor(this.brand.muted)
          .padding({ left: 16, top: 8 })

        Text(`${this.zh ? '连接' : 'Connection'}: ${this.statusLabel(this.appModel.connectionStatus)}`)
          .fontSize(14)
          .fontColor(this.brand.text)
          .padding({ left: 16 })

        Text(`Bootstrap: ${this.appModel.bootstrapped ? (this.zh ? '已就绪' : 'Ready') : (this.zh ? '未就绪' : 'Not ready')}`)
          .fontSize(14)
          .fontColor(this.brand.text)
          .padding({ left: 16 })

        if (this.appModel.lastError) {
          Text(this.appModel.lastError)
            .fontSize(13)
            .fontColor(this.brand.red)
            .padding({ left: 16, right: 16 })
        }

        Button(this.busy ? (this.zh ? '保存中...' : 'Saving...') : (this.zh ? '保存并重连' : 'Save & reconnect'))
          .width('92%')
          .margin({ left: 16, top: 12 })
          .backgroundColor(this.brand.primary)
          .fontColor(this.brand.onPrimary)
          .enabled(!this.busy)
          .onClick(() => {
            void this.saveAndReconnect();
          })

        Button(this.zh ? '恢复默认 Gateway' : 'Reset default Gateway')
          .width('92%')
          .margin({ left: 16 })
          .backgroundColor(Color.Transparent)
          .fontColor(this.brand.primary)
          .border({ width: 1, color: this.brand.border })
          .onClick(() => {
            this.baseUrl = PreferencesStore.PRODUCTION_GATEWAY_URL;
          })

        Text(this.zh ?
          '本地 Gateway：模拟器用 http://127.0.0.1:8766，真机用电脑局域网 IP。' :
          'Local Gateway: emulator http://127.0.0.1:8766, device use LAN IP.')
          .fontSize(12)
          .fontColor(this.brand.muted)
          .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.brand.background)
  }
}
