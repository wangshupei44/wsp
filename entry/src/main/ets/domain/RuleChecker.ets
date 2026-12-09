import { Constants, HotspotDef, RequiresDef, ResultCode, RuleDef, SceneDef } from '../common/Types';
import { GameState } from '../common/GameState';

/**
 * 前置条件校验。所有“能不能点”“能不能进”的判断都收在这里，
 * 引擎与页面都不另写一套条件。
 */
export class RuleChecker {
  /**
   * 返回缺失描述，空字符串表示条件已满足。
   */
  static hotspotReason(hotspot: HotspotDef, state: GameState): string {
    const req: RequiresDef | undefined = hotspot.requires;
    if (req === undefined) {
      return '';
    }
    if (req.clues !== undefined) {
      for (let i = 0; i < req.clues.length; i++) {
        if (!state.hasReviewed(req.clues[i])) {
          return '还缺少已查阅的线索：' + req.clues[i];
        }
      }
    }
    if (req.flags !== undefined) {
      for (let i = 0; i < req.flags.length; i++) {
        if (!state.hasFlag(req.flags[i])) {
          return '前置条件未满足：' + req.flags[i];
        }
      }
    }
    if (req.trustMin !== undefined && state.trust < req.trustMin) {
      return '信任值不足：需要 ' + req.trustMin + '，当前 ' + state.trust;
    }
    return '';
  }

  /**
   * 场景是否可进。requireTrust 与 altClues 之间是“或”关系，
   * requireClues 与 requireFlags 必须全部满足。
   */
  static sceneReason(scene: SceneDef, state: GameState): string {
    if (scene.requireClues !== undefined) {
      for (let i = 0; i < scene.requireClues.length; i++) {
        if (!state.hasReviewed(scene.requireClues[i])) {
          return '尚未解锁：缺少线索 ' + scene.requireClues[i];
        }
      }
    }
    if (scene.requireFlags !== undefined) {
      for (let i = 0; i < scene.requireFlags.length; i++) {
        if (!state.hasFlag(scene.requireFlags[i])) {
          return '尚未解锁：推理未成立 ' + scene.requireFlags[i];
        }
      }
    }
    if (scene.requireTrust !== undefined && state.trust < scene.requireTrust) {
      let altOk = false;
      if (scene.altClues !== undefined) {
        for (let i = 0; i < scene.altClues.length; i++) {
          if (state.hasReviewed(scene.altClues[i])) {
            altOk = true;
          }
        }
      }
      if (!altOk) {
        return '尚未解锁：需要老周的信任，或另一条能进钟楼的线索';
      }
    }
    return '';
  }

  /** 组合验证：返回命中的规则，未命中返回 undefined */
  static matchRule(rules: RuleDef[], clueIds: string[]): RuleDef | undefined {
    if (clueIds.length !== 2) {
      return undefined;
    }
    for (let i = 0; i < rules.length; i++) {
      const rule: RuleDef = rules[i];
      if (rule.requires.length !== 2) {
        continue;
      }
      const hitA: boolean = rule.requires[0] === clueIds[0] && rule.requires[1] === clueIds[1];
      const hitB: boolean = rule.requires[0] === clueIds[1] && rule.requires[1] === clueIds[0];
      if (hitA || hitB) {
        return rule;
      }
    }
    return undefined;
  }

  /** 全部线索是否已达到可进入推理阶段的条数 */
  static canReason(clueCount: number): boolean {
    return clueCount >= 3;
  }

  static phaseIndex(phase: string): number {
    if (phase === 'Briefing') {
      return 0;
    }
    if (phase === 'Fieldwork') {
      return 1;
    }
    if (phase === 'Reasoning') {
      return 2;
    }
    if (phase === 'Verdict') {
      return 3;
    }
    return 4;
  }

  /** 进度百分比：线索 40%、节点 40%、阶段 20% */
  static progress(clueCount: number, nodeCount: number, phase: string): number {
    const a = Math.min(clueCount, Constants.TOTAL_CLUES) / Constants.TOTAL_CLUES * 40;
    const b = Math.min(nodeCount, Constants.TOTAL_NODES) / Constants.TOTAL_NODES * 40;
    const c = RuleChecker.phaseIndex(phase) / 4 * 20;
    return Math.round(a + b + c);
  }

  static codeText(code: string): string {
    if (code === ResultCode.LOCKED) {
      return '条件未满足';
    }
    if (code === ResultCode.ALREADY_DONE) {
      return '已经做过';
    }
    if (code === ResultCode.NO_ACTIONS) {
      return '行动点已用尽';
    }
    if (code === ResultCode.CLAMPED) {
      return '已到上限';
    }
    return '完成';
  }
}
