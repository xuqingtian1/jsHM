import { ChecklistItem } from '../model/DataTypes';
import {
  COLOR_CREAM, COLOR_FOREST, COLOR_INK, COLOR_INK_MUTED, COLOR_LINE, COLOR_SIGNAL, easeOut
} from './DesignTokens';

@ComponentV2
export struct CheckItem {
  @Param item: ChecklistItem = new ChecklistItem('', '', '');
  @Param index: number = 1;
  @Event onToggle: (id: string) => void = (): void => {};

  build() {
    Row() {
      Text(this.index < 10 ? '0' + this.index : this.index.toString())
        .fontSize(10)
        .fontColor(COLOR_INK_MUTED)
        .fontFamily('monospace')
        .width(26)
        .margin({ top: 6 })

      Column() {
        Row() {
          Text(this.item.name)
            .fontSize(this.item.done ? 17 : 19)
            .fontWeight(this.item.done ? FontWeight.Normal : FontWeight.Bold)
            .fontColor(this.item.done ? COLOR_INK_MUTED : COLOR_INK)
            .letterSpacing(this.item.done ? 0 : -0.2)
            .decoration({
              type: this.item.done ? TextDecorationType.LineThrough : TextDecorationType.None,
              color: COLOR_INK_MUTED
            })
            .layoutWeight(1)
          if (this.item.isNew) {
            Text('新补')
              .fontSize(9)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_SIGNAL)
              .border({ width: 1, color: COLOR_SIGNAL, radius: 1 })
              .padding({ left: 4, right: 4, top: 1, bottom: 1 })
              .margin({ left: 8, right: 6 })
              .rotate({ angle: -6 })
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(this.item.reason)
          .fontSize(12)
          .fontColor(COLOR_INK_MUTED)
          .lineHeight(18)
          .margin({ top: 3 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Stack() {
        if (this.item.done) {
          Path()
            .commands('M4 10.5 L9 15.5 L18 5.5')
            .stroke(COLOR_CREAM)
            .strokeWidth(2.4)
            .strokeLineCap(LineCapStyle.Round)
            .strokeLineJoin(LineJoinStyle.Round)
            .width(22)
            .height(22)
        }
      }
      .width(24)
      .height(24)
      .border({
        width: 2,
        color: this.item.done ? COLOR_FOREST : COLOR_INK_MUTED,
        radius: 2
      })
      .backgroundColor(this.item.done ? COLOR_FOREST : Color.Transparent)
      .margin({ left: 12, top: 2 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding({ top: 12, bottom: 12 })
    .border({ width: { bottom: 1 }, color: COLOR_LINE })
    .onClick((): void => {
      animateTo({ curve: easeOut(), duration: 220 }, (): void => {
        this.onToggle(this.item.id);
      });
    })
  }
}
