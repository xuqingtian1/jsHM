import router from '@ohos.router';
import { AppState, AppStateStore } from '../model/ChecklistStore';
import { SceneTemplate } from '../model/DataTypes';
import { placeTemplates } from '../model/Templates';
import { PaperSurface } from '../components/PaperSurface';
import {
  COLOR_AMBER, COLOR_CREAM, COLOR_FOREST, COLOR_FOREST_DEEP, COLOR_INK, COLOR_INK_MUTED,
  COLOR_LINE, COLOR_PAPER, COLOR_SIGNAL, easeOut
} from '../components/DesignTokens';
import { NotificationService } from '../system/NotificationService';

@Entry
@ComponentV2
struct SettingsPage {
  @Local state: AppState = AppStateStore.shared;
  private notifier: NotificationService = new NotificationService();

  private async setScene(out: boolean): Promise<void> {
    if (out) {
      this.state.setScene('out', '宿舍外 · 手动场景');
      const names: string[] = this.state.remainingNames();
      if (names.length > 0) {
        await this.notifier.publish('还剩 ' + names.length + ' 样', names.slice(0, 3).join('、') + '别忘带');
      }
    } else {
      this.state.setScene('dorm', '宿舍 3 栋 · 周四');
      await this.notifier.cancel();
    }
  }

