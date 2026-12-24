import router from '@ohos.router';
import common from '@ohos.app.ability.common';
import { AppState, AppStateStore } from '../model/ChecklistStore';
import { ChecklistItem, ToolEvidence } from '../model/DataTypes';
import { CheckItem } from '../components/CheckItem';
import { PaperSurface } from '../components/PaperSurface';
import { COLOR_INK, COLOR_INK_MUTED, COLOR_LINE, COLOR_MOSS, COLOR_OCHRE, COLOR_PAPER_DEEP,
  COLOR_RUST, easeOut } from '../components/DesignTokens';
import { AgentOrchestrator } from '../agent/AgentOrchestrator';
import { LocationService, Coord } from '../system/LocationService';
import { NotificationService } from '../system/NotificationService';

@Entry
@ComponentV2
struct Index {
  @Local state: AppState = AppStateStore.shared;
  @Local showSheet: boolean = false;
  @Local draft: string = '';
  @Local clock: string = '09:41';
  private location: LocationService = new LocationService();
  private notifier: NotificationService = new NotificationService();
  private coord: Coord | undefined = undefined;
  private toastTimer: number = -1;

  async aboutToAppear(): Promise<void> {
    this.updateClock();
    const ctx: common.Context | undefined = this.getUIContext().getHostContext();
    if (ctx === undefined) {
      return;
    }
    this.notifier.enable(ctx as common.UIAbilityContext).then((ok: boolean) => {
      this.state.notificationEnabled = ok;
    });
    const granted: boolean = await this.location.start(ctx, (coord: Coord): void => {
      this.coord = coord;
      this.state.permissionGranted = true;
    });
    this.state.permissionGranted = granted;
    if (!granted) {
      this.state.dotState = 'offline';
    }
  }

  aboutToDisappear(): void {
    this.location.stop();
    if (this.toastTimer >= 0) {
      clearTimeout(this.toastTimer);
    }
  }

  private updateClock(): void {
    const now: Date = new Date();
    const hh: string = now.getHours().toString().padStart(2, '0');
    const mm: string = now.getMinutes().toString().padStart(2, '0');
    this.clock = hh + ':' + mm;
  }

  private mustItems(): ChecklistItem[] {
    return this.state.items.filter((item: ChecklistItem): boolean => item.group === 'must');
  }

  private maybeItems(): ChecklistItem[] {
    return this.state.items.filter((item: ChecklistItem): boolean => item.group === 'maybe');
  }

  private flash(text: string): void {
    this.state.showToast(text);
    if (this.toastTimer >= 0) {
      clearTimeout(this.toastTimer);
    }
    this.toastTimer = setTimeout((): void => {
      this.state.clearToast();
    }, 2800);
  }

  private async toggleScene(): Promise<void> {
    if (this.state.sceneMode === 'dorm') {
      this.state.setScene('out', '宿舍外 · 手动场景');
      const names: string[] = this.state.remainingNames();
      if (names.length > 0) {
        const body: string = names.slice(0, 3).join('、') + '别忘带';
        await this.notifier.publish('还剩 ' + names.length + ' 样', body);
        this.flash('还剩 ' + names.length + ' 样');
      } else {
        await this.notifier.publish('齐了，走吧', '都带上了');
        this.flash('齐了，走吧');
      }
    } else {
      this.state.setScene('dorm', '宿舍 3 栋 · 周四');
      await this.notifier.cancel();
    }
  }

  private async submitQuery(): Promise<void> {
    const query: string = this.draft.trim();
    if (query.length === 0 || this.state.busy) {
      return;
    }
    this.state.busy = true;
    try {
      const plan = await AgentOrchestrator.run(query, this.state, this.coord);
      this.state.applyPlan(plan);
      this.flash(plan.summary);
    } finally {
      this.state.busy = false;
      this.draft = '';
      animateTo({ curve: easeOut(), duration: 220 }, (): void => {
        this.showSheet = false;
      });
    }
  }

