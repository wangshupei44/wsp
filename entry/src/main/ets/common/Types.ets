/**
 * 公共类型与常量。
 * 所有跨层传递的数据结构都定义在这里，领域层不引用 UI，UI 不引用数据库。
 */

export enum CasePhase {
  Briefing = 'Briefing',
  Fieldwork = 'Fieldwork',
  Reasoning = 'Reasoning',
  Verdict = 'Verdict',
  Ending = 'Ending'
}

export enum ClueState {
  Discovered = 'Discovered',
  Reviewed = 'Reviewed',
  Pinned = 'Pinned'
}

export enum ResultCode {
  OK = 'OK',
  LOCKED = 'LOCKED',
  ALREADY_DONE = 'ALREADY_DONE',
  NO_ACTIONS = 'NO_ACTIONS',
  CLAMPED = 'CLAMPED',
  HIT = 'HIT',
  MISS = 'MISS',
  NEED_TWO = 'NEED_TWO',
  CORRUPT = 'CORRUPT'
}

/** 热点前置条件：线索需已查阅，标记需已置位，信任值需达到下限 */
export interface RequiresDef {
  clues?: string[];
  flags?: string[];
  trustMin?: number;
}

/** 热点执行后的效果 */
export interface HotspotEffect {
  grantClue?: string;
  flags?: string[];
  addTrust?: number;
  phase?: string;
}

export interface HotspotDef {
  id: string;
  nodeId: string;
  title: string;
  kind: string;
  description?: string;
  requires?: RequiresDef;
  effect?: HotspotEffect;
}

export interface SceneDef {
  id: string;
  name: string;
  subtitle: string;
  entryNodeId?: string;
  requireClues?: string[];
  altClues?: string[];
  requireTrust?: number;
  requireFlags?: string[];
  hotspots: HotspotDef[];
}

export interface ClueDef {
  id: string;
  title: string;
  sceneId: string;
  tags: string[];
  detail: string;
}

export interface RuleDef {
  id: string;
  name: string;
  nodeId: string;
  requires: string[];
  flag: string;
  hitText: string;
  missText: string;
}

export interface EndingDef {
  id: string;
  name: string;
  verdict: string;
  requireFlags: string[];
  requireClues: string[];
  text: string;
}

export interface ContentPack {
  caseId: string;
  title: string;
  initActions: number;
  scenes: SceneDef[];
  clues: ClueDef[];
  rules: RuleDef[];
  endings: EndingDef[];
}

/** 视图层使用的线索对象 */
export interface ClueItem {
  id: string;
  title: string;
  sceneId: string;
  tags: string[];
  detail: string;
  state: string;
}

export interface HotspotView {
  id: string;
  title: string;
  kind: string;
  description: string;
  locked: boolean;
  done: boolean;
  reason: string;
}

export interface SceneEntry {
  id: string;
  name: string;
  locked: boolean;
  reason: string;
  current: boolean;
}

export interface SceneView {  sceneId: string;
  name: string;
  subtitle: string;
  phase: string;
  actionLeft: number;
  progress: number;
  clues: number;
  nodes: number;
  hotspots: HotspotView[];
}

export interface ActionResult {
  code: string;
  message: string;
  actionLeft: number;
  phase: string;
}

export interface HotspotResult {
  code: string;
  message: string;
  clueId: string;
  actionLeft: number;
  phase: string;
}

export interface ReasoningResult {
  code: string;
  ruleId: string;
  message: string;
}

export interface EndingResult {
  endingId: string;
  name: string;
  text: string;
  missing: string;
}

/** 存档快照：Preferences 里存的就是它序列化后的 JSON */
export interface SaveSnapshot {
  slot: number;
  phase: string;
  sceneId: string;
  actionLeft: number;
  trust: number;
  flags: string[];
  clueIds: string[];
  reviewedIds: string[];
  pinnedIds: string[];
  nodeIds: string[];
  doneHotspots: string[];
  visitedScenes: string[];
  endingId: string;
  updatedAt: number;
}

export interface SlotMeta {
  slot: number;
  used: boolean;
  phase: string;
  progress: number;
  clueCount: number;
  updatedAt: number;
  endingName: string;
}

export class Constants {
  static readonly PREF_NAME: string = 'mist_archive_pref';
  static readonly KEY_SLOT_PREFIX: string = 'save_slot_';
  static readonly KEY_SLOT_META: string = 'slot_meta';
  static readonly KEY_SETTINGS: string = 'settings';
  static readonly DB_NAME: string = 'mist_archive.db';
  static readonly TB_CLUE: string = 'tb_clue';
  static readonly TB_EVENT: string = 'tb_event_log';
  static readonly MAX_SLOT: number = 3;
  static readonly MAX_TRUST: number = 2;
  static readonly TOTAL_NODES: number = 12;
  static readonly TOTAL_CLUES: number = 7;
  static readonly ACTION_COST: number = 1;
  static readonly LOG_DOMAIN_LOGIC: number = 0x0001;
  static readonly LOG_DOMAIN_DATA: number = 0x0002;
}
