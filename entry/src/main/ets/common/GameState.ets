import { CasePhase, SaveSnapshot } from './Types';

/**
 * 单局完整进度。全部可变状态只存在于这一个对象里，
 * 页面不保存副本，存档也只是它的快照。
 */
export class GameState {
  phase: string = CasePhase.Briefing;
  sceneId: string = '';
  actionLeft: number = 0;
  trust: number = 0;
  flags: string[] = [];
  clueIds: string[] = [];
  reviewedIds: string[] = [];
  pinnedIds: string[] = [];
  nodeIds: string[] = [];
  doneHotspots: string[] = [];
  visitedScenes: string[] = [];
  endingId: string = '';

  hasClue(clueId: string): boolean {
    return this.clueIds.indexOf(clueId) >= 0;
  }

  /** 硬前置按“已查阅”判定，不是“已获得” */
  hasReviewed(clueId: string): boolean {
    return this.reviewedIds.indexOf(clueId) >= 0;
  }

  hasFlag(flag: string): boolean {
    return this.flags.indexOf(flag) >= 0;
  }

  addClue(clueId: string): boolean {
    if (this.hasClue(clueId)) {
      return false;
    }
    this.clueIds.push(clueId);
    return true;
  }

  review(clueId: string): void {
    if (this.hasClue(clueId) && this.reviewedIds.indexOf(clueId) < 0) {
      this.reviewedIds.push(clueId);
    }
  }

  togglePin(clueId: string): void {
    const idx = this.pinnedIds.indexOf(clueId);
    if (idx >= 0) {
      this.pinnedIds.splice(idx, 1);
    } else {
      this.pinnedIds.push(clueId);
    }
  }

  addFlag(flag: string): void {
    if (this.flags.indexOf(flag) < 0) {
      this.flags.push(flag);
    }
  }

  addNode(nodeId: string): boolean {
    if (nodeId.length === 0 || this.nodeIds.indexOf(nodeId) >= 0) {
      return false;
    }
    this.nodeIds.push(nodeId);
    return true;
  }

  markHotspot(hotspotId: string): void {
    if (this.doneHotspots.indexOf(hotspotId) < 0) {
      this.doneHotspots.push(hotspotId);
    }
  }

  isHotspotDone(hotspotId: string): boolean {
    return this.doneHotspots.indexOf(hotspotId) >= 0;
  }

  visit(sceneId: string): boolean {
    if (this.visitedScenes.indexOf(sceneId) >= 0) {
      return false;
    }
    this.visitedScenes.push(sceneId);
    return true;
  }

  /** 剩余行动点上限保护，最低为 0 */
  costAction(n: number): void {
    this.actionLeft = this.actionLeft - n;
    if (this.actionLeft < 0) {
      this.actionLeft = 0;
    }
  }

  addTrust(delta: number, max: number): boolean {
    const before = this.trust;
    let next = this.trust + delta;
    if (next < 0) {
      next = 0;
    }
    if (next > max) {
      next = max;
    }
    this.trust = next;
    return next !== before;
  }

  toSnapshot(slot: number): SaveSnapshot {
    return {
      slot: slot,
      phase: this.phase,
      sceneId: this.sceneId,
      actionLeft: this.actionLeft,
      trust: this.trust,
      flags: this.flags.slice(0),
      clueIds: this.clueIds.slice(0),
      reviewedIds: this.reviewedIds.slice(0),
      pinnedIds: this.pinnedIds.slice(0),
      nodeIds: this.nodeIds.slice(0),
      doneHotspots: this.doneHotspots.slice(0),
      visitedScenes: this.visitedScenes.slice(0),
      endingId: this.endingId,
      updatedAt: Date.now()
    };
  }

  static fromSnapshot(s: SaveSnapshot): GameState {
    const st = new GameState();
    st.phase = s.phase;
    st.sceneId = s.sceneId;
    st.actionLeft = s.actionLeft;
    st.trust = s.trust;
    st.flags = s.flags.slice(0);
    st.clueIds = s.clueIds.slice(0);
    st.reviewedIds = s.reviewedIds.slice(0);
    st.pinnedIds = s.pinnedIds.slice(0);
    st.nodeIds = s.nodeIds.slice(0);
    st.doneHotspots = s.doneHotspots.slice(0);
    st.visitedScenes = s.visitedScenes.slice(0);
    st.endingId = s.endingId;
    return st;
  }

  clone(): GameState {
    return GameState.fromSnapshot(this.toSnapshot(0));
  }
}
