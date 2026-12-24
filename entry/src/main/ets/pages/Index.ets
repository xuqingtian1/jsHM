import router from '@ohos.router';
import common from '@ohos.app.ability.common';
import { KeyboardAvoidMode } from '@ohos.arkui.UIContext';
import { AppState, AppStateStore, dormLocationText, UNKNOWN_LOCATION_TEXT } from '../model/ChecklistStore';
import { ChecklistItem, ToolEvidence } from '../model/DataTypes';
import { CheckItem } from '../components/CheckItem';
import { PaperSurface } from '../components/PaperSurface';
import {
  COLOR_AMBER, COLOR_CREAM, COLOR_FOREST, COLOR_FOREST_DEEP, COLOR_INK, COLOR_INK_MUTED,
  COLOR_LINE, COLOR_PAPER, COLOR_SIGNAL, COLOR_SIGNAL_BRIGHT, easeOut
} from '../components/DesignTokens';
import { AgentOrchestrator } from '../agent/AgentOrchestrator';
import { LocationService, Coord, LocationStartResult } from '../system/LocationService';
import { NotificationService } from '../system/NotificationService';
import { ReminderFlow } from '../system/ReminderFlow';
import { Persistence } from '../system/Persistence';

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
  private clockTimer: number = -1;
  private scroller: Scroller = new Scroller();
  private locating: boolean = false;
  private hostCtx: common.UIAbilityContext | undefined = undefined;

  async aboutToAppear(): Promise<void> {
    this.updateClock();
    this.clockTimer = setInterval((): void => {
      this.updateClock();
    }, 15000);
    const ctx: common.Context | undefined = this.getUIContext().getHostContext();
    if (ctx === undefined) {
      return;
    }
    this.hostCtx = ctx as common.UIAbilityContext;
    this.notifier.enable(this.hostCtx).then((ok: boolean): void => {
      this.state.notificationEnabled = ok;
    });
    await this.syncLocation();
  }

  onPageShow(): void {
    NotificationService.isEnabled().then((ok: boolean): void => {
      this.state.notificationEnabled = ok;
    });
    if (!this.locating && !this.state.locationKnown) {
      this.syncLocation().then((): void => {});
    }
  }

  onBackPress(): boolean {
    if (this.showSheet) {
      this.closeSheet();
      return true;
    }
    return false;
  }

  aboutToDisappear(): void {
    this.location.stop();
    Persistence.save(this.state.snapshot());
    if (this.toastTimer >= 0) {
      clearTimeout(this.toastTimer);
    }
    if (this.clockTimer >= 0) {
      clearInterval(this.clockTimer);
    }
  }

  private async syncLocation(): Promise<void> {
    if (this.hostCtx === undefined || this.locating) {
      return;
    }
    this.locating = true;
    try {
      const res: LocationStartResult = await this.location.start(this.hostCtx, (coord: Coord): void => {
        this.onCoord(coord);
      });
      this.state.permissionGranted = res.granted;
      if (!res.located) {
        this.state.locationKnown = false;
        if (this.state.sceneMode === 'dorm') {
          this.state.dotState = 'offline';
          this.state.locationText = UNKNOWN_LOCATION_TEXT;
        }
      } else {
        this.state.locationKnown = true;
        if (this.state.sceneMode === 'dorm') {
          this.state.dotState = 'ok';
          this.state.locationText = dormLocationText();
        }
      }
    } finally {
      this.locating = false;
    }
  }

  private onCoord(coord: Coord): void {
    this.coord = coord;
    this.state.locationKnown = true;
    if (this.state.sceneMode === 'dorm' && LocationService.isOutsideDorm(coord)) {
      ReminderFlow.goOut(this.state, this.notifier, '已离开宿舍 · 围栏外').then((msg: string): void => {
        this.flash(msg);
        Persistence.save(this.state.snapshot());
      });
    } else if (this.state.sceneMode === 'dorm') {
      this.state.dotState = 'ok';
      this.state.locationText = dormLocationText();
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

  private doneCount(): number {
    return this.state.items.length - this.state.remainingCount();
  }

  private dotColor(): string {
    if (this.state.dotState === 'manual') {
      return COLOR_CREAM;
    }
    if (this.state.dotState === 'offline') {
      return '#8E9C95';
    }
    return COLOR_SIGNAL_BRIGHT;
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

  private openSheet(): void {
    this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE);
    animateTo({ curve: easeOut(), duration: 220 }, (): void => {
      this.showSheet = true;
    });
  }

  private closeSheet(): void {
    animateTo({ curve: easeOut(), duration: 220 }, (): void => {
      this.showSheet = false;
    });
    setTimeout((): void => {
      if (!this.showSheet) {
        this.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.OFFSET);
      }
    }, 280);
  }

  private async toggleScene(): Promise<void> {
    if (this.state.sceneMode === 'dorm') {
      const msg: string = await ReminderFlow.goOut(this.state, this.notifier, '宿舍外 · 手动场景');
      this.flash(msg);
    } else {
      const msg: string = await ReminderFlow.backDorm(this.state, this.notifier);
      this.flash(msg);
    }
    Persistence.save(this.state.snapshot());
  }

  private async submitQuery(): Promise<void> {
    const query: string = this.draft.trim().slice(0, 40);
    if (query.length === 0 || this.state.busy) {
      return;
    }
    this.state.busy = true;
    try {
      const plan = await AgentOrchestrator.run(query, this.state, this.coord);
      this.state.applyPlan(plan);
      this.flash(plan.summary);
      Persistence.save(this.state.snapshot());
    } finally {
      this.state.busy = false;
      this.draft = '';
      this.closeSheet();
      setTimeout((): void => {
        this.scroller.scrollEdge(Edge.Top);
      }, 180);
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
            Text('带没带')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_CREAM)
              .letterSpacing(1.5)
              .margin({ top: 3 })
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          Row() {
            Circle({ width: 7, height: 7 })
              .fill(this.dotColor())
            Text('设置')
              .fontSize(12)
              .fontColor(COLOR_CREAM)
              .margin({ left: 6 })
          }
          .padding({ left: 12, right: 4, top: 10, bottom: 10 })
          .onClick((): void => {
            router.pushUrl({ url: 'pages/SettingsPage' });
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)

        Row() {
          Text(this.clock)
            .fontSize(44)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_CREAM)
            .fontFamily('monospace')
            .letterSpacing(-1.5)
            .lineHeight(48)
          Blank()
          Text(this.state.sceneMode === 'dorm' ? '在宿舍' : '已出门')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_SIGNAL_BRIGHT)
            .letterSpacing(1)
            .border({ width: 1.5, color: COLOR_SIGNAL_BRIGHT, radius: 2 })
            .padding({ left: 9, right: 9, top: 5, bottom: 5 })
            .rotate({ angle: -4 })
            .margin({ bottom: 4, right: 4 })
        }
        .width('100%')
        .alignItems(VerticalAlign.Bottom)
        .margin({ top: 14 })

        Text(this.state.locationText)
          .fontSize(11)
          .fontColor(COLOR_CREAM)
          .opacity(0.68)
          .fontFamily('monospace')
          .margin({ top: 6 })

        if (this.state.remainingCount() > 0) {
          Row() {
            Text('还差')
              .fontSize(15)
              .fontColor(COLOR_CREAM)
              .margin({ bottom: 9 })
            Text(this.state.remainingCount().toString())
              .fontSize(62)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_SIGNAL_BRIGHT)
              .fontFamily('monospace')
              .letterSpacing(-2)
              .lineHeight(66)
              .margin({ left: 7, right: 7 })
            Text('样')
              .fontSize(15)
              .fontColor(COLOR_CREAM)
              .margin({ bottom: 9 })
            Blank()
            Text('已装 ' + this.doneCount() + ' / ' + this.state.items.length)
              .fontSize(10)
              .fontColor(COLOR_CREAM)
              .opacity(0.62)
              .fontFamily('monospace')
              .margin({ bottom: 10 })
          }
          .width('100%')
          .alignItems(VerticalAlign.Bottom)
          .margin({ top: 6 })
        } else {
          Row() {
            Text('齐了，走吧')
              .fontSize(32)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_CREAM)
              .letterSpacing(2)
              .lineHeight(66)
            Blank()
            Text('已装 ' + this.state.items.length + ' / ' + this.state.items.length)
              .fontSize(10)
              .fontColor(COLOR_CREAM)
              .opacity(0.62)
              .fontFamily('monospace')
              .margin({ bottom: 10 })
          }
          .width('100%')
          .alignItems(VerticalAlign.Bottom)
          .margin({ top: 6 })
        }

        Text(this.state.subtitle)
          .fontSize(13)
          .fontColor(COLOR_CREAM)
          .opacity(0.84)
          .lineHeight(20)
          .margin({ top: 2 })

        Row() {
          ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], (n: number): void => {
            Circle({ width: 6, height: 6 })
              .fill(COLOR_PAPER)
          }, (n: number): string => 'perf-' + n)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ top: 16 })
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
  sectionLabel(title: string, soft: boolean): void {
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
      Text((soft ? this.maybeItems() : this.mustItems())
        .filter((i: ChecklistItem): boolean => !i.done).length.toString() + ' 项')
        .fontSize(10)
        .fontColor(COLOR_INK_MUTED)
        .fontFamily('monospace')
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceBetween)
    .margin({ top: 12, bottom: 2 })
  }

  @Builder
  emptyGroup(text: string): void {
    Text(text)
      .fontSize(11)
      .fontColor(COLOR_INK_MUTED)
      .padding({ top: 10, bottom: 10 })
      .width('100%')
  }

  @Builder
  whyBlock(): void {
    Column() {
      Row() {
        Path()
          .commands(this.state.whyExpanded ? 'M2 10 L8 4 L14 10' : 'M4 2 L10 8 L4 14')
          .stroke(COLOR_INK_MUTED)
          .strokeWidth(1.8)
          .strokeLineCap(LineCapStyle.Round)
          .strokeLineJoin(LineJoinStyle.Round)
          .width(14)
          .height(14)
        Text('为什么这么建议')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_INK)
          .margin({ left: 8 })
        Blank()
        Text(this.state.evidence.length.toString() + ' 条依据')
          .fontSize(10)
          .fontColor(COLOR_INK_MUTED)
          .fontFamily('monospace')
      }
      .width('100%')
      .padding({ top: 14, bottom: 14 })
      .alignItems(VerticalAlign.Center)
      .onClick((): void => {
        const next: boolean = !this.state.whyExpanded;
        animateTo({ curve: easeOut(), duration: 220 }, (): void => {
          this.state.whyExpanded = next;
        });
        if (next) {
          setTimeout((): void => {
            this.scroller.scrollEdge(Edge.Bottom);
          }, 80);
        }
      })

      if (this.state.whyExpanded) {
        Column() {
          ForEach(this.state.evidence, (ev: ToolEvidence, idx: number): void => {
            Row() {
              Text((idx < 9 ? '0' : '') + (idx + 1).toString())
                .fontSize(10)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_SIGNAL)
                .fontFamily('monospace')
                .width(24)
                .margin({ top: 3 })
              Text(ev.tool + '：' + ev.detail)
                .fontSize(11)
                .fontColor(COLOR_INK_MUTED)
                .lineHeight(19)
                .layoutWeight(1)
            }
            .width('100%')
            .alignItems(VerticalAlign.Top)
            .margin({ top: 6 })
          }, (ev: ToolEvidence, idx: number): string => ev.tool + idx)
          if (this.state.offline) {
            Text('离线建议')
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_AMBER)
              .border({ width: 1, color: COLOR_AMBER, radius: 1 })
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .margin({ left: 24, top: 8 })
              .rotate({ angle: -2 })
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ bottom: 14 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .border({ width: { top: 1 }, color: COLOR_LINE })
    .margin({ top: 2 })
  }

  @Builder
  tearLine(): void {
    Row() {
      ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
        (n: number): void => {
          Row()
            .height(1)
            .layoutWeight(1)
            .backgroundColor(COLOR_LINE)
            .margin({ right: n === 21 ? 0 : 6 })
        }, (n: number): string => 'tear-' + n)
    }
    .width('100%')
    .margin({ bottom: 13 })
  }

  @Builder
  footerBar(): void {
    Column() {
      this.tearLine()
      Row() {
        Column() {
          Text('场景')
            .fontSize(9)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_INK_MUTED)
            .letterSpacing(1.6)
            .fontFamily('monospace')
          Row() {
            Row()
              .width(7)
              .height(7)
              .backgroundColor(this.state.sceneMode === 'dorm' ? COLOR_FOREST : COLOR_AMBER)
            Text(this.state.sceneMode === 'dorm' ? '我在宿舍' : '我出门了')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_INK)
              .margin({ left: 7 })
          }
          .margin({ top: 5 })
          .alignItems(VerticalAlign.Center)
        }
        .alignItems(HorizontalAlign.Start)
        .height(50)
        .justifyContent(FlexAlign.Center)
        .padding({ right: 12 })
        .onClick((): void => {
          this.toggleScene();
        })

        Blank()

        Row() {
          Text('说一句')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_CREAM)
            .letterSpacing(0.5)
          Path()
            .commands('M1 7 L15 7 M10 2 L15 7 L10 12')
            .stroke(COLOR_CREAM)
            .strokeWidth(2)
            .strokeLineCap(LineCapStyle.Round)
            .strokeLineJoin(LineJoinStyle.Round)
            .width(16)
            .height(14)
            .margin({ left: 9 })
        }
        .height(50)
        .padding({ left: 20, right: 18 })
        .backgroundColor(COLOR_SIGNAL)
        .borderRadius(2)
        .alignItems(VerticalAlign.Center)
        .onClick((): void => {
          this.openSheet();
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 6, bottom: 22 })
  }

  @Builder
  sheetBuilder(): void {
    Column() {
      Row() {
        Column() {
          Text('补一句行程')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_CREAM)
            .letterSpacing(0.5)
          Text('说清楚去哪、什么时候')
            .fontSize(11)
            .fontColor(COLOR_CREAM)
            .opacity(0.66)
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Text('收起')
          .fontSize(12)
          .fontColor(COLOR_CREAM)
          .opacity(0.84)
          .padding({ left: 12, top: 8, bottom: 8 })
          .onClick((): void => {
            this.closeSheet();
          })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 18, bottom: 16 })
      .backgroundColor(COLOR_FOREST)
      .alignItems(VerticalAlign.Top)

      Column() {
        Column() {
          TextInput({ text: this.draft, placeholder: '比如：下午去实验楼' })
            .fontSize(17)
            .fontColor(COLOR_INK)
            .placeholderColor('#8A8E84')
            .backgroundColor(Color.Transparent)
            .border({ width: 0 })
            .borderRadius(0)
            .caretColor(COLOR_FOREST)
            .maxLength(40)
            .padding({ left: 0, right: 0, top: 10, bottom: 10 })
            .onChange((value: string): void => {
              this.draft = value;
            })
            .onSubmit((): void => {
              this.submitQuery();
            })
        }
        .width('100%')
        .border({ width: { bottom: 2 }, color: COLOR_FOREST })
        .margin({ top: 4 })

        Row() {
          ForEach(['下午去实验楼', '今天下雨', '早八去教学楼'], (chip: string): void => {
            Text(chip)
              .fontSize(11)
              .fontColor(COLOR_INK_MUTED)
              .border({ width: 1, color: COLOR_LINE, radius: 1 })
              .padding({ left: 8, right: 8, top: 6, bottom: 6 })
              .margin({ right: 6 })
              .onClick((): void => {
                this.draft = chip;
              })
          }, (chip: string): string => chip)
        }
        .margin({ top: 12 })

        Row() {
          Text('算了')
            .fontSize(13)
            .fontColor(COLOR_INK_MUTED)
            .padding({ top: 10, bottom: 10, right: 14 })
            .onClick((): void => {
              this.closeSheet();
            })
          Blank()
          Row() {
            Text(this.state.busy ? '改清单…' : '改清单')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_CREAM)
            Path()
              .commands('M1 7 L15 7 M10 2 L15 7 L10 12')
              .stroke(COLOR_CREAM)
              .strokeWidth(2)
              .strokeLineCap(LineCapStyle.Round)
              .strokeLineJoin(LineJoinStyle.Round)
              .width(15)
              .height(13)
              .margin({ left: 8 })
          }
          .height(46)
          .padding({ left: 18, right: 16 })
          .backgroundColor(COLOR_SIGNAL)
          .borderRadius(2)
          .alignItems(VerticalAlign.Center)
          .onClick((): void => {
            this.submitQuery();
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .margin({ top: 16 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 14, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
      .backgroundColor(COLOR_PAPER)
    }
    .width('100%')
    .transition(
      TransitionEffect.translate({ y: 56 })
        .combine(TransitionEffect.OPACITY)
        .animation({ curve: easeOut(), duration: 220 })
    )
  }

  build() {
    Stack() {
      PaperSurface() {
        Column() {
          this.headerBlock()

          Scroll(this.scroller) {
            Column() {
              this.sectionLabel('必带', false)
              if (this.mustItems().length === 0) {
                this.emptyGroup('必带里暂时是空的')
              }
              ForEach(this.mustItems(), (item: ChecklistItem, index: number): void => {
                CheckItem({
                  item: item,
                  index: index + 1,
                  onToggle: (id: string): void => {
                    this.state.toggle(id);
                    Persistence.save(this.state.snapshot());
                  }
                })
              }, (item: ChecklistItem): string => item.id)

              this.sectionLabel('看情况', true)
              if (this.maybeItems().length === 0) {
                this.emptyGroup('暂时没有看情况的项')
              }
              ForEach(this.maybeItems(), (item: ChecklistItem, index: number): void => {
                CheckItem({
                  item: item,
                  index: this.mustItems().length + index + 1,
                  onToggle: (id: string): void => {
                    this.state.toggle(id);
                    Persistence.save(this.state.snapshot());
                  }
                })
              }, (item: ChecklistItem): string => item.id)

              this.whyBlock()
            }
            .width('100%')
            .padding({ left: 24, right: 24, top: 6, bottom: 6 })
            .alignItems(HorizontalAlign.Start)
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)

          this.footerBar()
        }
        .width('100%')
        .height('100%')
      }

      if (this.state.toastVisible) {
        Column() {
          Blank()
          Text(this.state.toastText)
            .fontSize(12)
            .fontColor(COLOR_CREAM)
            .backgroundColor(COLOR_INK)
            .borderRadius(2)
            .padding({ left: 16, right: 16, top: 11, bottom: 11 })
            .margin({ left: 24, bottom: 108 })
        }
        .width('100%')
        .height('100%')
        .alignItems(HorizontalAlign.Start)
        .hitTestBehavior(HitTestMode.None)
      }

      if (this.showSheet) {
        Column() {
          Blank()
          this.sheetBuilder()
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#66071410')
        .transition(TransitionEffect.OPACITY.animation({ curve: easeOut(), duration: 220 }))
        .onClick((): void => {
          this.closeSheet();
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
