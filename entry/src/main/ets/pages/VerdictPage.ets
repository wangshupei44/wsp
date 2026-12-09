import { router } from '@kit.ArkUI';
import { EndingResult } from '../common/Types';
import { GameVM } from '../viewmodel/GameVM';

const OPTIONS: string[] = ['leave', 'accident', 'abandon'];
const LABELS: string[] = ['A', 'B', 'C'];
const OPTION_TEXT: string[] = [
  '他主动离开，把消失当成最后一次署名',
  '那晚是意外，断电只是掩护搬运',
  '证据不足，先封存档案'
];

@Entry
@Component
struct VerdictPage {
  @State selected: number = -1;
  @State tip: string = '';
  @State phase: string = '';
  private vm: GameVM = GameVM.instance();

  aboutToAppear(): void {
    this.phase = this.vm.state().phase;
  }

  onPick(index: number): void {
    this.selected = index;
    this.confirm(index);
  }

  confirm(index: number): void {
    AlertDialog.show({
      title: '写下结论',
      message: '这一步会把结论写进档案，之后不能更改。确定吗？',
      primaryButton: {
        value: '再想想',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确定归档',
        action: () => {
          this.submit(index);
        }
      }
    });
  }

  async submit(index: number): Promise<void> {
    const r: EndingResult = await this.vm.verdict(OPTIONS[index]);
    if (r.endingId === '') {
      this.tip = r.text;
      return;
    }
    router.replaceUrl({ url: 'pages/EndingPage' });
  }

  build() {
    Column() {
      Row() {
        Text('最终判断')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor('#E8E4DC')
          .layoutWeight(1)
        Text('返回')
          .fontSize(13)
          .fontColor('#9AA0A8')
          .onClick(() => {
            router.back();
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 16 })

      Text('泵房外的铁皮柜还开着。你要在这张纸上写一句话，\n档案就会按这句话结案。')
        .fontSize(13)
        .lineHeight(23)
        .fontColor('#8B9099')
        .padding({ left: 20, right: 20, top: 12 })

      Column({ space: 12 }) {
        ForEach(OPTIONS, (key: string, index: number) => {
          Column() {
            Row() {
              Text(LABELS[index])
                .fontSize(12)
                .fontColor('#C8A96A')
                .width(24)
              Text(OPTION_TEXT[index])
                .fontSize(14)
                .fontColor('#E8E4DC')
                .layoutWeight(1)
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .borderRadius(10)
          .backgroundColor(this.selected === index ? '#241F19' : '#171B21')
          .border({ width: 1, color: this.selected === index ? '#C8A96A' : '#262C34' })
          .onClick(() => {
            this.onPick(index);
          })
        }, (key: string) => key)
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 18 })

      if (this.phase !== 'Verdict') {
        Text('还不能判断：需要先到码头，并且「断电真相」成立。')
          .fontSize(12)
          .fontColor('#C08A8A')
          .padding({ left: 20, right: 20, top: 14 })
      }

      if (this.tip.length > 0) {
        Text(this.tip)
          .fontSize(12)
          .fontColor('#C08A8A')
          .padding({ left: 20, right: 20, top: 10 })
      }

      Blank()

      Button('重新查看线索板')
        .width('86%')
        .height(44)
        .backgroundColor('#1F242C')
        .fontColor('#9AA0A8')
        .onClick(() => {
          router.pushUrl({ url: 'pages/ClueBoardPage' });
        })
        .margin({ bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 170,
      colors: [['#0B0E13', 0.0], ['#101820', 0.7], ['#0F1A1F', 1.0]]
    })
  }
}

