import { ContentPack, EndingDef, EndingResult } from '../common/Types';
import { GameState } from '../common/GameState';

/**
 * 结局判定。严格按条件走：条件全满足才进入 A 或 B，
 * 否则一律回落到“封存”，并把缺哪一条线索说清楚。
 * 不做条件放宽，避免证据不足时误入真相结局。
 */
export class EndingResolver {
  static resolve(pack: ContentPack, state: GameState, verdict: string): EndingResult {
    const candidates: EndingDef[] = [];
    for (let i = 0; i < pack.endings.length; i++) {
      if (pack.endings[i].verdict === verdict) {
        candidates.push(pack.endings[i]);
      }
    }

    for (let i = 0; i < candidates.length; i++) {
      const ending: EndingDef = candidates[i];
      if (EndingResolver.satisfied(ending, state)) {
        return {
          endingId: ending.id,
          name: ending.name,
          text: ending.text,
          missing: ''
        };
      }
    }

    return EndingResolver.seal(pack, state, candidates, verdict);
  }

  static satisfied(ending: EndingDef, state: GameState): boolean {
    for (let i = 0; i < ending.requireFlags.length; i++) {
      if (!state.hasFlag(ending.requireFlags[i])) {
        return false;
      }
    }
    for (let i = 0; i < ending.requireClues.length; i++) {
      if (!state.hasReviewed(ending.requireClues[i])) {
        return false;
      }
    }
    return true;
  }

  static seal(pack: ContentPack, state: GameState, candidates: EndingDef[],
              verdict: string): EndingResult {
    let missing = '';
    if (candidates.length === 0 && verdict !== 'abandon') {
      missing = '这个判断没有对应的档案结论，先补一条能支撑它的证据。';
    } else if (candidates.length > 0) {
      const ending: EndingDef = candidates[0];
      const parts: string[] = [];
      for (let i = 0; i < ending.requireClues.length; i++) {
        if (!state.hasReviewed(ending.requireClues[i])) {
          parts.push(EndingResolver.clueTitle(pack, ending.requireClues[i]));
        }
      }
      for (let i = 0; i < ending.requireFlags.length; i++) {
        if (!state.hasFlag(ending.requireFlags[i])) {
          parts.push('未成立的推理「' + EndingResolver.flagTitle(pack, ending.requireFlags[i]) + '」');
        }
      }
      if (parts.length > 0) {
        missing = '还差：' + parts.join('、') + '。';
      }
    }

    let sealText = '';
    for (let i = 0; i < pack.endings.length; i++) {
      if (pack.endings[i].id === 'ending_seal') {
        sealText = pack.endings[i].text;
      }
    }
    return {
      endingId: 'ending_seal',
      name: '封存',
      text: sealText,
      missing: missing
    };
  }

  static clueTitle(pack: ContentPack, clueId: string): string {
    for (let i = 0; i < pack.clues.length; i++) {
      if (pack.clues[i].id === clueId) {
        return pack.clues[i].title;
      }
    }
    return clueId;
  }

  static flagTitle(pack: ContentPack, flag: string): string {
    for (let i = 0; i < pack.rules.length; i++) {
      if (pack.rules[i].flag === flag) {
        return pack.rules[i].name;
      }
    }
    return flag;
  }
}
