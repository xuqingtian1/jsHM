import router from '@ohos.router';
import { AppState, AppStateStore } from '../model/ChecklistStore';
import { SceneTemplate } from '../model/DataTypes';
import { placeTemplates } from '../model/Templates';
import { PaperSurface } from '../components/PaperSurface';
import { COLOR_INK, COLOR_INK_MUTED, COLOR_LINE, COLOR_MOSS, COLOR_OCHRE,
  COLOR_PAPER, COLOR_RUST, easeOut } from '../components/DesignTokens';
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

  build() {
    Stack() {
      PaperSurface() {
        Column() {
        Row() {
          Column() {
            Text('设置')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_INK)
              .letterSpacing(-0.4)
            Text('只放用得上的几项')
              .fontSize(12)
              .fontColor(COLOR_INK_MUTED)
              .margin({ top: 7 })
          }
          .alignItems(HorizontalAlign.Start)

          Blank()
          Text('返回')
            .fontSize(12)
            .fontColor(COLOR_RUST)
            .onClick((): void => {
              router.back();
            })
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)

        Divider().color(COLOR_LINE).strokeWidth(1).margin({ top: 20, bottom: 18 })

        Scroll() {
          Column() {
            Row() {
              Text('')
                .width(16)
                .height(1)
                .backgroundColor(COLOR_RUST)
              Text('场景')
                .fontSize(11)
                .fontColor(COLOR_INK_MUTED)
                .margin({ left: 10 })
              Blank()
              Text('3 个')
                .fontSize(11)
                .fontColor(COLOR_INK_MUTED)
            }
            .width('100%')
            .margin({ bottom: 10 })

            ForEach(placeTemplates(), (tpl: SceneTemplate): void => {
              Row() {
                Column() {
                  Text(tpl.place)
                    .fontSize(14)
                    .fontColor(COLOR_INK)
                  Text(tpl.items.map((it): string => it.name).join('、'))
                    .fontSize(11)
                    .fontColor(COLOR_INK_MUTED)
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                Blank()
                Text(tpl.place === '实验楼' ? '自动补' : '常备')
                  .fontSize(11)
                  .fontColor(tpl.place === '实验楼' ? COLOR_RUST : COLOR_INK_MUTED)
              }
              .width('100%')
              .padding({ top: 12, bottom: 12 })
              .border({ width: { bottom: 1 }, color: COLOR_LINE })
            }, (tpl: SceneTemplate): string => tpl.place)

            Row() {
              Text('')
                .width(16)
                .height(1)
                .backgroundColor(COLOR_OCHRE)
              Text('位置与提醒')
                .fontSize(11)
                .fontColor(COLOR_INK_MUTED)
                .margin({ left: 10 })
            }
            .width('100%')
            .margin({ top: 22, bottom: 10 })

            Row() {
              Column() {
                Text('当前场景')
                  .fontSize(14)
                  .fontColor(COLOR_INK)
                Text('模拟器可手动切换')
                  .fontSize(11)
                  .fontColor(COLOR_INK_MUTED)
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              Blank()
              Row() {
                Text('我在宿舍')
                  .fontSize(11)
                  .fontColor(this.state.sceneMode === 'dorm' ? COLOR_RUST : COLOR_INK_MUTED)
                  .border({ width: 1, color: this.state.sceneMode === 'dorm' ? COLOR_RUST : COLOR_LINE })
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .onClick((): void => {
                    animateTo({ curve: easeOut(), duration: 220 }, (): void => {
                      this.setScene(false);
                    });
                  })
                Text('我出门了')
                  .fontSize(11)
                  .fontColor(this.state.sceneMode === 'out' ? COLOR_RUST : COLOR_INK_MUTED)
                  .border({ width: 1, color: this.state.sceneMode === 'out' ? COLOR_RUST : COLOR_LINE })
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .margin({ left: 10 })
                  .onClick((): void => {
                    animateTo({ curve: easeOut(), duration: 220 }, (): void => {
                      this.setScene(true);
                    });
                  })
              }
            }
            .width('100%')
            .padding({ top: 12, bottom: 12 })
            .border({ width: { bottom: 1 }, color: COLOR_LINE })

            Row() {
              Text('位置权限')
                .fontSize(14)
                .fontColor(COLOR_INK)
              Blank()
              Text(this.state.permissionGranted ? '已允许' : '先手动选个地方')
                .fontSize(11)
                .fontColor(this.state.permissionGranted ? COLOR_MOSS : COLOR_OCHRE)
            }
            .width('100%')
            .padding({ top: 12, bottom: 12 })
            .border({ width: { bottom: 1 }, color: COLOR_LINE })

            Row() {
              Text('通知提醒')
                .fontSize(14)
                .fontColor(COLOR_INK)
              Blank()
              Text(this.state.notificationEnabled ? '已开启' : '未开启')
                .fontSize(11)
                .fontColor(this.state.notificationEnabled ? COLOR_MOSS : COLOR_OCHRE)
            }
            .width('100%')
            .padding({ top: 12, bottom: 12 })
            .border({ width: { bottom: 1 }, color: COLOR_LINE })

            Text('接口未连时显示「离线建议」')
              .fontSize(10)
              .fontColor(COLOR_OCHRE)
              .margin({ top: 10 })
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .height('100%')
      .padding({ left: 26, right: 26, top: 46, bottom: 26 })
      .backgroundColor(COLOR_PAPER)
      }
    }
  }
}
