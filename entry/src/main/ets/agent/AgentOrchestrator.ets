import { AgentPlan, ChecklistItem, SceneTemplate, ToolEvidence } from '../model/DataTypes';
import { AppState } from '../model/ChecklistStore';
import { placeTemplates } from '../model/Templates';
import { Coord } from '../system/LocationService';
import { IntentParser } from './IntentParser';
import { ToolKit } from './ToolKit';

export class AgentOrchestrator {
  static async run(query: string, state: AppState, coord: Coord | undefined): Promise<AgentPlan> {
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
          existing.reason = spec.reason;
          existing.group = spec.group;
          existing.isNew = true;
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
        umbrella.reason = '今天有雨';
        umbrella.group = 'must';
        umbrella.done = false;
      }
    }

    const summary: string = intent.source === 'llm' ? '按你的行程改好了' : '离线建议';
    return {
      summary: summary,
      evidence: evidence,
      added: added,
      removed: removed,
      offline: intent.source === 'local'
    };
  }
}
