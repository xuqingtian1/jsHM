import router from '@ohos.router';
import common from '@ohos.app.ability.common';
import { AppState, AppStateStore } from '../model/ChecklistStore';
import { ChecklistItem, SceneTemplate } from '../model/DataTypes';
import { placeTemplates } from '../model/Templates';
import { PaperSurface } from '../components/PaperSurface';
import {
  COLOR_AMBER, COLOR_CREAM, COLOR_FOREST, COLOR_FOREST_DEEP, COLOR_INK, COLOR_INK_MUTED,
  COLOR_LINE, COLOR_PAPER, COLOR_SIGNAL, easeOut
} from '../components/DesignTokens';
import { NotificationService } from '../system/NotificationService';
import { LocationService } from '../system/LocationService';
import { ReminderFlow } from '../system/ReminderFlow';
import { Persistence } from '../system/Persistence';

@Entry
@ComponentV2
struct SettingsPage {
  @Local state: AppState = AppStateStore.shared;
  @Local newName: string = '';
  private notifier: NotificationService = new NotificationService();

  onPageShow(): void {
    NotificationService.isEnabled().then((ok: boolean): void => {
      this.state.notificationEnabled = ok;
    });
  }

  private showTip(text: string): void {
    this.getUIContext().getPromptAction().showToast({ message: text, duration: 2000 });
  }

  private async switchScene(out: boolean): Promise<void> {
    let msg: string;
    if (out) {
      msg = await ReminderFlow.goOut(this.state, this.notifier, '宿舍外 · 手动场景');
    } else {
      msg = await ReminderFlow.backDorm(this.state, this.notifier);
    }
    this.showTip(msg);
    Persistence.save(this.state.snapshot());
  }

  private async retryPermission(): Promise<void> {
    const ctx: common.Context | undefined = this.getUIContext().getHostContext();
    if (ctx === undefined) {
      return;
    }
    if (this.state.permissionGranted && this.state.locationKnown) {
      this.showTip('定位已可用');
      return;
    }
    const had: boolean = this.state.permissionGranted;
    const svc: LocationService = new LocationService();
    const granted: boolean = await svc.requestPermission(ctx);
    this.state.permissionGranted = granted;
    if (granted && !had) {
      this.showTip('已授权，返回首页后会自动定位');
    } else if (granted) {
      this.showTip('定位暂不可用，继续用手动场景');
    } else {
      this.showTip('未获得定位权限，继续用手动场景');
    }
  }

  private async toggleNotify(): Promise<void> {
    const ctx: common.Context | undefined = this.getUIContext().getHostContext();
    if (ctx === undefined) {
      return;
    }
    if (this.state.notificationEnabled) {
      const still: boolean = await NotificationService.isEnabled();
      this.state.notificationEnabled = still;
      this.showTip(still ? '通知已开启' : '通知已在系统里关闭');
      return;
    }
    const ok: boolean = await this.notifier.enable(ctx as common.UIAbilityContext);
    this.state.notificationEnabled = ok;
    this.showTip(ok ? '通知已开启' : '未开启通知，出门提醒只在页内显示');
  }

  private addCustom(): void {
    const err: string = this.state.addItem(this.newName, '手动加的');
    if (err.length > 0) {
      this.showTip(err);
      return;
    }
    this.newName = '';
    Persistence.save(this.state.snapshot());
    this.showTip('加到必带里了');
  }

  private removeItem(item: ChecklistItem): void {
    if (!this.state.removeItem(item.id)) {
      this.showTip('至少留一项');
      return;
    }
    Persistence.save(this.state.snapshot());
    this.showTip('删掉了「' + item.name + '」');
  }

  private resetItems(): void {
    this.state.resetItems();
    Persistence.save(this.state.snapshot());
    this.showTip('已恢复默认清单');
  }

  private permissionText(): string {
    if (!this.state.permissionGranted) {
      return '未授权';
    }
    return this.state.locationKnown ? '已授权 · 定位可用' : '已授权 · 定位不可用';
  }