  @Builder
  headerBlock(): void {
    Stack() {
      Column() {
        Row() {
          Column() {
            Text('出门核对单')
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_CREAM)
              .opacity(0.62)
              .letterSpacing(2)
              .fontFamily('monospace')
            Text('设置')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_CREAM)
              .letterSpacing(1.5)
              .margin({ top: 3 })
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          Row() {
            Path()
              .commands('M8 2 L2 7 L8 12')
              .stroke(COLOR_CREAM)
              .strokeWidth(2)
              .strokeLineCap(LineCapStyle.Round)
              .strokeLineJoin(LineJoinStyle.Round)
              .width(10)
              .height(14)
            Text('返回')
              .fontSize(12)
              .fontColor(COLOR_CREAM)
              .margin({ left: 4 })
          }
          .padding({ left: 12, right: 2, top: 10, bottom: 10 })
          .alignItems(VerticalAlign.Center)
          .onClick((): void => {
            router.back();
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)

        Text('地点、提醒，都在这调')
          .fontSize(11)
          .fontColor(COLOR_CREAM)
          .opacity(0.68)
          .margin({ top: 8 })

        Row() {
          ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], (n: number): void => {
            Circle({ width: 6, height: 6 })
              .fill(COLOR_PAPER)
          }, (n: number): string => 'set-perf-' + n)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ top: 18 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 44 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .linearGradient({
      angle: 155,
      colors: [[COLOR_FOREST, 0], [COLOR_FOREST_DEEP, 1]]
    })
  }

  @Builder
  sectionTitle(title: string, count: string, soft: boolean): void {
    Row() {
      Row() {
        Row()
          .width(8)
          .height(8)
          .backgroundColor(soft ? COLOR_AMBER : COLOR_SIGNAL)
        Text(title)
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_INK)
          .letterSpacing(1)
          .margin({ left: 8 })
      }
      Text(count)
        .fontSize(10)
        .fontColor(COLOR_INK_MUTED)
        .fontFamily('monospace')
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .margin({ top: 20, bottom: 2 })
  }

  @Builder
  statusTag(text: string, good: boolean): void {
    Text(text)
      .fontSize(10)
      .fontWeight(FontWeight.Bold)
      .fontColor(good ? COLOR_FOREST : COLOR_AMBER)
      .border({ width: 1, color: good ? COLOR_FOREST : COLOR_AMBER, radius: 1 })
      .padding({ left: 5, right: 5, top: 3, bottom: 3 })
  }

  build() {
    Stack() {
      PaperSurface() {
        Column() {
          this.headerBlock()

          Scroll() {
            Column() {
              this.sectionTitle('地点模板', '3 处', false)

              ForEach(placeTemplates(), (tpl: SceneTemplate, idx: number): void => {
                Row() {
                  Text((idx < 9 ? '0' : '') + (idx + 1).toString())
                    .fontSize(10)
                    .fontColor(COLOR_INK_MUTED)
                    .fontFamily('monospace')
                    .width(26)
                    .margin({ top: 4 })
                  Column() {
                    Text(tpl.place)
                      .fontSize(17)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(COLOR_INK)
                      .letterSpacing(-0.2)
                    Text(tpl.items.map((it): string => it.name).join(' · '))
                      .fontSize(11)
                      .fontColor(COLOR_INK_MUTED)
                      .margin({ top: 4 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Text(tpl.place === '实验楼' ? '自动补' : '常备')
                    .fontSize(10)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(tpl.place === '实验楼' ? COLOR_SIGNAL : COLOR_INK_MUTED)
                    .border({
                      width: 1,
                      color: tpl.place === '实验楼' ? COLOR_SIGNAL : COLOR_LINE,
                      radius: 1
                    })
                    .padding({ left: 5, right: 5, top: 3, bottom: 3 })
                }
                .width('100%')
                .padding({ top: 14, bottom: 14 })
                .border({ width: { bottom: 1 }, color: COLOR_LINE })
                .alignItems(VerticalAlign.Top)
              }, (tpl: SceneTemplate): string => tpl.place)

              this.sectionTitle('场景与提醒', '', true)

              Row() {
                Column() {
                  Text('当前场景')
                    .fontSize(17)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_INK)
                  Text('可手动切换')
                    .fontSize(11)
                    .fontColor(COLOR_INK_MUTED)
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Row() {
                  Text('我在宿舍')
                    .fontSize(11)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.state.sceneMode === 'dorm' ? COLOR_CREAM : COLOR_INK_MUTED)
                    .backgroundColor(this.state.sceneMode === 'dorm' ? COLOR_FOREST : Color.Transparent)
                    .border({
                      width: 1,
                      color: this.state.sceneMode === 'dorm' ? COLOR_FOREST : COLOR_LINE,
                      radius: 1
                    })
                    .padding({ left: 9, right: 9, top: 8, bottom: 8 })
                    .onClick((): void => {
                      animateTo({ curve: easeOut(), duration: 220 }, (): void => {
                        this.setScene(false);
                      });
                    })
                  Text('我出门了')
                    .fontSize(11)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(this.state.sceneMode === 'out' ? COLOR_CREAM : COLOR_INK_MUTED)
                    .backgroundColor(this.state.sceneMode === 'out' ? COLOR_FOREST : Color.Transparent)
                    .border({
                      width: 1,
                      color: this.state.sceneMode === 'out' ? COLOR_FOREST : COLOR_LINE,
                      radius: 1
                    })
                    .padding({ left: 9, right: 9, top: 8, bottom: 8 })
                    .margin({ left: 6 })
                    .onClick((): void => {
                      animateTo({ curve: easeOut(), duration: 220 }, (): void => {
                        this.setScene(true);
                      });
                    })
                }
              }
              .width('100%')
              .padding({ top: 14, bottom: 14 })
              .border({ width: { bottom: 1 }, color: COLOR_LINE })
              .alignItems(VerticalAlign.Center)

              Row() {
                Text('位置权限')
                  .fontSize(17)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_INK)
                  .layoutWeight(1)
                this.statusTag(this.state.permissionGranted ? '已允许' : '未授权', this.state.permissionGranted)
              }
              .width('100%')
              .padding({ top: 16, bottom: 16 })
              .border({ width: { bottom: 1 }, color: COLOR_LINE })
              .alignItems(VerticalAlign.Center)

              Row() {
                Text('通知提醒')
                  .fontSize(17)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_INK)
                  .layoutWeight(1)
                this.statusTag(this.state.notificationEnabled ? '已开启' : '未开启', this.state.notificationEnabled)
              }
              .width('100%')
              .padding({ top: 16, bottom: 16 })
              .border({ width: { bottom: 1 }, color: COLOR_LINE })
              .alignItems(VerticalAlign.Center)

              Row() {
                Row()
                  .width(6)
                  .height(6)
                  .backgroundColor(COLOR_AMBER)
                Text('接口未连时显示「离线建议」')
                  .fontSize(10)
                  .fontColor(COLOR_INK_MUTED)
                  .margin({ left: 7 })
              }
              .margin({ top: 16 })
              .alignItems(VerticalAlign.Center)
            }
            .width('100%')
            .padding({ left: 24, right: 24, top: 4, bottom: 24 })
            .alignItems(HorizontalAlign.Start)
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .height('100%')
      }
    }
    .width('100%')
    .height('100%')
  }
}
