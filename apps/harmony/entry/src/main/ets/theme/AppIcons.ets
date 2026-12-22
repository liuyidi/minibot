/** Shared nav / tab / settings icons — SF Symbol / iOS outline style. */

@ComponentV2
export struct TintIcon {
  @Param src: Resource = $r('app.media.ic_back');
  @Param color: ResourceColor = '#FF8A8A8A';
  @Param iconSize: number = 20;

  build() {
    Image(this.src)
      .width(this.iconSize)
      .height(this.iconSize)
      .fillColor(this.color)
      .objectFit(ImageFit.Contain)
  }
}

@ComponentV2
export struct BackIcon {
  @Param color: ResourceColor = '#FF080808';
  @Param iconSize: number = 22;

  build() {
    TintIcon({ src: $r('app.media.ic_back'), color: this.color, iconSize: this.iconSize })
  }
}

@ComponentV2
export struct ChevronRightIcon {
  @Param color: ResourceColor = '#FF8A8A8A';
  @Param iconSize: number = 14;

  build() {
    TintIcon({ src: $r('app.media.ic_chevron_right'), color: this.color, iconSize: this.iconSize })
  }
}

@ComponentV2
export struct TabChatIcon {
  @Param color: ResourceColor = '#FF8A8A8A';
  @Param iconSize: number = 22;

  build() {
    TintIcon({ src: $r('app.media.ic_tab_chat'), color: this.color, iconSize: this.iconSize })
  }
}

@ComponentV2
export struct TabMeIcon {
  @Param color: ResourceColor = '#FF8A8A8A';
  @Param iconSize: number = 22;

  build() {
    TintIcon({ src: $r('app.media.ic_tab_me'), color: this.color, iconSize: this.iconSize })
  }
}

/** Compact nested top bar (~44vp) matching Android NestedScaffold / iOS inline. */
@ComponentV2
export struct NestedNavBar {
  @Param title: string = '';
  @Param brandPrimary: ResourceColor = '#FF080808';
  @Param brandHeading: ResourceColor = '#FF080808';
  @Param brandBorder: ResourceColor = '#FFDEDEDE';
  @Param brandBackground: ResourceColor = '#FFFFFFFF';
  @Param onBack: () => void = () => {
  };

  build() {
    Column() {
      Row() {
        Row() {
          BackIcon({ color: this.brandPrimary, iconSize: 22 })
        }
        .width(40)
        .height(40)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.onBack();
        })

        Text(this.title)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.brandHeading)
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Row().width(40).height(40)
      }
      .width('100%')
      .height(44)
      .padding({ left: 4, right: 4 })

      Divider().color(this.brandBorder).height(0.5)
    }
    .width('100%')
    .backgroundColor(this.brandBackground)
  }
}
