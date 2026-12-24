export type ItemGroup = 'must' | 'maybe';
export type SceneMode = 'dorm' | 'out';
export type DotState = 'ok' | 'manual' | 'offline';
export type SourceKind = 'llm' | 'local';

@ObservedV2
export class ChecklistItem {
  @Trace id: string = '';
  @Trace name: string = '';
  @Trace reason: string = '';
  @Trace group: ItemGroup = 'must';
  @Trace done: boolean = false;
  @Trace isNew: boolean = false;

  constructor(id: string, name: string, reason: string, group: ItemGroup = 'must', done: boolean = false) {
    this.id = id;
    this.name = name;
    this.reason = reason;
    this.group = group;
    this.done = done;
  }
}

export interface SuggestedItem {
  name: string;
  reason: string;
}

export interface IntentResult {
  destination: string;
  timeText: string;
  purpose: string;
  weatherRain: boolean;
  weatherMentioned: boolean;
  suggestions: SuggestedItem[];
  source: SourceKind;
}

export interface ToolEvidence {
  tool: string;
  detail: string;
}

export interface AgentPlan {
  summary: string;
  evidence: ToolEvidence[];
  added: string[];
  removed: string[];
  offline: boolean;
}

export interface TemplateSpec {
  id: string;
  name: string;
  reason: string;
  group: ItemGroup;
}

export interface SceneTemplate {
  place: string;
  note: string;
  items: TemplateSpec[];
  dropIds: string[];
}

export interface SavedItem {
  id: string;
  name: string;
  reason: string;
  group: ItemGroup;
  done: boolean;
}

export interface SavedState {
  items?: SavedItem[];
  sceneMode?: SceneMode;
  subtitle?: string;
  rain?: boolean;
}
