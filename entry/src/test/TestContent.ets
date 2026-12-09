/**
 * 测试用剧情数据。结构与 rawfile/case_content.json 完全一致，
 * 只是把文案压短，方便断言。真机内容仍由 resources 加载。
 */
export const TEST_CONTENT: string = `{
  "caseId": "case_test",
  "title": "测试案件",
  "initActions": 24,
  "scenes": [
    {
      "id": "scene_archive", "name": "特藏室", "subtitle": "三层", "entryNodeId": "N02",
      "hotspots": [
        { "id": "hs_borrow_card", "nodeId": "N03", "title": "书架", "kind": "clue",
          "effect": { "grantClue": "clue_borrow_card" } },
        { "id": "hs_duty_log", "nodeId": "N04", "title": "记录本", "kind": "clue",
          "effect": { "grantClue": "clue_duty_log", "flags": ["dutySuspect"] } },
        { "id": "hs_vent", "nodeId": "N05", "title": "通风口", "kind": "clue",
          "requires": { "clues": ["clue_borrow_card"] },
          "effect": { "grantClue": "clue_ticket", "flags": ["pressOpen"] } },
        { "id": "dlg_zhou", "nodeId": "N06", "title": "老周", "kind": "dialog",
          "effect": { "addTrust": 1 } }
      ]
    },
    {
      "id": "scene_press", "name": "编辑部", "subtitle": "旧排版间",
      "requireClues": ["clue_ticket"],
      "hotspots": [
        { "id": "hs_draft", "nodeId": "N07", "title": "未刊稿", "kind": "clue",
          "effect": { "grantClue": "clue_draft" } },
        { "id": "hs_tape", "nodeId": "N08", "title": "磁带", "kind": "clue",
          "requires": { "clues": ["clue_duty_log"] },
          "effect": { "grantClue": "clue_tape" } }
      ]
    },
    {
      "id": "scene_tower", "name": "钟楼", "subtitle": "配电层",
      "requireTrust": 1, "altClues": ["clue_ticket"],
      "hotspots": [
        { "id": "hs_fuse", "nodeId": "N09", "title": "配电箱", "kind": "clue",
          "effect": { "grantClue": "clue_fuse", "flags": ["blackout"] } },
        { "id": "hs_telescope", "nodeId": "N09", "title": "望远镜", "kind": "clue",
          "requires": { "flags": ["blackout"] },
          "effect": { "grantClue": "clue_telescope" } }
      ]
    },
    {
      "id": "scene_dock", "name": "码头", "subtitle": "泵房",
      "requireFlags": ["powerCut"],
      "hotspots": [
        { "id": "hs_verdict", "nodeId": "N12", "title": "判断台", "kind": "action",
          "effect": { "phase": "Verdict" } }
      ]
    }
  ],
  "clues": [
    { "id": "clue_borrow_card", "title": "借阅卡", "sceneId": "scene_archive",
      "tags": ["时间"], "detail": "21:40 林" },
    { "id": "clue_ticket", "title": "车票", "sceneId": "scene_archive",
      "tags": ["物证"], "detail": "18 日残片" },
    { "id": "clue_duty_log", "title": "值班记录", "sceneId": "scene_archive",
      "tags": ["时间"], "detail": "20:00 跳闸" },
    { "id": "clue_draft", "title": "未刊稿", "sceneId": "scene_press",
      "tags": ["动机"], "detail": "结尾被划" },
    { "id": "clue_tape", "title": "磁带", "sceneId": "scene_press",
      "tags": ["人物"], "detail": "别开灯" },
    { "id": "clue_fuse", "title": "保险丝", "sceneId": "scene_tower",
      "tags": ["物证"], "detail": "剪切断口" },
    { "id": "clue_telescope", "title": "观察簿", "sceneId": "scene_tower",
      "tags": ["地点"], "detail": "21:35 码头" }
  ],
  "rules": [
    { "id": "K1", "name": "断电真相", "nodeId": "N10",
      "requires": ["clue_duty_log", "clue_fuse"], "flag": "powerCut",
      "hitText": "K1 命中", "missText": "时间与原因对不上" },
    { "id": "K2", "name": "第七人身份", "nodeId": "N11",
      "requires": ["clue_borrow_card", "clue_telescope"], "flag": "identity",
      "hitText": "K2 命中", "missText": "不是同一个时刻" }
  ],
  "endings": [
    { "id": "ending_echo", "name": "回声", "verdict": "leave",
      "requireFlags": ["identity"], "requireClues": ["clue_tape"], "text": "回声正文" },
    { "id": "ending_sink", "name": "沉湖", "verdict": "accident",
      "requireFlags": ["powerCut"], "requireClues": ["clue_ticket"], "text": "沉湖正文" },
    { "id": "ending_seal", "name": "封存", "verdict": "abandon",
      "requireFlags": [], "requireClues": [], "text": "封存正文" }
  ]
}`;
