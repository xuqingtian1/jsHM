import {
  AgentPlan, ChecklistItem, DotState, IntentResult, ItemGroup, SavedItem, SavedState, SceneMode, ToolEvidence
} from './DataTypes';
import { defaultItems } from './Templates';

const WEEKDAY_NAMES: string[] = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];

export function weekdayLabel(date: Date): string {
  return WEEKDAY_NAMES[date.getDay()];
}

export function dormLocationText(): string {
  return '宿舍 3 栋 · ' + weekdayLabel(new Date());
}

export const UNKNOWN_LOCATION_TEXT: string = '位置未知 · 手动场景';

@ObservedV2
export class AppState {
  @Trace items: ChecklistItem[] = defaultItems();
  @Trace subtitle: string = '早八去 3 号教学楼';
  @Trace locationText: string = dormLocationText();
  @Trace sceneMode: SceneMode = 'dorm';
  @Trace dotState: DotState = 'ok';
  @Trace offline: boolean = false;
  @Trace whyExpanded: boolean = false;
  @Trace evidence: ToolEvidence[] = [
    { tool: '今日安排', detail: '第一节课在 3 号教学楼' },
    { tool: '当前位置', detail: '在宿舍，还没出门' },
    { tool: '地点模板', detail: '按默认常备清单来' },
    { tool: '设备状态', detail: '通知和定位可在设置里查看' }
  ];
  @Trace busy: boolean = false;
  @Trace permissionGranted: boolean = false;
  @Trace locationKnown: boolean = false;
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
    let next: string = '';
    if (intent.destination.length > 0) {
      next = intent.timeText.length > 0
        ? (intent.timeText + '去' + intent.destination)
        : ('今天去' + intent.destination);
    } else if (intent.purpose.length > 0) {
      next = intent.timeText.length > 0 ? (intent.timeText + intent.purpose) : intent.purpose;
    } else if (intent.weatherMentioned) {
      next = intent.weatherRain ? '今天有雨，带伞' : '今天不下雨，伞看情况';
    } else if (intent.timeText.length > 0) {
      next = intent.timeText + '出门';
    }
    if (next.length > 0) {
      this.subtitle = next;
    }
    if (intent.weatherMentioned) {
      this.rain = intent.weatherRain;
    }
  }

  applyPlan(plan: AgentPlan): void {
    this.evidence = plan.evidence;
    this.offline = plan.offline;
    // 依据默认收起，用户点“为什么这么建议”再展开，避免自动展开后把新增条目顶出视口
    this.whyExpanded = false;
  }

  setScene(mode: SceneMode, locationText: string): void {
    this.sceneMode = mode;
    this.locationText = locationText;
    if (mode === 'out') {
      this.dotState = 'manual';
    } else {
      this.dotState = this.locationKnown ? 'ok' : 'offline';
    }
  }

  addItem(name: string, reason: string): string {
    const cleanName: string = name.trim().slice(0, 12);
    if (cleanName.length === 0) {
      return '先写个名字';
    }
    for (const item of this.items) {
      if (item.name === cleanName) {
        return '清单里已经有「' + cleanName + '」';
      }
    }
    const cleanReason: string = reason.trim().slice(0, 12);
    const fresh: ChecklistItem = new ChecklistItem('custom-' + Date.now().toString(),
      cleanName, cleanReason.length > 0 ? cleanReason : '手动加的', 'must');
    fresh.isNew = true;
    this.items.push(fresh);
    return '';
  }

  removeItem(id: string): boolean {
    if (this.items.length <= 1) {
      return false;
    }
    const before: number = this.items.length;
    this.items = this.items.filter((item: ChecklistItem): boolean => item.id !== id);
    return this.items.length < before;
  }

  resetItems(): void {
    this.items = defaultItems();
    // 默认清单里的伞按“今天有雨”放在必带，天气状态一并回到默认，避免理由与上下文打架
    this.rain = true;
  }

  snapshot(): SavedState {
    const list: SavedItem[] = [];
    for (const item of this.items) {
      list.push({
        id: item.id,
        name: item.name,
        reason: item.reason,
        group: item.group,
        done: item.done
      });
    }
    return {
      items: list,
      sceneMode: this.sceneMode,
      subtitle: this.subtitle,
      rain: this.rain
    };
  }

  hydrate(saved: SavedState | null): void {
    if (saved === null) {
      return;
    }
    const list: SavedItem[] | undefined = saved.items;
    if (list !== undefined && list.length > 0) {
      const restored: ChecklistItem[] = [];
      for (const raw of list) {
        if (typeof raw.id !== 'string' || typeof raw.name !== 'string' || raw.name.length === 0) {
          continue;
        }
        const reason: string = typeof raw.reason === 'string' ? raw.reason : '';
        const group: ItemGroup = raw.group === 'maybe' ? 'maybe' : 'must';
        restored.push(new ChecklistItem(raw.id, raw.name, reason, group, raw.done === true));
      }
      if (restored.length > 0) {
        this.items = restored;
      }
    }
    if (saved.sceneMode === 'out' || saved.sceneMode === 'dorm') {
      this.sceneMode = saved.sceneMode;
    }
    if (typeof saved.subtitle === 'string' && saved.subtitle.length > 0) {
      this.subtitle = saved.subtitle;
    }
    if (typeof saved.rain === 'boolean') {
      this.rain = saved.rain;
    }
    if (this.sceneMode === 'out') {
      this.locationText = '宿舍外 · 手动场景';
      this.dotState = 'manual';
    } else {
      this.locationText = this.locationKnown ? dormLocationText() : UNKNOWN_LOCATION_TEXT;
      this.dotState = this.locationKnown ? 'ok' : 'offline';
    }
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
