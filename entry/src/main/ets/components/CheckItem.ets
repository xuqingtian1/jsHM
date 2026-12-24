import { ChecklistItem } from '../model/DataTypes';
import { COLOR_INK, COLOR_INK_MUTED, COLOR_LINE, COLOR_MOSS, COLOR_PAPER, COLOR_RUST, easeOut } from './DesignTokens';

@ComponentV2
export struct CheckItem {
  @Param item: ChecklistItem = new ChecklistItem('', '', '');
  @Param index: number = 1;
  @Param indent: number = 0;
  @Event onToggle: (id: string) => void = (): void => {};

  build() {
    Row() {
      Column() {
        Text(this.index < 10 ? '0' + this.index : this.index.toString())
          .fontSize(10)
          .fontColor(COLOR_INK_MUTED)
          .fontFamily('monospace')
          .lineHeight(20)
        Divider()
          .vertical(true)
          .strokeWidth(1)
          .color(COLOR_LINE)
          .layoutWeight(1)
          .margin({ top: 3 })
      }
      .width(26)
      .margin({ right: 10 })

      Column() {
        Row() {
          Stack() {
            if (this.item.done) {
              Path()
                .commands('M3 9 L7.5 13.5 L15 4.5')
                .stroke(COLOR_PAPER)
                .strokeWidth(2)
                .strokeLineCap(LineCapStyle.Round)
                .strokeLineJoin(LineJoinStyle.Round)
                .width(18)
                .height(18)
            }
          }
          .width(18)
          .height(18)
          .border({
            width: 1.5,
            color: this.item.done ? COLOR_MOSS : COLOR_INK_MUTED,
            radius: 2
          })
          .backgroundColor(this.item.done ? COLOR_MOSS : Color.Transparent)
          .onClick(() => {
            animateTo({ curve: easeOut(), duration: 220 }, () => {
              this.onToggle(this.item.id);
            });
          })

          Text(this.item.name)
            .fontSize(17)
            .fontWeight(this.item.done ? FontWeight.Normal : FontWeight.Bold)
            .fontColor(this.item.done ? COLOR_INK_MUTED : COLOR_INK)
            .decoration({ type: this.item.done ? TextDecorationType.LineThrough : TextDecorationType.None,
              color: COLOR_INK_MUTED })
            .margin({ left: 10 })
            .layoutWeight(1)

          if (this.item.isNew) {
            Text('新增')
              .fontSize(10)
              .fontColor(COLOR_RUST)
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(this.item.reason)
          .fontSize(12)
          .fontColor(COLOR_INK_MUTED)
          .lineHeight(18)
          .margin({ top: 6, left: 28 })
      }
      .layoutWeight(1)
      .padding({ bottom: 11 })
      .border({ width: { bottom: 1 }, color: COLOR_LINE })
    }
    .width('100%')
    .margin({ left: this.indent, top: 9 })
    .alignItems(VerticalAlign.Top)
  }
}
