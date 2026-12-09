import { router } from '@kit.ArkUI';
import { HotspotView, SceneEntry, SceneView } from '../common/Types';
import { HotspotMarker } from '../components/HotspotMarker';
import { PhaseProgress } from '../components/PhaseProgress';
import { GameVM } from '../viewmodel/GameVM';

function emptyScene(): SceneView {
  return {
    sceneId: '', name: '', subtitle: '', phase: 'Fieldwork', actionLeft: 0,
    progress: 0, clues: 0, nodes: 0, hotspots: [] as HotspotView[]
  };
}

@Entry
@Component
struct ScenePage {
  @State view: SceneView = emptyScene();
  @State scenes: SceneEntry[] = [];
  @State message: string = '';
  @State showMsg: boolean = false;
  @State showZhou: boolean = false;
  @StorageLink('fontScale') fontScale: number = 1;
  private vm: GameVM = GameVM.instance();

  aboutToAppear(): void {
    this.refresh();
  }

  onPageShow(): void {
    this.refresh();
  }

  refresh(): void {
    this.view = this.vm.sceneView();
    this.scenes = this.vm.engineRef().sceneEntries();
  }

  async onHotspot(hs: HotspotView): Promise<void> {
    if (hs.locked) {
      this.message = hs.reason;
      this.showMsg = true;
      return;
    }
    if (hs.kind === 'dialog') {
      this.showZhou = true;
      return;
    }
    const r = await this.vm.tap(hs.id);
    this.message = r.message;
    this.showMsg = true;
    this.refresh();
  }

  async onZhou(choice: string): Promise<void> {
    const r = await this.vm.talk('dlg_zhou', choice);
    this.showZhou = false;
    this.message = r.message;
    this.showMsg = true;
    this.refresh();
  }

  async onScene(entry: SceneEntry): Promise<void> {
    if (entry.locked) {
      this.message = entry.reason;
      this.showMsg = true;
      return;
    }
    const r = await this.vm.enterScene(entry.id);
    this.message = r.message;
    this.showMsg = true;
    this.refresh();
  }

  build() {
    Column() {
      // 顶部状态：行动点 + 阶段
      Row() {
        Column() {
          Text(this.view.name)
            .fontSize(18 * this.fontScale)
            .fontWeight(FontWeight.Medium)
            .fontColor('#E8E4DC')
          Text(this.view.subtitle)
            .fontSize(11)
            .fontColor('#7C838C')
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Column() {
          Text('行动 ' + this.view.actionLeft)
            .fontSize(14)
            .fontColor(this.view.actionLeft <= 5 ? '#C08A8A' : '#C8A96A')
          Text('线索 ' + this.view.clues + '/7')
            .fontSize(10)
            .fontColor('#7C838C')
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 16 })

      PhaseProgress({ progress: this.view.progress, phase: this.view.phase })
        .padding({ left: 20, right: 20, top: 10 })

      // 场景切换
      Scroll() {
        Row({ space: 8 }) {
          ForEach(this.scenes, (entry: SceneEntry) => {
            Text(entry.name.split(' · ')[0])
              .fontSize(11)
              .fontColor(entry.current ? '#C8A96A' : (entry.locked ? '#5A6068' : '#9AA0A8'))
              .padding({ left: 12, right: 12, top: 7, bottom: 7 })
              .borderRadius(14)
              .backgroundColor(entry.current ? '#241F19' : '#171B21')
              .border({ width: 1, color: entry.current ? '#C8A96A' : '#262C34' })
              .onClick(() => {
                this.onScene(entry);
              })
          }, (entry: SceneEntry) => entry.id)
        }
        .padding({ left: 20, right: 20 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .margin({ top: 14 })

      // 热点列表
      Scroll() {
        Column({ space: 10 }) {
          ForEach(this.view.hotspots, (hs: HotspotView) => {
            HotspotMarker({
              title: hs.title,
              description: hs.description,
              locked: hs.locked,
              done: hs.done,
              onTap: () => {
                this.onHotspot(hs);
              }
            })
          }, (hs: HotspotView) => hs.id)
        }
        .padding({ left: 20, right: 20, top: 8, bottom: 12 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      // 底部操作
      Row({ space: 10 }) {
        Button('线索板')
          .layoutWeight(1)
          .height(46)
          .backgroundColor('#1F242C')
          .fontColor('#D9D3C7')
          .border({ width: 1, color: '#333A44' })
          .onClick(() => {
            router.pushUrl({ url: 'pages/ClueBoardPage' });
          })
        Button('去码头判断')
          .layoutWeight(1)
          .height(46)
          .backgroundColor('#241F19')
          .fontColor('#C8A96A')
          .border({ width: 1, color: '#4A4032' })
          .onClick(() => {
            router.pushUrl({ url: 'pages/VerdictPage' });
          })
        Button('返回')
          .width(80)
          .height(46)
          .backgroundColor('#171B21')
          .fontColor('#7C838C')
          .onClick(() => {
            router.back();
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 10, bottom: 18 })

      // 结果提示
      if (this.showMsg) {
        Column() {
          Text(this.message)
            .fontSize(14)
            .lineHeight(22)
            .fontColor('#E8E4DC')
          Button('知道了')
            .height(40)
            .margin({ top: 14 })
            .backgroundColor('#C8A96A')
            .fontColor('#14171C')
            .onClick(() => {
              this.showMsg = false;
            })
        }
        .width('86%')
        .padding(20)
        .backgroundColor('#12161C')
        .borderRadius(12)
        .border({ width: 1, color: '#2A313A' })
        .position({ x: '7%', y: '32%' })
      }

      // 老周对话
      if (this.showZhou) {
        Column() {
          Text('老周')
            .fontSize(15)
            .fontColor('#C8A96A')
            .width('100%')
          Text('「这楼里晚上不该有人的。你要问什么，就问吧。」')
            .fontSize(13)
            .fontColor('#9AA0A8')
            .width('100%')
            .margin({ top: 10 })
          Button('出示借阅卡')
            .width('100%')
            .height(42)
            .margin({ top: 14 })
            .backgroundColor('#1F242C')
            .fontColor('#D9D3C7')
            .onClick(() => {
              this.onZhou('show_card');
            })
          Button('帮他拉电闸')
            .width('100%')
            .height(42)
            .margin({ top: 10 })
            .backgroundColor('#1F242C')
            .fontColor('#D9D3C7')
            .onClick(() => {
              this.onZhou('help');
            })
          Button('质疑他失职')
            .width('100%')
            .height(42)
            .margin({ top: 10 })
            .backgroundColor('#1F242C')
            .fontColor('#C08A8A')
            .onClick(() => {
              this.onZhou('blame');
            })
          Button('先不问了')
            .width('100%')
            .height(40)
            .margin({ top: 10 })
            .backgroundColor('#12161C')
            .fontColor('#7C838C')
            .onClick(() => {
              this.showZhou = false;
            })
        }
        .width('86%')
        .padding(20)
        .backgroundColor('#12161C')
        .borderRadius(12)
        .border({ width: 1, color: '#2A313A' })
        .position({ x: '7%', y: '22%' })
      }
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 160,
      colors: [['#0B0E13', 0.0], ['#141A22', 0.6], ['#1A1F27', 1.0]]
    })
  }
}