  private permissionGood(): boolean {
    return this.state.permissionGranted && this.state.locationKnown;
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

        Text('地点、物品、提醒，都在这调')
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
  itemsTitle(): void {
    Row() {
      Row() {
        Row()
          .width(8)
          .height(8)
          .backgroundColor(COLOR_SIGNAL)
        Text('常备物品')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_INK)
          .letterSpacing(1)
          .margin({ left: 8 })
        Text(this.state.items.length.toString() + ' 项')
          .fontSize(10)
          .fontColor(COLOR_INK_MUTED)
          .fontFamily('monospace')
          .margin({ left: 8 })
      }
      Text('恢复默认')
        .fontSize(10)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_INK_MUTED)
        .border({ width: 1, color: COLOR_LINE, radius: 1 })
        .padding({ left: 7, right: 7, top: 4, bottom: 4 })
        .onClick((): void => {
          this.resetItems();
        })
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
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

  @Builder
  placeRow(tpl: SceneTemplate, idx: number): void {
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
        Text(tpl.note)
          .fontSize(11)
          .fontColor(COLOR_INK_MUTED)
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(tpl.items.length.toString() + ' 样')
        .fontSize(10)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_SIGNAL)
        .border({ width: 1, color: COLOR_SIGNAL, radius: 1 })
        .padding({ left: 5, right: 5, top: 3, bottom: 3 })
    }
    .width('100%')
    .padding({ top: 14, bottom: 14 })
    .border({ width: { bottom: 1 }, color: COLOR_LINE })
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  itemRow(item: ChecklistItem, idx: number): void {
    Row() {
      Text((idx < 9 ? '0' : '') + (idx + 1).toString())
        .fontSize(10)
        .fontColor(COLOR_INK_MUTED)
        .fontFamily('monospace')
        .width(26)
        .margin({ top: 3 })
      Column() {
        Row() {
          Text(item.name)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_INK)
          Text(item.group === 'must' ? '必带' : '看情况')
            .fontSize(9)
            .fontWeight(FontWeight.Bold)
            .fontColor(item.group === 'must' ? COLOR_SIGNAL : COLOR_AMBER)
            .border({ width: 1, color: item.group === 'must' ? COLOR_SIGNAL : COLOR_AMBER, radius: 1 })
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .margin({ left: 7 })
        }
        .alignItems(VerticalAlign.Center)
        Text(item.reason)
          .fontSize(11)
          .fontColor(COLOR_INK_MUTED)
          .margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text('删')
        .fontSize(11)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_INK_MUTED)
        .border({ width: 1, color: COLOR_LINE, radius: 1 })
        .padding({ left: 9, right: 9, top: 6, bottom: 6 })
        .margin({ left: 8 })
        .onClick((): void => {
          this.removeItem(item);
        })
    }
    .width('100%')
    .padding({ top: 11, bottom: 11 })
    .border({ width: { bottom: 1 }, color: COLOR_LINE })
    .alignItems(VerticalAlign.Top)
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
                this.placeRow(tpl, idx);
              }, (tpl: SceneTemplate): string => tpl.place)

              this.itemsTitle()

              Row() {
                TextInput({ text: this.newName, placeholder: '补一条，如：充电宝' })
                  .fontSize(15)
                  .fontColor(COLOR_INK)
                  .placeholderColor('#8A8E84')
                  .backgroundColor(Color.Transparent)
                  .border({ width: 0 })
                  .borderRadius(0)
                  .caretColor(COLOR_FOREST)
                  .maxLength(12)
                  .padding({ left: 0, right: 0, top: 10, bottom: 10 })
                  .layoutWeight(1)
                  .onChange((value: string): void => {
                    this.newName = value;
                  })
                  .onSubmit((): void => {
                    this.addCustom();
                  })
                Text('加一条')
                  .fontSize(11)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(COLOR_CREAM)
                  .backgroundColor(COLOR_FOREST)
                  .borderRadius(1)
                  .padding({ left: 11, right: 11, top: 8, bottom: 8 })
                  .margin({ left: 10 })
                  .onClick((): void => {
                    this.addCustom();
                  })
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
              .border({ width: { bottom: 1 }, color: COLOR_LINE })
              .margin({ top: 6, bottom: 2 })

              ForEach(this.state.items, (item: ChecklistItem, idx: number): void => {
                this.itemRow(item, idx);
              }, (item: ChecklistItem): string => item.id + '-' + item.name)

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
                        this.switchScene(false);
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
                        this.switchScene(true);
                      });
                    })
                }
              }
              .width('100%')
              .padding({ top: 14, bottom: 14 })
              .border({ width: { bottom: 1 }, color: COLOR_LINE })
              .alignItems(VerticalAlign.Center)

              Row() {
                Column() {
                  Text('位置权限')
                    .fontSize(17)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_INK)
                  Text('点一下重新申请或重试定位')
                    .fontSize(11)
                    .fontColor(COLOR_INK_MUTED)
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                this.statusTag(this.permissionText(), this.permissionGood())
              }
              .width('100%')
              .padding({ top: 14, bottom: 14 })
              .border({ width: { bottom: 1 }, color: COLOR_LINE })
              .alignItems(VerticalAlign.Center)
              .onClick((): void => {
                this.retryPermission();
              })

              Row() {
                Column() {
                  Text('通知提醒')
                    .fontSize(17)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(COLOR_INK)
                  Text('点一下检查或开启')
                    .fontSize(11)
                    .fontColor(COLOR_INK_MUTED)
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                this.statusTag(this.state.notificationEnabled ? '已开启' : '未开启', this.state.notificationEnabled)
              }
              .width('100%')
              .padding({ top: 14, bottom: 14 })
              .border({ width: { bottom: 1 }, color: COLOR_LINE })
              .alignItems(VerticalAlign.Center)
              .onClick((): void => {
                this.toggleNotify();
              })

              Row() {
                Row()
                  .width(6)
                  .height(6)
                  .backgroundColor(COLOR_AMBER)
                Text('定位不可用时按手动场景；接口未连时显示「离线建议」')
                  .fontSize(10)
                  .fontColor(COLOR_INK_MUTED)
                  .margin({ left: 7 })
                  .layoutWeight(1)
              }
              .width('100%')
              .margin({ top: 16 })
              .alignItems(VerticalAlign.Top)
            }
            .width('100%')
            .padding({ left: 24, right: 24, top: 4, bottom: 30 })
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
