import {
  ActionResult, ClueItem, Constants, ContentPack, EndingResult, HotspotDef, HotspotEffect,
  HotspotResult, HotspotView, ReasoningResult, ResultCode, RuleDef, SceneDef, SceneEntry,
  SceneView
} from '../common/Types';
import { GameState } from '../common/GameState';
import { RuleChecker } from './RuleChecker';
import { EndingResolver } from './EndingResolver';

/**
 * 案件规则引擎。纯逻辑，不碰 UI，不碰数据库，
 * 因此可以脱离设备在 hypium 里直接跑。
 */
export class CaseEngine {
  private pack: ContentPack;
  state: GameState = new GameState();

  constructor(pack: ContentPack) {
    this.pack = pack;
    this.newGame();
  }

  getPack(): ContentPack {
    return this.pack;
  }

  newGame(): void {
    const st = new GameState();
    st.phase = 'Briefing';
    st.sceneId = 'scene_archive';
    st.actionLeft = this.pack.initActions;
    st.addNode('N01');
    this.state = st;
  }

  restore(st: GameState): void {
    this.state = st;
  }

  /** 匿名信读完，阶段从接案推进到侦查。首场景的 1 点消耗留到真正进入时再扣 */
  startInvestigation(): void {
    if (this.state.phase === 'Briefing') {
      this.state.phase = 'Fieldwork';
    }
  }

  // ---------- 场景 ----------

  findScene(sceneId: string): SceneDef | undefined {
    for (let i = 0; i < this.pack.scenes.length; i++) {
      if (this.pack.scenes[i].id === sceneId) {
        return this.pack.scenes[i];
      }
    }
    return undefined;
  }

  currentScene(): SceneDef | undefined {
    return this.findScene(this.state.sceneId);
  }

  enterScene(sceneId: string): ActionResult {
    if (this.state.actionLeft <= 0) {
      return this.result(ResultCode.NO_ACTIONS, '行动点已经用尽，这一局只能先封存档案。');
    }
    const scene: SceneDef | undefined = this.findScene(sceneId);
    if (scene === undefined) {
      return this.result(ResultCode.LOCKED, '场景不存在');
    }
    const reason: string = RuleChecker.sceneReason(scene, this.state);
    if (reason.length > 0) {
      return this.result(ResultCode.LOCKED, reason);
    }

    const firstVisit: boolean = this.state.visit(sceneId);
    if (firstVisit) {
      this.state.costAction(Constants.ACTION_COST);
      if (scene.entryNodeId !== undefined) {
        this.state.addNode(scene.entryNodeId);
      }
    }
    this.state.sceneId = sceneId;
    this.settle();
    return {
      code: ResultCode.OK,
      message: firstVisit ? '进入 ' + scene.name + '，消耗 1 点行动力' : '回到 ' + scene.name,
      actionLeft: this.state.actionLeft,
      phase: this.state.phase
    };
  }

  /** 场景列表：供页面显示四个场景的锁定状态 */
  sceneEntries(): SceneEntry[] {
    const list: SceneEntry[] = [];
    for (let i = 0; i < this.pack.scenes.length; i++) {
      const scene: SceneDef = this.pack.scenes[i];
      const reason: string = RuleChecker.sceneReason(scene, this.state);
      list.push({
        id: scene.id,
        name: scene.name,
        locked: reason.length > 0,
        reason: reason,
        current: scene.id === this.state.sceneId
      });
    }
    return list;
  }

  getSceneView(): SceneView {
    const scene: SceneDef | undefined = this.currentScene();
    const views: HotspotView[] = [];
    if (scene !== undefined) {
      for (let i = 0; i < scene.hotspots.length; i++) {
        const hs: HotspotDef = scene.hotspots[i];
        const reason: string = RuleChecker.hotspotReason(hs, this.state);
        views.push({
          id: hs.id,
          title: hs.title,
          kind: hs.kind,
          description: hs.description === undefined ? '' : hs.description,
          locked: reason.length > 0,
          done: this.state.isHotspotDone(hs.id),
          reason: reason
        });
      }
    }
    return {
      sceneId: this.state.sceneId,
      name: scene === undefined ? '' : scene.name,
      subtitle: scene === undefined ? '' : scene.subtitle,
      phase: this.state.phase,
      actionLeft: this.state.actionLeft,
      progress: RuleChecker.progress(this.state.clueIds.length, this.state.nodeIds.length, this.state.phase),
      clues: this.state.clueIds.length,
      nodes: this.state.nodeIds.length,
      hotspots: views
    };
  }