  @Builder
  sectionLabel(title: string, count: number, soft: boolean): void {
    Row() {
      Row() {
        Text('')
          .width(16)
          .height(1)
          .backgroundColor(soft ? COLOR_OCHRE : COLOR_RUST)
        Text(title)
          .fontSize(11)
          .fontColor(COLOR_INK_MUTED)
          .margin({ left: 10 })
      }
      Text(count.toString() + ' 样')
        .fontSize(11)
        .fontColor(COLOR_INK_MUTED)
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .margin({ top: 6, bottom: 10 })
  }

  @Builder
  sheetBuilder(): void {
    Stack() {
      Column() {
        Text('说一句行程')
          .fontSize(11)
          .fontColor(COLOR_INK_MUTED)
        TextInput({ text: this.draft, placeholder: '比如：下午去实验楼' })
          .fontSize(15)
          .fontColor(COLOR_INK)
          .placeholderColor(COLOR_INK_MUTED)
          .backgroundColor(COLOR_PAPER_DEEP)
          .border({ width: { bottom: 1 }, color: COLOR_RUST })
          .padding({ left: 10, top: 12, bottom: 12 })
          .margin({ top: 12 })
          .onChange((value: string): void => {
            this.draft = value;
          })
          .onSubmit((): void => {
            this.submitQuery();
          })

        Row() {
          ForEach(['下午去实验楼', '今天下雨', '早八去教学楼'], (chip: string): void => {
            Text(chip)
              .fontSize(11)
              .fontColor(COLOR_INK_MUTED)
              .border({ width: 1, color: COLOR_LINE })
              .padding({ left: 9, right: 9, top: 5, bottom: 5 })
              .margin({ right: 8 })
              .onClick((): void => {
                this.draft = chip;
              })
          }, (chip: string): string => chip)
        }
        .margin({ top: 14 })

        Row() {
          Text('算了')
            .fontSize(12)
            .fontColor(COLOR_INK_MUTED)
            .onClick((): void => {
              this.showSheet = false;
            })
          Text(this.state.busy ? '改清单…' : '改清单 →')
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_RUST)
            .margin({ left: 24 })
            .onClick((): void => {
              this.submitQuery();
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .margin({ top: 18 })
      }
      .width('100%')
      .padding({ left: 26, right: 26, top: 20, bottom: 34 })
      .alignItems(HorizontalAlign.Start)
      .backgroundColor(COLOR_PAPER_DEEP)
      .border({ width: { top: 2 }, color: COLOR_RUST })
    }
    .width('100%')
    .onClick((): void => {
      this.showSheet = false;
    })
  }

  build() {
    Stack() {
      PaperSurface() {
        Stack() {
        Column() {
          Row() {
            Text(this.clock)
              .fontSize(34)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_INK)
              .fontFamily('monospace')
              .letterSpacing(-1.2)
            Blank()
            Row() {
              Circle({ width: 7, height: 7 })
                .fill(this.state.dotState === 'ok' ? COLOR_MOSS :
                  (this.state.dotState === 'manual' ? COLOR_OCHRE : COLOR_INK_MUTED))
              Text('设置')
                .fontSize(11)
                .fontColor(COLOR_INK_MUTED)
                .margin({ left: 6 })
            }
            .onClick((): void => {
              router.pushUrl({ url: 'pages/SettingsPage' });
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)

          Row() {
            Path()
              .commands('M6 1 C3.5 1 2 2.6 2 5 C2 8 6 12 6 12 C6 12 10 8 10 5 C10 2.6 8.5 1 6 1 Z')
              .stroke(COLOR_INK_MUTED)
              .strokeWidth(1.5)
              .width(12)
              .height(13)
            Text(this.state.locationText)
              .fontSize(12)
              .fontColor(COLOR_INK_MUTED)
              .margin({ left: 7 })
          }
          .margin({ top: 8 })

          Divider().color(COLOR_LINE).strokeWidth(1).margin({ top: 20, bottom: 18 })

          Row() {
            Text(this.state.title)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_INK)
              .letterSpacing(-0.5)
            Blank()
            Text(this.state.remainingCount() > 0 ? '还剩 ' + this.state.remainingCount() + ' 样' : '齐了，走吧')
              .fontSize(11)
              .fontColor(COLOR_RUST)
          }
          .width('100%')
          .alignItems(VerticalAlign.Bottom)

          Text(this.state.subtitle)
            .fontSize(12)
            .fontColor(COLOR_INK_MUTED)
            .margin({ top: 7 })

          Scroll() {
            Column() {
              this.sectionLabel('必带', this.mustItems().filter((i: ChecklistItem): boolean => !i.done).length, false)
              ForEach(this.mustItems(), (item: ChecklistItem, index: number): void => {
                CheckItem({
                  item: item,
                  index: index + 1,
                  indent: index % 2 === 1 ? 8 : 0,
                  onToggle: (id: string): void => {
                    this.state.toggle(id);
                  }
                })
              }, (item: ChecklistItem): string => item.id)

              this.sectionLabel('看情况', this.maybeItems().filter((i: ChecklistItem): boolean => !i.done).length, true)
              ForEach(this.maybeItems(), (item: ChecklistItem, index: number): void => {
                CheckItem({
                  item: item,
                  index: this.mustItems().length + index + 1,
                  indent: index % 2 === 1 ? 8 : 0,
                  onToggle: (id: string): void => {
                    this.state.toggle(id);
                  }
                })
              }, (item: ChecklistItem): string => item.id)

              Column() {
                Row() {
                  Path()
                    .commands(this.state.whyExpanded ? 'M2 4 L8 10 L14 4' : 'M4 2 L10 8 L4 14')
                    .stroke(COLOR_INK_MUTED)
                    .strokeWidth(1.8)
                    .width(16)
                    .height(16)
                  Text('为什么这么建议')
                    .fontSize(12)
                    .fontColor(COLOR_INK_MUTED)
                    .margin({ left: 7 })
                }
                .onClick((): void => {
                  animateTo({ curve: easeOut(), duration: 220 }, (): void => {
                    this.state.whyExpanded = !this.state.whyExpanded;
                  });
                })

                if (this.state.whyExpanded) {
                  Column() {
                    ForEach(this.state.evidence, (ev: ToolEvidence): void => {
                      Text(ev.tool + '：' + ev.detail)
                        .fontSize(11)
                        .fontColor(COLOR_INK_MUTED)
                        .lineHeight(20)
                        .margin({ left: 19 })
                    }, (ev: ToolEvidence): string => ev.tool)
                    if (this.state.offline) {
                      Text('离线建议')
                        .fontSize(10)
                        .fontColor(COLOR_OCHRE)
                        .margin({ left: 19, top: 4 })
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .margin({ top: 8 })
                }
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .padding({ top: 14, bottom: 12 })
              .border({ width: { top: 1 }, color: COLOR_LINE })
            }
            .width('100%')
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)

          Row() {
            Row() {
              Path()
                .commands('M2 8 L6 4 L10 8 M6 4 L6 14')
                .stroke(COLOR_INK_MUTED)
                .strokeWidth(1.5)
                .width(12)
                .height(14)
              Text(this.state.sceneMode === 'dorm' ? '我在宿舍' : '我出门了')
                .fontSize(12)
                .fontColor(COLOR_INK_MUTED)
                .margin({ left: 6 })
            }
            .onClick((): void => {
              this.toggleScene();
            })

            Text('说一句 →')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_RUST)
              .padding({ left: 12, top: 6, bottom: 6 })
              .onClick((): void => {
                animateTo({ curve: easeOut(), duration: 220 }, (): void => {
                  this.showSheet = true;
                });
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)
          .border({ width: { top: 1 }, color: COLOR_LINE })
          .padding({ top: 16 })
        }
        .width('100%')
        .height('100%')
        .padding({ left: 26, right: 26, top: 46, bottom: 26 })

        if (this.state.toastVisible) {
          Text(this.state.toastText)
            .fontSize(12)
            .fontColor(COLOR_INK)
            .backgroundColor(COLOR_PAPER_DEEP)
            .border({ width: { top: 2, left: 1, right: 1, bottom: 1 }, color: COLOR_RUST })
            .padding({ left: 14, right: 14, top: 10, bottom: 10 })
            .margin({ top: 52 })
            .alignSelf(ItemAlign.Start)
        }

        if (this.showSheet) {
          Column() {
            Blank()
            this.sheetBuilder()
          }
          .width('100%')
          .height('100%')
          .backgroundColor('#33000000')
          .onClick((): void => {
            this.showSheet = false;
          })
        }
        }
      }
    }
  }
}
