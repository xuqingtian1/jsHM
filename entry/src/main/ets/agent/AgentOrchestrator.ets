import { AgentPlan, ChecklistItem, SceneTemplate, ToolEvidence } from '../model/DataTypes';
import { AppState } from '../model/ChecklistStore';
import { placeTemplates } from '../model/Templates';
import { Coord } from '../system/LocationService';
import { IntentParser } from './IntentParser';
import { ToolKit } from './ToolKit';

export class AgentOrchestrator {
  static async run(query: string, state: AppState, coord: Coord | undefined): Promise<AgentPlan> {
    const subtitleBefore: string = state.subtitle;
    const intent = await IntentParser.parse(query, state);
    state.applyIntent(intent);

    const evidence: ToolEvidence[] = [
      ToolKit.querySchedule(state),
      ToolKit.queryLocation(state, coord),
      ToolKit.queryEssentials(intent.destination),
      ToolKit.queryDeviceState(state)
    ];

    const added: string[] = [];
    const removed: string[] = [];
    let touched: boolean = false;
    for (const item of state.items) {
      item.isNew = false;
    }

    const templates: SceneTemplate[] = placeTemplates();
    let matched: SceneTemplate | undefined = undefined;
    for (const tpl of templates) {
      if (intent.destination.includes(tpl.place)) {
        matched = tpl;
        break;
      }
    }

    if (matched !== undefined) {
      for (const dropId of matched.dropIds) {
        const before: number = state.items.length;
        state.items = state.items.filter((item: ChecklistItem): boolean => item.id !== dropId);
        if (state.items.length < before) {
          removed.push(dropId);
        }
      }
      for (const spec of matched.items) {
        let existing: ChecklistItem | undefined = undefined;
        for (const item of state.items) {
          if (item.id === spec.id) {
            existing = item;
            break;
          }
        }
        if (existing === undefined) {
          const fresh: ChecklistItem = new ChecklistItem(spec.id, spec.name, spec.reason, spec.group);
          fresh.isNew = true;
          state.items.push(fresh);
          added.push(spec.name);
        } else {
          if (existing.reason !== spec.reason || existing.group !== spec.group) {
            touched = true;
          }
          existing.reason = spec.reason;
          existing.group = spec.group;
        }
      }
    }

    if (intent.weatherRain) {
      let umbrella: ChecklistItem | undefined = undefined;
      for (const item of state.items) {
        if (item.id === 'umb') {
          umbrella = item;
          break;
        }
      }
      if (umbrella === undefined) {
        const fresh: ChecklistItem = new ChecklistItem('umb', '伞', '今天有雨', 'must');
        fresh.isNew = true;
        state.items.push(fresh);
        added.push('伞');
      } else {
        if (umbrella.reason !== '今天有雨' || umbrella.group !== 'must' || umbrella.done) {
          touched = true;
        }
        umbrella.reason = '今天有雨';
        umbrella.group = 'must';
        umbrella.done = false;
      }
    } else if (intent.weatherMentioned) {
      // 用户明确说今天不下雨：伞移到“看情况”，理由改成不下雨，不再占必带
      for (const item of state.items) {
        if (item.id === 'umb') {
          if (item.reason !== '今天不下雨' || item.group !== 'maybe') {
            touched = true;
          }
          item.reason = '今天不下雨';
          item.group = 'maybe';
          break;
        }
      }
    }

    for (const suggestion of intent.suggestions) {
      let exact: ChecklistItem | undefined = undefined;
      let similar: boolean = false;
      for (const item of state.items) {
        if (item.name === suggestion.name) {
          exact = item;
          break;
        }
        if (item.name.includes(suggestion.name) || suggestion.name.includes(item.name)) {
          similar = true;
        }
      }
      if (similar && exact === undefined) {
        continue;
      }
      if (exact === undefined) {
        const fresh: ChecklistItem = new ChecklistItem(
          AgentOrchestrator.suggestionId(state, suggestion.name), suggestion.name, suggestion.reason, 'must');
        fresh.isNew = true;
        state.items.push(fresh);
        added.push(suggestion.name);
      } else if (exact.reason !== suggestion.reason || exact.group !== 'must') {
        exact.reason = suggestion.reason;
        exact.group = 'must';
        touched = true;
      }
    }

    const changed: boolean = added.length > 0 || removed.length > 0 || touched;
    const tripChanged: boolean = state.subtitle !== subtitleBefore;
    let summary: string;
    if (intent.source === 'llm') {
      if (changed) {
        summary = '按你的行程改好了';
      } else if (tripChanged) {
        summary = '行程记下了，清单没动';
      } else {
        summary = '没听懂，清单没动';
      }
    } else {
      if (changed) {
        summary = '离线建议，已按本地规则调整';
      } else if (tripChanged) {
        summary = '离线建议，行程记下了';
      } else {
        summary = '离线建议，清单没动';
      }
    }
    return {
      summary: summary,
      evidence: evidence,
      added: added,
      removed: removed,
      offline: intent.source === 'local'
    };
  }

  private static suggestionId(state: AppState, name: string): string {
    let candidate: string = 'sug-' + name;
    let suffix: number = 1;
    let clash: boolean = true;
    while (clash) {
      clash = false;
      for (const item of state.items) {
        if (item.id === candidate) {
          clash = true;
          break;
        }
      }
      if (clash) {
        candidate = 'sug-' + name + '-' + suffix;
        suffix++;
      }
    }
    return candidate;
  }
}