  // ---------- 热点 ----------

  findHotspot(hotspotId: string): HotspotDef | undefined {
    for (let i = 0; i < this.pack.scenes.length; i++) {
      const scene: SceneDef = this.pack.scenes[i];
      for (let k = 0; k < scene.hotspots.length; k++) {
        if (scene.hotspots[k].id === hotspotId) {
          return scene.hotspots[k];
        }
      }
    }
    return undefined;
  }

  tapHotspot(hotspotId: string): HotspotResult {
    if (this.state.actionLeft <= 0) {
      return this.hotspotResult(ResultCode.NO_ACTIONS, '行动点已经用尽', '');
    }
    const hs: HotspotDef | undefined = this.findHotspot(hotspotId);
    if (hs === undefined) {
      return this.hotspotResult(ResultCode.LOCKED, '热点不存在', '');
    }
    if (this.state.isHotspotDone(hotspotId)) {
      // 判断台可以反复停留，不再扣点；其余热点重复点击只回 ALREADY_DONE
      if (hs.effect !== undefined && hs.effect.phase !== undefined) {
        return this.hotspotResult(ResultCode.ALREADY_DONE, '已经站在判断台前了，写下结论吧', '');
      }
      return this.hotspotResult(ResultCode.ALREADY_DONE, '这里没有新的东西了', '');
    }
    const reason: string = RuleChecker.hotspotReason(hs, this.state);
    if (reason.length > 0) {
      return this.hotspotResult(ResultCode.LOCKED, reason, '');
    }

    this.state.costAction(Constants.ACTION_COST);
    const msg = this.applyEffect(hs);
    this.state.markHotspot(hotspotId);
    this.state.addNode(hs.nodeId);
    this.settle();
    return {
      code: ResultCode.OK,
      message: msg,
      clueId: hs.effect === undefined || hs.effect.grantClue === undefined ? '' : hs.effect.grantClue,
      actionLeft: this.state.actionLeft,
      phase: this.state.phase
    };
  }

  /** 门卫老周的三段对话：出示借阅卡 +1，质疑失职 -1，帮忙拉电闸 +1 */
  resolveDialog(hotspotId: string, choice: string): HotspotResult {
    if (this.state.actionLeft <= 0) {
      return this.hotspotResult(ResultCode.NO_ACTIONS, '行动点已经用尽', '');
    }
    const hs: HotspotDef | undefined = this.findHotspot(hotspotId);
    if (hs === undefined) {
      return this.hotspotResult(ResultCode.LOCKED, '这里没有可以对话的人', '');
    }
    if (this.state.isHotspotDone(hotspotId)) {
      return this.hotspotResult(ResultCode.ALREADY_DONE, '老周已经不愿再多说', '');
    }

    let delta = 1;
    let msg = '';
    if (choice === 'blame') {
      delta = -1;
      msg = '你把失职两个字说得很重，他沉默了很久，转身去关窗。';
    } else if (choice === 'help') {
      delta = 1;
      msg = '你帮他把电闸推上去，他说这楼里晚上不该有人的。';
    } else {
      delta = 1;
      msg = '你出示了那张借阅卡，他的手停在半空，最后一句话是：他那天没出过门。';
    }

    const changed = this.state.addTrust(delta, Constants.MAX_TRUST);
    this.state.costAction(Constants.ACTION_COST);
    this.state.markHotspot(hotspotId);
    this.state.addNode(hs.nodeId);
    this.settle();

    let code = ResultCode.OK;
    if (!changed) {
      code = ResultCode.CLAMPED;
      msg = '信任值已经到上限，他不再往下说了。' + msg;
    }
    return {
      code: code,
      message: msg,
      clueId: '',
      actionLeft: this.state.actionLeft,
      phase: this.state.phase
    };
  }

  // ---------- 推理 ----------

