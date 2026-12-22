import { ConnectionStatus, SessionSummary } from 'minibot_client';
import { AppModel } from '../../services/AppModel';
import { BrandPalette } from '../../theme/BrandPalette';
import { ChatPage } from '../chat/ChatPage';

@ComponentV2
export struct SessionsPage {
  @Param appModel: AppModel = new AppModel();
  @Param brand: BrandPalette = BrandPalette.Light;
  @Local selectedSession: SessionSummary | null = null;
  @Local confirmDelete: SessionSummary | null = null;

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

  private statusColor(status: ConnectionStatus): ResourceColor {
    if (status === 'open') {
      return this.brand.green;
    }
    if (status === 'error') {
      return this.brand.red;
    }
    if (status === 'connecting' || status === 'reconnecting') {
      return this.brand.yellow;
    }
    return this.brand.gray;
  }

  private async doDelete(session: SessionSummary): Promise<void> {
    try {
      await this.appModel.deleteSession(session);
      if (this.selectedSession && this.selectedSession.key === session.key) {
        this.selectedSession = null;
      }
    } catch (e) {
      this.appModel.setLastError(e instanceof Error ? e.message : `${e}`);
    } finally {
      this.confirmDelete = null;
    }
  }

  @Builder
  DeleteAction(session: SessionSummary) {
    Row() {
      Text(this.zh ? '删除' : 'Delete')
        .fontSize(14)
        .fontColor(Color.White)
        .width(72)
        .height('100%')
        .textAlign(TextAlign.Center)
        .backgroundColor(this.brand.red)
        .onClick(() => {
          this.confirmDelete = session;
        })
    }
    .height('100%')
  }

  build() {
    if (this.selectedSession) {
      ChatPage({
        appModel: this.appModel,
        brand: this.brand,
        session: this.selectedSession,
        onBack: () => {
          this.selectedSession = null;
        }
      })
    } else {
      Column() {
        Row() {
          Row({ space: 6 }) {
            Column()
              .width(8)
              .height(8)
              .borderRadius(4)
              .backgroundColor(this.statusColor(this.appModel.connectionStatus))
            Text(this.statusLabel(this.appModel.connectionStatus))
              .fontSize(12)
              .fontColor(this.brand.textSecondary)
              .fontWeight(FontWeight.Medium)
          }

          Blank()

          Text(this.zh ? '对话' : 'Chat')
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.brand.heading)

          Blank()

          Row({ space: 8 }) {
            Text(this.zh ? '刷新' : 'Refresh')
              .fontSize(14)
              .fontColor(this.brand.primary)
              .onClick(() => {
                void this.appModel.ensureReady();
              })
            Text(this.zh ? '新建' : 'New')
              .fontSize(14)
              .fontColor(this.appModel.isBusy ? this.brand.gray : this.brand.primary)
              .onClick(() => {
                if (this.appModel.isBusy) {
                  return;
                }
                void this.appModel.createSession().catch((e: Error) => {
                  this.appModel.setLastError(e.message);
                });
              })
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })

        Divider().color(this.brand.border)

        if (this.appModel.lastError) {
          Text(this.appModel.lastError)
            .fontSize(13)
            .fontColor(this.brand.red)
            .padding(16)
            .width('100%')
        }

        List() {
          ForEach(this.appModel.sessions, (session: SessionSummary) => {
            ListItem() {
              Column({ space: 4 }) {
                Text(session.title.length > 0 ? session.title : (this.zh ? '未命名会话' : 'Untitled'))
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.brand.heading)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(session.preview.length > 0 ? session.preview : session.key)
                  .fontSize(13)
                  .fontColor(this.brand.textSecondary)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .padding({ left: 16, right: 16, top: 14, bottom: 14 })
            }
            .swipeAction({
              end: {
                builder: () => {
                  this.DeleteAction(session);
                }
              }
            })
            .onClick(() => {
              this.selectedSession = session;
            })
          }, (session: SessionSummary) => session.key)
        }
        .width('100%')
        .layoutWeight(1)
        .divider({ strokeWidth: 0.5, color: this.brand.border, startMargin: 16, endMargin: 16 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.brand.background)
      .bindSheet(this.confirmDelete !== null, this.DeleteSheet(), {
        height: SheetSize.FIT_CONTENT,
        dragBar: true,
        showClose: false,
        onDisappear: () => {
          this.confirmDelete = null;
        }
      })
    }
  }

  @Builder
  DeleteSheet() {
    Column({ space: 12 }) {
      Text(this.zh ? '删除会话？' : 'Delete session?')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.brand.heading)
        .width('100%')
      Text(this.zh ? '删除后无法恢复。' : 'This cannot be undone.')
        .fontSize(14)
        .fontColor(this.brand.textSecondary)
        .width('100%')
      Button(this.zh ? '删除' : 'Delete')
        .width('100%')
        .height(44)
        .backgroundColor(this.brand.red)
        .fontColor(Color.White)
        .onClick(() => {
          if (this.confirmDelete) {
            void this.doDelete(this.confirmDelete);
          }
        })
      Button(this.zh ? '取消' : 'Cancel')
        .width('100%')
        .height(44)
        .backgroundColor(Color.Transparent)
        .fontColor(this.brand.textSecondary)
        .border({ width: 1, color: this.brand.border })
        .onClick(() => {
          this.confirmDelete = null;
        })
    }
    .width('100%')
    .padding(20)
    .alignItems(HorizontalAlign.Start)
  }
}
