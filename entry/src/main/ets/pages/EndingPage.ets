import { router } from '@kit.ArkUI';
import { EndingResult } from '../common/Types';
import { GameVM } from '../viewmodel/GameVM';

@Entry
@Component
struct EndingPage {
  @State title: string = '档案';
  @State body: string = '';
  @State missing: string = '';
  @State reveal: number = 0;
  private vm: GameVM = GameVM.instance();

  aboutToAppear(): void {
    const r: EndingResult | null = this.vm.lastEnding;
    if (r !== null) {
      this.title = r.name;
      this.body = r.text;
      this.missing = r.missing;
    } else {
      this.body = '没有拿到这次的结论文本，请回到首页重新进入档案。';
    }
    this.fade();
  }

  fade(): void {
    const timer: number = setInterval(() => {
      this.reveal = this.reveal + 4;
      if (this.reveal >= 100) {
        this.reveal = 100;
        clearInterval(timer);
      }
    }, 40);
  }

  async restart(): Promise<void> {
    await this.vm.newGame(1);
    router.clear();
    router.pushUrl({ url: 'pages/ScenePage' });
  }

  build() {
    Column() {
      Blank()
      Text(this.title)
        .fontSize(30)
        .fontWeight(FontWeight.Bold)
        .fontColor('#C8A96A')
        .letterSpacing(6)
      Text('结 局')
        .fontSize(11)
        .fontColor('#7C838C')
        .letterSpacing(3)
        .margin({ top: 8 })

      Scroll() {
        Column() {
          Text(this.body)
            .fontSize(14)
            .lineHeight(26)
            .fontColor('#D9D3C7')
            .opacity(this.reveal / 100)
            .width('100%')
          if (this.missing.length > 0) {
            Text(this.missing)
              .fontSize(12)
              .lineHeight(20)
              .fontColor('#C08A8A')
              .width('100%')
              .margin({ top: 18 })
          }
        }
        .width('100%')
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .padding({ left: 24, right: 24, top: 22 })

      Column({ space: 10 }) {
        Button('重新开始')
          .width('100%')
          .height(46)
          .backgroundColor('#C8A96A')
          .fontColor('#14171C')
          .onClick(() => {
            this.restart();
          })
        Button('回到首页')
          .width('100%')
          .height(44)
          .backgroundColor('#1F242C')
          .fontColor('#9AA0A8')
          .onClick(() => {
            router.clear();
            router.pushUrl({ url: 'pages/Index' });
          })
        Text('结论已写入档案，可在首页档案库查看')
          .fontSize(10)
          .fontColor('#4C525A')
          .margin({ top: 4 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [['#0A0D12', 0.0], ['#121A20', 1.0]]
    })
  }
}
