import { BrandPalette } from '../../theme/BrandPalette';
import { ChevronRightIcon, TintIcon } from '../../theme/AppIcons';

/** Grouped card — mirrors iOS SettingsGroup. */
@ComponentV2
export struct SettingsGroup {
  @Param brand: BrandPalette = BrandPalette.Light;
  @Param title: string = '';
  @BuilderParam content: () => void = this.DefaultContent;

  @Builder
  DefaultContent() {
  }

  build() {
    Column({ space: 8 }) {
      if (this.title.length > 0) {
        Text(this.title)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.brand.textSecondary)
          .padding({ left: 4, right: 4 })
          .width('100%')
      }
      Column() {
        this.content()
      }
      .width('100%')
      .backgroundColor(this.brand.card)
      .borderRadius(16)
      .border({ width: 0.5, color: this.brand.border })
      .clip(true)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/** Nav row with leading icon — mirrors iOS SettingsView.navRow. */
@ComponentV2
export struct SettingsNavRow {
  @Param brand: BrandPalette = BrandPalette.Light;
  @Param title: string = '';
  @Param value: string = '';
  @Param icon: Resource = $r('app.media.ic_info');
  @Param showDivider: boolean = true;
  @Param onTap: () => void = () => {
  };

  build() {
    Column() {
      Row({ space: 12 }) {
        TintIcon({ src: this.icon, color: this.brand.textSecondary, iconSize: 18 })
          .width(20)

        Text(this.title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.brand.text)
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        if (this.value.length > 0) {
          Text(this.value)
            .fontSize(15)
            .fontColor(this.brand.textSecondary)
            .maxLines(1)
            .constraintSize({ maxWidth: '40%' })
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }

        ChevronRightIcon({ color: this.brand.textSecondary, iconSize: 14 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 14, bottom: 14 })
      .onClick(() => {
        this.onTap();
      })

      if (this.showDivider) {
        Divider()
          .color(this.brand.border)
          .height(0.5)
          .margin({ left: 48 })
      }
    }
    .width('100%')
  }
}
