import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Constants } from '../common/Types';
import { GameVM } from '../viewmodel/GameVM';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    AppStorage.setOrCreate('fontScale', 1);
    // 内容解析、三个仓库初始化都在这里完成，页面只等 whenReady
    GameVM.instance().init(this.context);
    hilog.info(Constants.LOG_DOMAIN_LOGIC, 'EntryAbility', 'onCreate');
  }

  onDestroy(): void {
    hilog.info(Constants.LOG_DOMAIN_LOGIC, 'EntryAbility', 'onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(Constants.LOG_DOMAIN_LOGIC, 'EntryAbility', 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(Constants.LOG_DOMAIN_LOGIC, 'EntryAbility', 'loadContent ok');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(Constants.LOG_DOMAIN_LOGIC, 'EntryAbility', 'window destroyed');
  }

  onForeground(): void {
    hilog.info(Constants.LOG_DOMAIN_LOGIC, 'EntryAbility', 'onForeground');
  }

  onBackground(): void {
    hilog.info(Constants.LOG_DOMAIN_LOGIC, 'EntryAbility', 'onBackground');
  }
}
