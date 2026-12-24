import UIAbility from '@ohos.app.ability.UIAbility';
import window from '@ohos.window';
import hilog from '@ohos.hilog';
import { LlmClient } from '../agent/LlmClient';

export default class EntryAbility extends UIAbility {
  onWindowStageCreate(windowStage: window.WindowStage): void {
    LlmClient.load(this.context);
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(0xDA00, 'EntryAbility', 'loadContent failed: %{public}d', err.code);
      } else {
        hilog.info(0xDA00, 'EntryAbility', 'loadContent success');
      }
    });
  }
}