  combine(clueIds: string[]): ReasoningResult {
    if (clueIds.length !== 2) {
      return { code: ResultCode.NEED_TWO, ruleId: '', message: '验证需要选中两条线索。' };
    }
    for (let i = 0; i < clueIds.length; i++) {
      if (!this.state.hasReviewed(clueIds[i])) {
        return { code: ResultCode.MISS, ruleId: '', message: '有线索还没有打开看过，先查阅再来验证。' };
      }
    }
    const rule: RuleDef | undefined = RuleChecker.matchRule(this.pack.rules, clueIds);
    if (rule === undefined) {
      return { code: ResultCode.MISS, ruleId: '', message: this.anyMissText(clueIds) };
    }
    if (this.state.hasFlag(rule.flag)) {
      return { code: ResultCode.ALREADY_DONE, ruleId: rule.id, message: '「' + rule.name + '」已经成立过。' };
    }
    this.state.addFlag(rule.flag);
    this.state.addNode(rule.nodeId);
    if (rule.flag === 'powerCut') {
      this.state.phase = 'Verdict';
    }
    return { code: ResultCode.HIT, ruleId: rule.id, message: rule.hitText };
  }

  // ---------- 判断 ----------

  verdict(option: string): EndingResult {
    if (this.state.phase !== 'Verdict') {
      return {
        endingId: '',
        name: '条件未满足',
        text: '还不能作出最终判断：先去码头，且「断电真相」需要成立。',
        missing: ''
      };
    }
    const result: EndingResult = EndingResolver.resolve(this.pack, this.state, option);
    this.state.endingId = result.endingId;
    this.state.phase = 'Ending';
    this.state.addNode('N12');
    return result;
  }

  evaluate(option: string): EndingResult {
    return EndingResolver.resolve(this.pack, this.state, option);
  }

  // ---------- 线索 ----------

  listClues(): ClueItem[] {
    const items: ClueItem[] = [];
    for (let i = 0; i < this.pack.clues.length; i++) {
      const def = this.pack.clues[i];
      if (!this.state.hasClue(def.id)) {
        continue;
      }
      let st = 'Discovered';
      if (this.state.pinnedIds.indexOf(def.id) >= 0) {
        st = 'Pinned';
      } else if (this.state.hasReviewed(def.id)) {
        st = 'Reviewed';
      }
      items.push({
        id: def.id,
        title: def.title,
        sceneId: def.sceneId,
        tags: def.tags,
        detail: def.detail,
        state: st
      });
    }
    return items;
  }

  reviewClue(clueId: string): void {
    this.state.review(clueId);
  }

  togglePin(clueId: string): void {
    this.state.togglePin(clueId);
  }

  // ---------- 内部 ----------

  private applyEffect(hs: HotspotDef): string {
    const effect: HotspotEffect | undefined = hs.effect;
    if (effect === undefined) {
      return '这里没有更多可查的东西了';
    }
    let msg = '查看完毕';
    if (effect.grantClue !== undefined) {
      const added = this.state.addClue(effect.grantClue);
      msg = added ? '获得线索：' + EndingResolver.clueTitle(this.pack, effect.grantClue) : '线索已在档案里';
    }
    if (effect.flags !== undefined) {
      for (let i = 0; i < effect.flags.length; i++) {
        this.state.addFlag(effect.flags[i]);
      }
    }
    if (effect.addTrust !== undefined) {
      this.state.addTrust(effect.addTrust, Constants.MAX_TRUST);
    }
    if (effect.phase !== undefined) {
      this.state.phase = effect.phase;
    }
    if (this.state.phase === 'Fieldwork' && RuleChecker.canReason(this.state.clueIds.length)) {
      this.state.phase = 'Reasoning';
    }
    return msg;
  }

  /** 行动点归零立即结算，不再接受交互 */
  private settle(): void {
    if (this.state.actionLeft <= 0) {
      this.state.actionLeft = 0;
      if (this.state.phase !== 'Ending') {
        this.state.phase = 'Ending';
        this.state.endingId = 'ending_seal';
      }
    }
  }

  private anyMissText(clueIds: string[]): string {
    for (let i = 0; i < this.pack.rules.length; i++) {
      const rule: RuleDef = this.pack.rules[i];
      let shared = false;
      for (let k = 0; k < clueIds.length; k++) {
        if (rule.requires.indexOf(clueIds[k]) >= 0) {
          shared = true;
        }
      }
      if (shared) {
        return rule.missText;
      }
    }
    return '这两条线索之间没有可以成立的推论。';
  }

  private result(code: string, message: string): ActionResult {
    return {
      code: code,
      message: message,
      actionLeft: this.state.actionLeft,
      phase: this.state.phase
    };
  }

  private hotspotResult(code: string, message: string, clueId: string): HotspotResult {
    return {
      code: code,
      message: message,
      clueId: clueId,
      actionLeft: this.state.actionLeft,
      phase: this.state.phase
    };
  }
}

