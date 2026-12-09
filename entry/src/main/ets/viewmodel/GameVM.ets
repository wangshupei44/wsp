import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  ActionResult, ClueItem, Constants, ContentPack, EndingResult, HotspotResult,
  ReasoningResult, SceneView, SlotMeta
} from '../common/Types';
import { GameState } from '../common/GameState';
import { CaseEngine } from '../domain/CaseEngine';
import { ContentLoader } from '../domain/ContentLoader';
import { SaveRepository } from '../data/SaveRepository';
import { ClueRepository } from '../data/ClueRepository';
import { EventLogRepo } from '../data/EventLogRepo';

/**
 * 全局唯一的视图模型。状态只在这里持有，
 * 页面通过 onPageShow 重新读取，不在本地留副本。
 */
export class GameVM {
  private static inst: GameVM = new GameVM();
  private engine: CaseEngine | null = null;
  private saveRepo: SaveRepository = new SaveRepository();
  private clueRepo: ClueRepository = new ClueRepository();
  private logRepo: EventLogRepo = new EventLogRepo();
  private readyPromise: Promise<void> | null = null;
  private degraded: boolean = false;
  activeSlot: number = 1;
  contentReady: boolean = false;
  contentError: string = '';
  lastEnding: EndingResult | null = null;

  static instance(): GameVM {
    return GameVM.inst;
  }

  /** Ability 启动时调用一次，不 await；页面用 whenReady 等它 */
  init(context: common.UIAbilityContext): void {
    this.readyPromise = this.doInit(context);
  }

  async whenReady(): Promise<void> {
    const p = this.readyPromise;
    if (p !== null) {
      await p;
    }
  }

  private async doInit(context: common.UIAbilityContext): Promise<void> {
    let pack: ContentPack = ContentLoader.emptyPack();
    try {
      const bytes = await context.resourceManager.getRawFileContent('case_content.json');
      const decoder = util.TextDecoder.create('utf-8');
      const text = decoder.decodeToString(bytes);
      pack = ContentLoader.parse(text);
      this.contentReady = true;
    } catch (err) {
      const e = err as BusinessError;
      this.contentError = '剧情资源异常，暂时无法进入场景';
      this.contentReady = false;
      hilog.error(Constants.LOG_DOMAIN_LOGIC, 'GameVM', 'load content failed: %{public}s', e.message);
    }
    this.engine = new CaseEngine(pack);
    try {
      await this.saveRepo.init(context);
      await this.clueRepo.init(context);
      await this.logRepo.init(context);
      this.degraded = this.clueRepo.isDegraded();
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(Constants.LOG_DOMAIN_DATA, 'GameVM', 'repo init failed: %{public}s', e.message);
      this.degraded = true;
    }
  }

  isDegraded(): boolean {
    return this.degraded;
  }

  engineRef(): CaseEngine {
    return this.engine as CaseEngine;
  }

  state(): GameState {
    return this.engineRef().state;
  }

  // ---------- 流程 ----------

  async newGame(slot: number): Promise<void> {
    this.activeSlot = slot;
    this.engineRef().newGame();
    await this.sync();
    await this.persist(slot);
  }

  async startInvestigation(): Promise<void> {
    this.engineRef().startInvestigation();
    await this.persist(this.activeSlot);
  }

  async enterScene(sceneId: string): Promise<ActionResult> {
    const r: ActionResult = this.engineRef().enterScene(sceneId);
    await this.persist(this.activeSlot);
    return r;
  }

  async tap(hotspotId: string): Promise<HotspotResult> {
    const r: HotspotResult = this.engineRef().tapHotspot(hotspotId);
    await this.persist(this.activeSlot);
    await this.logRepo.append(this.activeSlot, {
      nodeId: hotspotId, action: 'tap', trustAfter: this.state().trust, createdAt: Date.now()
    });
    return r;
  }

  async talk(hotspotId: string, choice: string): Promise<HotspotResult> {
    const r: HotspotResult = this.engineRef().resolveDialog(hotspotId, choice);
    await this.persist(this.activeSlot);
    await this.logRepo.append(this.activeSlot, {
      nodeId: hotspotId, action: 'talk:' + choice, trustAfter: this.state().trust, createdAt: Date.now()
    });
    return r;
  }

  combine(clueIds: string[]): ReasoningResult {
    const r: ReasoningResult = this.engineRef().combine(clueIds);
    this.persist(this.activeSlot);
    return r;
  }

  evaluate(option: string): EndingResult {
    return this.engineRef().evaluate(option);
  }

  async verdict(option: string): Promise<EndingResult> {
    const r: EndingResult = this.engineRef().verdict(option);
    this.lastEnding = r;
    await this.persist(this.activeSlot);
    return r;
  }

  // ---------- 视图 ----------

  sceneView(): SceneView {
    return this.engineRef().getSceneView();
  }

  clues(): ClueItem[] {
    return this.engineRef().listClues();
  }

  async review(clueId: string): Promise<void> {
    this.engineRef().reviewClue(clueId);
    await this.clueRepo.upsert(this.activeSlot, {
      clueId: clueId, state: 'Reviewed', discoveredAt: Date.now()
    });
    await this.persist(this.activeSlot);
  }

  togglePin(clueId: string): void {
    this.engineRef().togglePin(clueId);
  }

  // ---------- 存档 ----------

  async persist(slot: number): Promise<boolean> {
    if (!this.saveRepo.isReady()) {
      return false;
    }
    return await this.saveRepo.save(slot, this.state().toSnapshot(slot));
  }

  async slots(): Promise<SlotMeta[]> {
    return await this.saveRepo.listSlots();
  }

  async loadSlot(slot: number): Promise<boolean> {
    const snap = await this.saveRepo.load(slot);
    if (snap === null) {
      return false;
    }
    this.engineRef().restore(GameState.fromSnapshot(snap));
    this.activeSlot = slot;
    return true;
  }

  async removeSlot(slot: number): Promise<void> {
    await this.saveRepo.remove(slot);
    await this.clueRepo.clearSlot(slot);
    await this.logRepo.clearSlot(slot);
  }

  async clearAll(): Promise<void> {
    for (let i = 1; i <= Constants.MAX_SLOT; i++) {
      await this.removeSlot(i);
    }
    this.engineRef().newGame();
  }

  /** 线索入库：新得线索时同步写 RDB */
  async sync(): Promise<void> {
    const st = this.state();
    for (let i = 0; i < st.clueIds.length; i++) {
      const state = st.reviewedIds.indexOf(st.clueIds[i]) >= 0 ? 'Reviewed' : 'Discovered';
      await this.clueRepo.upsert(this.activeSlot, {
        clueId: st.clueIds[i], state: state, discoveredAt: Date.now()
      });
    }
  }
}
