import { NestedNavBar } from '../../theme/AppIcons';
import { BrandPalette } from '../../theme/BrandPalette';

class GalleryItem {
  title: string;
  subtitle: string;

  constructor(title: string, subtitle: string) {
    this.title = title;
    this.subtitle = subtitle;
  }
}

const GALLERY_ITEMS: GalleryItem[] = [
  new GalleryItem('AEConversation', 'Scrollable conversation shell + empty state'),
  new GalleryItem('AEMessage', 'User / assistant message chrome + actions'),
  new GalleryItem('AEReasoning', 'Collapsible reasoning stream'),
  new GalleryItem('AEPromptInput', 'Composer with tools + submit/stop'),
  new GalleryItem('Attachments', 'Inline / grid attachment chips'),
  new GalleryItem('AEShimmer', 'Streaming placeholder shimmer'),
  new GalleryItem('AETooling', 'Tool call card placeholders'),
  new GalleryItem('AEMeta', 'Meta / latency badges'),
];

@ComponentV2
export struct AIElementsGallery {
  @Param brand: BrandPalette = BrandPalette.Light;
  @Param zh: boolean = true;
  @Param onBack: () => void = () => {
  };

  build() {
    Column() {
      NestedNavBar({
        title: 'AI Elements',
        brandPrimary: this.brand.primary,
        brandHeading: this.brand.heading,
        brandBorder: this.brand.border,
        brandBackground: this.brand.background,
        onBack: () => {
          this.onBack();
        },
      })

      Scroll() {
        Column({ space: 12 }) {
          Text('AI Elements')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.brand.heading)
            .width('100%')
          Text(this.zh ?
            '对话 / 消息 / 推理 / 输入 / 附件等聊天原语目录（对齐 Android / iOS）。' :
            'Catalog of conversation / message / reasoning / prompt / attachments primitives.')
            .fontSize(14)
            .fontColor(this.brand.textSecondary)
            .width('100%')

          ForEach(GALLERY_ITEMS, (item: GalleryItem) => {
            Column({ space: 4 }) {
              Text(item.title)
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.brand.heading)
              Text(item.subtitle)
                .fontSize(13)
                .fontColor(this.brand.textSecondary)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(14)
            .backgroundColor(this.brand.card)
            .borderRadius(12)
          }, (item: GalleryItem) => item.title)
        }
        .width('100%')
        .padding(20)
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.brand.background)
  }
}
