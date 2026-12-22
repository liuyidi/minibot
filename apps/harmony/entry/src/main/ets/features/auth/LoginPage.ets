import { AppModel } from '../../services/AppModel';
import { MiniAuthClient } from '../../services/MiniAuthClient';
import { BrandPalette } from '../../theme/BrandPalette';

@ComponentV2
export struct LoginPage {
  @Param appModel: AppModel = new AppModel();
  @Param brand: BrandPalette = BrandPalette.Light;

  @Local modeRegister: boolean = false;
  @Local email: string = '';
  @Local username: string = '';
  @Local code: string = '';
  @Local sentEmail: string = '';
  @Local debugCode: string = '';
  @Local cooldown: number = 0;
  @Local errorText: string = '';
  @Local loadingSend: boolean = false;
  @Local loadingVerify: boolean = false;
  @Local loadingDemo: boolean = false;
  private cooldownTimer: number = -1;

  aboutToDisappear(): void {
    if (this.cooldownTimer >= 0) {
      clearInterval(this.cooldownTimer);
      this.cooldownTimer = -1;
    }
  }

  private get zh(): boolean {
    return this.appModel.preferences.isZh;
  }

  private get busy(): boolean {
    return this.loadingSend || this.loadingVerify || this.loadingDemo;
  }

  private startCooldown(seconds: number): void {
    this.cooldown = Math.max(seconds, 1);
    if (this.cooldownTimer >= 0) {
      clearInterval(this.cooldownTimer);
    }
    this.cooldownTimer = setInterval((): void => {
      if (this.cooldown <= 1) {
        this.cooldown = 0;
        clearInterval(this.cooldownTimer);
        this.cooldownTimer = -1;
      } else {
        this.cooldown -= 1;
      }
    }, 1000) as number;
  }

  private async startEmail(): Promise<void> {
    if (this.modeRegister && this.username.trim().length === 0) {
      this.errorText = this.zh ? '请输入用户名。' : 'Username is required.';
      return;
    }
    const normalized = this.email.trim().toLowerCase();
    if (normalized.length === 0) {
      this.errorText = this.zh ? '请输入邮箱。' : 'Email is required.';
      return;
    }
    this.errorText = '';
    this.loadingSend = true;
    try {
      const result = await MiniAuthClient.startEmailLogin(
        this.appModel.preferences.authBaseUrl,
        normalized,
      );
      this.sentEmail = result.email.length > 0 ? result.email : normalized;
      this.debugCode = result.debug_code ?? '';
      this.startCooldown(result.resend_after_seconds ?? 60);
      if (this.debugCode.length > 0) {
        this.code = this.debugCode;
      }
    } catch (e) {
      this.errorText = e instanceof Error ? e.message : `${e}`;
    } finally {
      this.loadingSend = false;
    }
  }

  private async submit(): Promise<void> {
    if (this.code.trim().length === 0) {
      await this.startEmail();
      return;
    }
    if (this.modeRegister && this.username.trim().length === 0) {
      this.errorText = this.zh ? '请输入用户名。' : 'Username is required.';
      return;
    }
    const normalized = this.email.trim().toLowerCase();
    if (normalized.length === 0) {
      this.errorText = this.zh ? '请输入邮箱。' : 'Email is required.';
      return;
    }
    this.errorText = '';
    this.loadingVerify = true;
    try {
      const response = await MiniAuthClient.verifyEmailLogin(
        this.appModel.preferences.authBaseUrl,
        normalized,
        this.code,
        this.modeRegister ? this.username : undefined,
      );
      await this.appModel.applyAuthResponse(response);
    } catch (e) {
      this.errorText = e instanceof Error ? e.message : `${e}`;
    } finally {
      this.loadingVerify = false;
    }
  }

  private async runDemo(): Promise<void> {
    this.errorText = '';
    this.loadingDemo = true;
    try {
      const response = await MiniAuthClient.demoLogin(this.appModel.preferences.authBaseUrl);
      await this.appModel.applyAuthResponse(response, true);
    } catch (e) {
      this.errorText = e instanceof Error ? e.message : `${e}`;
    } finally {
      this.loadingDemo = false;
    }
  }

  @Builder
  ProviderStub(title: string, badge: string) {
    Row() {
      Text(title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.brand.heading)
      Blank()
      Text(badge)
        .fontSize(11)
        .fontColor(this.brand.muted)
        .padding({ left: 8, right: 8, top: 4, bottom: 4 })
        .backgroundColor(this.brand.lightGray)
        .borderRadius(8)
    }
    .width('100%')
    .height(48)
    .padding({ left: 16, right: 16 })
    .border({ width: 1, color: this.brand.border })
    .borderRadius(12)
    .opacity(0.7)
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        Text('Minibot')
          .fontSize(36)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.brand.heading)
          .margin({ top: 48, bottom: 4 })

