import { COLOR_PAPER, COLOR_PAPER_DEEP, COLOR_PAPER_SOFT } from './DesignTokens';

@ComponentV2
export struct PaperSurface {
  @BuilderParam content: () => void = this.emptyContent;

  @Builder
  emptyContent(): void {
  }

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 165,
          colors: [[COLOR_PAPER_SOFT, 0], [COLOR_PAPER, 0.55], [COLOR_PAPER_DEEP, 1]]
        })
      Image($r('app.media.paper_noise'))
        .width('100%')
        .height('100%')
        .objectRepeat(ImageRepeat.XY)
        .opacity(0.34)
        .hitTestBehavior(HitTestMode.Transparent)
      this.content()
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_PAPER_DEEP)
  }
}
