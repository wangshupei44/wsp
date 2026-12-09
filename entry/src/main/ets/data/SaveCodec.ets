import { SaveSnapshot } from '../common/Types';

/** 存档损坏专用异常，上层捕获后提示用户，不覆盖原档 */
export class SaveCorruptError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'SaveCorruptError';
  }
}

/**
 * 存档编解码。单独抽出来是为了让“损坏的存档”可以在单元测试里构造，
 * 不需要真的把用户文件写坏。
 */
export class SaveCodec {
  static encode(snap: SaveSnapshot): string {
    return JSON.stringify(snap);
  }

  static decode(text: string): SaveSnapshot {
    if (text.length === 0) {
      throw new SaveCorruptError('empty save text');
    }
    let parsed: SaveSnapshot | null = null;
    try {
      parsed = JSON.parse(text) as SaveSnapshot;
    } catch (e) {
      throw new SaveCorruptError('json parse failed');
    }
    if (parsed === null || parsed === undefined) {
      throw new SaveCorruptError('save is null');
    }
    if (parsed.phase === undefined || parsed.phase.length === 0) {
      throw new SaveCorruptError('save has no phase');
    }
    if (parsed.clueIds === undefined || parsed.flags === undefined ||
      parsed.nodeIds === undefined || parsed.visitedScenes === undefined) {
      throw new SaveCorruptError('save fields missing');
    }
    if (parsed.actionLeft === undefined || parsed.actionLeft < 0) {
      throw new SaveCorruptError('save actionLeft invalid');
    }
    if (parsed.slot === undefined || parsed.slot < 1 || parsed.slot > 3) {
      throw new SaveCorruptError('save slot invalid');
    }
    return parsed;
  }
}
