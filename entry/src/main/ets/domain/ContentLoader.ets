import { ContentPack, ClueDef, EndingDef, RuleDef, SceneDef } from '../common/Types';

/**
 * 剧情内容加载与校验。
 * 内容与逻辑分离：改文案不需要改代码，但引用完整性在启动时就要拦下来，
 * 避免运行期出现“点了热点没反应”的静默失败。
 */
export class ContentLoader {
  static parse(text: string): ContentPack {
    const pack = JSON.parse(text) as ContentPack;
    ContentLoader.validate(pack);
    return pack;
  }

  static validate(pack: ContentPack): void {
    if (pack === undefined || pack === null) {
      throw new Error('content pack is empty');
    }
    if (pack.scenes === undefined || pack.scenes.length === 0) {
      throw new Error('content pack has no scene');
    }
    if (pack.clues === undefined || pack.clues.length === 0) {
      throw new Error('content pack has no clue');
    }
    const clueIds: string[] = [];
    for (let i = 0; i < pack.clues.length; i++) {
      clueIds.push(pack.clues[i].id);
    }
    const flagOfRule: string[] = [];
    for (let i = 0; i < pack.rules.length; i++) {
      flagOfRule.push(pack.rules[i].flag);
    }

    for (let i = 0; i < pack.scenes.length; i++) {
      const scene: SceneDef = pack.scenes[i];
      if (scene.hotspots === undefined || scene.hotspots.length === 0) {
        throw new Error('scene has no hotspot: ' + scene.id);
      }
      if (scene.requireClues !== undefined) {
        ContentLoader.checkClueRefs(scene.requireClues, clueIds, 'scene ' + scene.id);
      }
      if (scene.altClues !== undefined) {
        ContentLoader.checkClueRefs(scene.altClues, clueIds, 'scene ' + scene.id);
      }
      for (let k = 0; k < scene.hotspots.length; k++) {
        const hs = scene.hotspots[k];
        if (hs.requires !== undefined && hs.requires.clues !== undefined) {
          ContentLoader.checkClueRefs(hs.requires.clues, clueIds, 'hotspot ' + hs.id);
        }
        if (hs.effect !== undefined && hs.effect.grantClue !== undefined &&
          clueIds.indexOf(hs.effect.grantClue) < 0) {
          throw new Error('hotspot grants unknown clue: ' + hs.effect.grantClue);
        }
      }
    }

    for (let i = 0; i < pack.rules.length; i++) {
      const rule: RuleDef = pack.rules[i];
      for (let k = 0; k < rule.requires.length; k++) {
        if (clueIds.indexOf(rule.requires[k]) < 0) {
          throw new Error('rule requires unknown clue: ' + rule.requires[k]);
        }
      }
    }

    for (let i = 0; i < pack.endings.length; i++) {
      const ending: EndingDef = pack.endings[i];
      for (let k = 0; k < ending.requireClues.length; k++) {
        if (clueIds.indexOf(ending.requireClues[k]) < 0) {
          throw new Error('ending requires unknown clue: ' + ending.requireClues[k]);
        }
      }
      for (let k = 0; k < ending.requireFlags.length; k++) {
        if (flagOfRule.indexOf(ending.requireFlags[k]) < 0) {
          throw new Error('ending requires unknown flag: ' + ending.requireFlags[k]);
        }
      }
    }
  }

  /** 启动兜底：内容异常时给一个空案件，禁止进入场景，而不是崩溃 */
  static emptyPack(): ContentPack {
    const pack: ContentPack = {
      caseId: 'case_invalid',
      title: '剧情资源异常',
      initActions: 0,
      scenes: [] as SceneDef[],
      clues: [] as ClueDef[],
      rules: [] as RuleDef[],
      endings: [] as EndingDef[]
    };
    return pack;
  }

  private static checkClueRefs(ids: string[], clueIds: string[], owner: string): void {
    for (let i = 0; i < ids.length; i++) {
      if (clueIds.indexOf(ids[i]) < 0) {
        throw new Error(owner + ' references unknown clue: ' + ids[i]);
      }
    }
  }
}
