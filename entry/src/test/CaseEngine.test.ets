import { describe, it, expect } from '@ohos/hypium';
import { CaseEngine } from '../../main/ets/domain/CaseEngine';
import { ContentLoader } from '../../main/ets/domain/ContentLoader';
import { SaveCodec, SaveCorruptError } from '../../main/ets/data/SaveCodec';
import { GameState } from '../../main/ets/common/GameState';
import { SaveSnapshot } from '../../main/ets/common/Types';
import { TEST_CONTENT } from './TestContent';

function buildEngine(): CaseEngine {
  const pack = ContentLoader.parse(TEST_CONTENT);
  const engine = new CaseEngine(pack);
  engine.startInvestigation();
  return engine;
}

/** 走到钟楼并把 C01、C07 都查阅掉，供组合验证用 */
function reachTower(engine: CaseEngine): void {
  engine.enterScene('scene_archive');
  engine.tapHotspot('hs_borrow_card');
  engine.reviewClue('clue_borrow_card');
  engine.tapHotspot('hs_duty_log');
  engine.reviewClue('clue_duty_log');
  engine.resolveDialog('dlg_zhou', 'show_card');
  engine.enterScene('scene_tower');
  engine.tapHotspot('hs_fuse');
  engine.tapHotspot('hs_telescope');
  engine.reviewClue('clue_borrow_card');
  engine.reviewClue('clue_telescope');
}

export default function caseEngineTest() {
  describe('CaseEngine', () => {

    // T01 正常：首次进入特藏室扣 1 点，返回 4 个热点
    it('T01_enter_scene_first_time', 0, () => {
      const engine = buildEngine();
      const r = engine.enterScene('scene_archive');
      expect(r.code).assertEqual('OK');
      expect(engine.state.actionLeft).assertEqual(23);
      expect(engine.state.phase).assertEqual('Fieldwork');
      expect(engine.getSceneView().hotspots.length).assertEqual(4);
    });

    // T02 正常：点击书架得到 C01
    it('T02_tap_hotspot_grant_clue', 0, () => {
      const engine = buildEngine();
      engine.enterScene('scene_archive');
      const r = engine.tapHotspot('hs_borrow_card');
      expect(r.code).assertEqual('OK');
      expect(r.clueId).assertEqual('clue_borrow_card');
      expect(engine.state.clueIds.length).assertEqual(1);
    });

    // T03 正常：C01 + C07 命中 K2
    it('T03_combine_hit_identity', 0, () => {
      const engine = buildEngine();
      reachTower(engine);
      const r = engine.combine(['clue_borrow_card', 'clue_telescope']);
      expect(r.code).assertEqual('HIT');
      expect(r.ruleId).assertEqual('K2');
      expect(engine.state.hasFlag('identity')).assertTrue();
    });

    // T04 边界：信任值钳制在 2，再加分返回 false
    it('T04_trust_clamp', 0, () => {
      const st = new GameState();
      st.addTrust(1, 2);
      st.addTrust(1, 2);
      expect(st.trust).assertEqual(2);
      const changed = st.addTrust(1, 2);
      expect(changed).assertFalse();
      expect(st.trust).assertEqual(2);
    });

    // T05 边界：行动点剩 1 时交互，交互生效后立即结算
    it('T05_last_action_settle', 0, () => {
      const engine = buildEngine();
      engine.enterScene('scene_archive');
      engine.state.actionLeft = 1;
      const r = engine.tapHotspot('hs_borrow_card');
      expect(r.code).assertEqual('OK');
      expect(r.clueId).assertEqual('clue_borrow_card');
      expect(engine.state.actionLeft).assertEqual(0);
      expect(engine.state.phase).assertEqual('Ending');
      expect(engine.state.endingId).assertEqual('ending_seal');
    });

    // T06 边界：结局条件差一条线索，回落封存并提示缺哪一条
    it('T06_ending_missing_one_clue', 0, () => {
      const engine = buildEngine();
      reachTower(engine);
      engine.combine(['clue_borrow_card', 'clue_telescope']);
      engine.state.phase = 'Verdict';
      const r = engine.verdict('leave');
      expect(r.endingId).assertEqual('ending_seal');
      expect(r.missing.indexOf('磁带') >= 0).assertTrue();
    });

    // T07 异常：未查阅 C01 就点通风口，返回 LOCKED 且不扣点
    it('T07_locked_hotspot_no_cost', 0, () => {
      const engine = buildEngine();
      engine.enterScene('scene_archive');
      const before = engine.state.actionLeft;
      const r = engine.tapHotspot('hs_vent');
      expect(r.code).assertEqual('LOCKED');
      expect(engine.state.actionLeft).assertEqual(before);
      expect(engine.state.clueIds.indexOf('clue_ticket')).assertEqual(-1);
    });

    // T08 异常：被截断的存档解析失败，抛出 SaveCorruptError
    it('T08_corrupt_save', 0, () => {
      let thrown = false;
      try {
        SaveCodec.decode('{"slot":1,"phase":"Fieldw');
      } catch (err) {
        const e = err as SaveCorruptError;
        thrown = e.name === 'SaveCorruptError';
      }
      expect(thrown).assertTrue();
    });

    // T09 异常恢复：快照写入再读回，状态逐字段一致
    it('T09_snapshot_roundtrip', 0, () => {
      const engine = buildEngine();
      reachTower(engine);
      const snap: SaveSnapshot = engine.state.toSnapshot(2);
      const text = SaveCodec.encode(snap);
      const back = SaveCodec.decode(text);
      const restored = GameState.fromSnapshot(back);
      expect(restored.phase).assertEqual(engine.state.phase);
      expect(restored.actionLeft).assertEqual(engine.state.actionLeft);
      expect(restored.clueIds.length).assertEqual(engine.state.clueIds.length);
      expect(restored.nodeIds.length).assertEqual(engine.state.nodeIds.length);
      expect(restored.hasFlag('blackout')).assertTrue();
      const next = buildEngine();
      next.restore(restored);
      expect(next.state.sceneId).assertEqual(engine.state.sceneId);
    });
  });
}