        Text(this.modeRegister ?
          (this.zh ? '创建你的 Minibot 账号' : 'Create your Minibot account') :
          (this.zh ? '欢迎回来' : 'Welcome back'))
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.brand.heading)

        Text(this.zh ? '登录以连接 Gateway' : 'Sign in to connect Gateway')
          .fontSize(15)
          .fontColor(this.brand.textSecondary)

        this.ProviderStub(
          this.zh ? '使用 Google 继续' : 'Continue with Google',
          this.zh ? '暂未接入' : 'Soon')
        this.ProviderStub(
          this.zh ? '使用 GitHub 继续' : 'Continue with GitHub',
          this.zh ? '暂未接入' : 'Soon')

        Text(this.zh ? '或' : 'or')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.brand.muted)
          .width('100%')
          .textAlign(TextAlign.Center)

        Row({ space: 12 }) {
          Text(this.zh ? '登录' : 'Sign in')
            .fontColor(this.modeRegister ? this.brand.textSecondary : this.brand.primary)
            .fontWeight(this.modeRegister ? FontWeight.Regular : FontWeight.Medium)
            .onClick(() => {
              this.modeRegister = false;
            })
          Text(this.zh ? '注册' : 'Register')
            .fontColor(this.modeRegister ? this.brand.primary : this.brand.textSecondary)
            .fontWeight(this.modeRegister ? FontWeight.Medium : FontWeight.Regular)
            .onClick(() => {
              this.modeRegister = true;
            })
        }
        .width('100%')

        if (this.modeRegister) {
          TextInput({ placeholder: this.zh ? '用户名' : 'Username', text: this.username })
            .width('100%')
            .height(48)
            .onChange((v: string) => {
              this.username = v;
            })
        }

        TextInput({ placeholder: this.zh ? '邮箱' : 'Email', text: this.email })
          .width('100%')
          .height(48)
          .type(InputType.Email)
          .onChange((v: string) => {
            this.email = v;
          })

        TextInput({ placeholder: this.zh ? '验证码' : 'Code', text: this.code })
          .width('100%')
          .height(48)
          .type(InputType.Number)
          .onChange((v: string) => {
            this.code = v;
          })

        if (this.sentEmail.length > 0) {
          Text(this.zh ? `验证码已发送至 ${this.sentEmail}` : `Code sent to ${this.sentEmail}`)
            .fontSize(13)
            .fontColor(this.brand.textSecondary)
            .width('100%')
        }

        if (this.debugCode.length > 0) {
          Text(`debug: ${this.debugCode}`)
            .fontSize(12)
            .fontColor(this.brand.yellow)
            .width('100%')
        }

        if (this.errorText.length > 0) {
          Text(this.errorText)
            .fontSize(13)
            .fontColor(this.brand.red)
            .width('100%')
            .padding(12)
            .backgroundColor('#FFF1F0')
            .borderRadius(10)
        }

        Button(this.loadingVerify ? (this.zh ? '登录中...' : 'Continuing...') :
          this.loadingSend ? (this.zh ? '发送中...' : 'Sending...') :
            (this.zh ? '继续' : 'Continue'))
          .width('100%')
          .height(48)
          .backgroundColor(this.brand.primary)
          .fontColor(this.brand.onPrimary)
          .enabled(!this.busy)
          .onClick(() => {
            void this.submit();
          })

        Button(this.cooldown > 0 ?
          (this.zh ? `重新发送 (${this.cooldown}s)` : `Resend (${this.cooldown}s)`) :
          (this.zh ? '发送验证码' : 'Send code'))
          .width('100%')
          .height(44)
          .backgroundColor(Color.Transparent)
          .fontColor(this.brand.primary)
          .border({ width: 1, color: this.brand.border })
          .enabled(!this.busy && this.cooldown === 0)
          .onClick(() => {
            void this.startEmail();
          })

        Button(this.loadingDemo ? (this.zh ? 'Demo 登录中...' : 'Demo...') :
          (this.zh ? 'Demo 访客登录' : 'Continue as Demo'))
          .width('100%')
          .height(44)
          .backgroundColor(Color.Transparent)
          .fontColor(this.brand.textSecondary)
          .enabled(!this.busy)
          .onClick(() => {
            void this.runDemo();
          })

        Text(this.zh ?
          '也可用 Gateway secret（设置 → 服务器）跳过登录。' :
          'Or set a Gateway secret in Settings → Server.')
          .fontSize(12)
          .fontColor(this.brand.muted)
          .margin({ top: 12 })
      }
      .width('100%')
      .padding(24)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.brand.background)
  }
}
