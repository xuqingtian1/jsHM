import UIAbility from '@ohos.app.ability.UIAbility';
import window from '@ohos.window';
import hilog from '@ohos.hilog';
import { LlmClient } from '../agent/LlmClient';
import { AppStateStore } from '../model/ChecklistStore';
import { SavedState } from '../model/DataTypes';
import { Persistence } from '../system/Persistence';

export default class EntryAbility extends UIAbility {
  onWindowStageCreate(windowStage: window.WindowStage): void {
    LlmClient.load(this.context);
    Persistence.init(this.context);
    Persistence.load().then((saved: SavedState | null): void => {
      AppStateStore.shared.hydrate(saved);
    });
    try {
      const mainWindow: window.Window = windowStage.getMainWindowSync();
      mainWindow.setWindowSystemBarProperties({
        statusBarColor: '#0C3A31',
        statusBarContentColor: '#FBF7EE',
        navigationBarColor: '#F5EFE2',
        navigationBarContentColor: '#101C18'
      });
    } catch (err) {
      hilog.warn(0xDA00, 'EntryAbility', 'setWindowSystemBarProperties failed');
    }
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(0xDA00, 'EntryAbility', 'loadContent failed: %{public}d', err.code);
      } else {
        hilog.info(0xDA00, 'EntryAbility', 'loadContent success');
      }
    });
  }
}
