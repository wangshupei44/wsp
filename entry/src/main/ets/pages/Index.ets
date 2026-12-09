import { router } from '@kit.ArkUI';
import { SlotMeta } from '../common/Types';
import { GameVM } from '../viewmodel/GameVM';

const LETTER: string =
  '给下一位整理第七排书架的人：\n\n' +
  '如果你看到这张纸，说明档案室又把 2006 年的卷宗搬出来了。\n' +
  '那年 6 月 17 日的雨很大，二楼跳了闸，值班本上写着有人刷卡上楼。\n' +
  '第二天档案上写他 19 时离校，可他 21 点 40 分还在借阅簿上留了字。\n\n' +
  '别信结论，信你自己看到的。\n' +
  '线索板上的东西可以对起来试，试错了不要紧，不扣你的行动。\n' +
  '但三个小时之后，这栋楼就要锁门了。\n\n' +
  '——一个不愿意署名的人';

@Entry
@Component
struct Index {
  @State ready: boolean = false;
  @State hasSave: boolean = false;
  @State showLetter: boolean = false;
  @State typed: number = 0;
  @State tip: string = '';
  private vm: GameVM = GameVM.instance();
  private timer: number = -1;

  aboutToAppear(): void {
    this.bootstrap();
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  async bootstrap(): Promise<void> {
    await this.vm.whenReady();
    this.ready = true;
    if (this.vm.contentError.length > 0) {
      this.tip = this.vm.contentError;
    }
    const slots: SlotMeta[] = await this.vm.slots();
    for (let i = 0; i < slots.length; i++) {
      if (slots[i].used) {
        this.hasSave = true;
      }
    }
  }

  async onContinue(): Promise<void> {
    if (!this.hasSave) {
      return;
    }
    const slots: SlotMeta[] = await this.vm.slots();
    for (let i = 0; i < slots.length; i++) {
      if (slots[i].used) {
        const ok = await this.vm.loadSlot(slots[i].slot);
        if (ok) {
          router.pushUrl({ url: 'pages/ScenePage' });
          return;
        }
      }
    }
    this.tip = '存档读取失败，可以选择新开档。';
  }

  async onNewGame(): Promise<void> {
    // 内容没加载成功就不要往下走，否则会带着空案件进场景，点了热点全无反应
    if (this.vm.contentError.length > 0) {
      this.tip = this.vm.contentError;
      return;
    }
    await this.vm.newGame(1);
    this.showLetter = true;
    this.typed = 0;
    this.startType();
  }

  startType(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
    }
    this.timer = setInterval(() => {
      this.typed = this.typed + 2;
      if (this.typed >= LETTER.length) {
        this.typed = LETTER.length;
        clearInterval(this.timer);
        this.timer = -1;
      }
    }, 90);
  }

  async onFinishLetter(): Promise<void> {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    await this.vm.startInvestigation();
    this.showLetter = false;
    router.pushUrl({ url: 'pages/ScenePage' });
  }

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 160,
          colors: [['#0B0E13', 0.0], ['#141A22', 0.55], ['#1B2028', 1.0]]
        })

      Column() {
        Blank()
        Text('雾 隐 档 案')
          .fontSize(34)
          .fontWeight(FontWeight.Bold)
          .fontColor('#E8E4DC')
          .letterSpacing(4)
        Text('雨 夜 第 七 人')
          .fontSize(15)
          .fontColor('#C8A96A')
          .letterSpacing(6)
          .margin({ top: 12 })
        Text('校园线索推理 · 三小时 · 三个结局')
          .fontSize(12)
          .fontColor('#7C838C')
          .margin({ top: 18 })
        Blank()

        Column({ space: 12 }) {
          Button('继续调查')
            .width('100%')
            .height(48)
            .backgroundColor(this.hasSave ? '#C8A96A' : '#2A2F36')
            .fontColor(this.hasSave ? '#14171C' : '#6B7280')
            .enabled(this.hasSave)
            .onClick(() => {
              this.onContinue();
            })
          Button('新开档')
            .width('100%')
            .height(48)
            .backgroundColor('#1F242C')
            .fontColor('#D9D3C7')
            .border({ width: 1, color: '#333A44' })
            .onClick(() => {
              this.onNewGame();
            })
          Row({ space: 12 }) {
            Button('档案库')
              .layoutWeight(1)
              .height(44)
              .backgroundColor('#171B21')
              .fontColor('#9AA0A8')
              .onClick(() => {
                router.pushUrl({ url: 'pages/ArchivePage' });
              })
            Button('设置')
              .layoutWeight(1)
              .height(44)
              .backgroundColor('#171B21')
              .fontColor('#9AA0A8')
              .onClick(() => {
                router.pushUrl({ url: 'pages/SettingsPage' });
              })
          }
          .width('100%')
        }
        .width('100%')
        .padding({ left: 32, right: 32 })

        if (this.tip.length > 0) {
          Text(this.tip)
            .fontSize(12)
            .fontColor('#C08A8A')
            .margin({ top: 14 })
            .padding({ left: 32, right: 32 })
        }

        Text('2026 校史社 · 独立完成')
          .fontSize(10)
          .fontColor('#4C525A')
          .margin({ top: 28, bottom: 28 })
      }
      .width('100%')
      .height('100%')

      if (this.showLetter) {
        Column() {
          Column() {
            Text('匿名信')
              .fontSize(13)
              .fontColor('#C8A96A')
              .letterSpacing(2)
              .width('100%')
            Scroll() {
              Text(LETTER.substring(0, this.typed))
                .fontSize(15)
                .lineHeight(26)
                .fontColor('#D9D3C7')
                .width('100%')
                .margin({ top: 14 })
            }
            .layoutWeight(1)
            .scrollBar(BarState.Off)
            .width('100%')

            Row({ space: 12 }) {
              Button('跳过')
                .layoutWeight(1)
                .height(44)
                .backgroundColor('#1F242C')
                .fontColor('#9AA0A8')
                .onClick(() => {
                  this.onFinishLetter();
                })
              Button('读完了')
                .layoutWeight(1)
                .height(44)
                .backgroundColor('#C8A96A')
                .fontColor('#14171C')
                .onClick(() => {
                  this.onFinishLetter();
                })
            }
            .width('100%')
            .margin({ top: 16 })
          }
          .width('88%')
          .height('75%')
          .padding(22)
          .backgroundColor('#12161C')
          .borderRadius(14)
          .border({ width: 1, color: '#2A313A' })
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#000000CC')
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }
}
