import preferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import hilog from '@ohos.hilog';
import { SavedState } from '../model/DataTypes';

const STORE_NAME: string = 'daimeidai_state';
const KEY_STATE: string = 'state_v1';

export class Persistence {
  private static ctx: common.Context | undefined = undefined;

  static init(ctx: common.Context): void {
    Persistence.ctx = ctx;
  }

  static async load(): Promise<SavedState | null> {
    try {
      const ctx: common.Context | undefined = Persistence.ctx;
      if (ctx === undefined) {
        return null;
      }
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: STORE_NAME });
      if (!store.hasSync(KEY_STATE)) {
        return null;
      }
      const raw: preferences.ValueType = store.getSync(KEY_STATE, '');
      if (typeof raw !== 'string' || raw.length === 0) {
        return null;
      }
      const parsed: SavedState = JSON.parse(raw) as SavedState;
      return parsed;
    } catch (error) {
      hilog.warn(0xDA04, 'Persistence', 'load failed, use defaults');
      return null;
    }
  }

  static save(state: SavedState): void {
    try {
      const ctx: common.Context | undefined = Persistence.ctx;
      if (ctx === undefined) {
        return;
      }
      const store: preferences.Preferences = preferences.getPreferencesSync(ctx, { name: STORE_NAME });
      store.putSync(KEY_STATE, JSON.stringify(state));
      store.flush().catch((): void => {});
    } catch (error) {
      hilog.warn(0xDA04, 'Persistence', 'save failed');
    }
  }
}
