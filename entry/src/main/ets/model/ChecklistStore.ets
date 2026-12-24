import { AgentPlan, ChecklistItem, DotState, IntentResult, SceneMode, ToolEvidence } from './DataTypes';
import { defaultItems } from './Templates';

@ObservedV2
export class AppState {
  @Trace items: ChecklistItem[] = defaultItems();
  @Trace title: string = '出门前 3 分钟';
  @Trace subtitle: string = '早八去 3 号教学楼';
  @Trace locationText: string = '宿舍 3 栋 · 周四';
  @Trace sceneMode: SceneMode = 'dorm';
  @Trace dotState: DotState = 'ok';
  @Trace offline: boolean = false;
  @Trace whyExpanded: boolean = false;
  @Trace evidence: ToolEvidence[] = [
    { tool: '今日安排', detail: '第一节课在 3 号教学楼' },
    { tool: '当前位置', detail: '宿舍 3 栋，还没出门' },
    { tool: '地点模板', detail: '按默认常备清单来' },
    { tool: '设备状态', detail: '提醒开关可随时调' }
  ];
  @Trace busy: boolean = false;
  @Trace permissionGranted: boolean = false;
  @Trace notificationEnabled: boolean = false;
  @Trace scheduleText: string = '第一节课在 3 号教学楼';
  @Trace rain: boolean = true;
  @Trace toastText: string = '';
  @Trace toastVisible: boolean = false;

  remainingCount(): number {
    let count: number = 0;
    for (const item of this.items) {
      if (!item.done) {
        count++;
      }
    }
    return count;
  }

  remainingNames(): string[] {
    const names: string[] = [];
    for (const item of this.items) {
      if (!item.done) {
        names.push(item.name);
      }
    }
    return names;
  }

  toggle(id: string): void {
    for (const item of this.items) {
      if (item.id === id) {
        item.done = !item.done;
        break;
      }
    }
  }

  applyIntent(intent: IntentResult): void {
    if (intent.destination.length > 0) {
      this.subtitle = intent.timeText.length > 0
        ? (intent.timeText + '去' + intent.destination)
        : ('今天去' + intent.destination);
    } else if (intent.purpose.length > 0) {
      this.subtitle = intent.timeText.length > 0
        ? (intent.timeText + intent.purpose)
        : intent.purpose;
    } else if (intent.weatherRain) {
      this.subtitle = '今天有雨';
    } else if (intent.timeText.length > 0) {
      this.subtitle = intent.timeText + '出门';
    } else {
      this.subtitle = '没查到行程，按老规矩来';
    }
    this.rain = intent.weatherRain;
  }

  applyPlan(plan: AgentPlan): void {
    this.evidence = plan.evidence;
    this.offline = plan.offline;
    this.whyExpanded = true;
    if (this.remainingCount() === 0 && plan.added.length > 0) {
      this.showToast('齐了，走吧');
    }
  }

  setScene(mode: SceneMode, locationText: string): void {
    this.sceneMode = mode;
    this.locationText = locationText;
    this.dotState = mode === 'out' ? 'manual' : (this.dotState === 'offline' ? 'offline' : 'ok');
  }

  showToast(text: string): void {
    this.toastText = text;
    this.toastVisible = true;
  }

  clearToast(): void {
    this.toastVisible = false;
  }
}

export class AppStateStore {
  static readonly shared: AppState = new AppState();
}
