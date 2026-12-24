import { COLOR_PAPER, COLOR_PAPER_DEEP } from './DesignTokens';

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
          colors: [['#F6F3EC', 0], [COLOR_PAPER, 0.55], ['#EDE8DE', 1]]
        })
      Image($r('app.media.paper_noise'))
        .width('100%')
        .height('100%')
        .objectRepeat(ImageRepeat.XY)
        .opacity(0.42)
        .hitTestBehavior(HitTestMode.Transparent)
      this.content()
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_PAPER_DEEP)
  }
}
