import { router } from '@kit.ArkUI';
import { GameVM } from '../viewmodel/GameVM';

@Entry
@Component
struct SettingsPage {
  @StorageLink('fontScale') fontScale: number = 1;
  @State darkMode: boolean = true;
  @State soundOn: boolean = false;
  @State tip: string = '';
  private vm: GameVM = GameVM.instance();

  onFont(scale: number): void {
    this.fontScale = scale;
    AppStorage.setOrCreate('fontScale', scale);
  }

  onClear(): void {
    AlertDialog.show({
      title: '清空全部数据',
      message: '三个存档、线索记录与事件日志都会被删除，无法恢复。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确认清空',
        action: () => {
          this.vm.clearAll().then(() => {
            this.tip = '已清空，回到首页可以重新开始';
          });
        }
      }
    });
  }

  build() {
    Column() {
      Row() {
        Text('设置')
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

      Column({ space: 14 }) {
        Row() {
          Text('深色模式')
            .fontSize(14)
            .fontColor('#D9D3C7')
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.darkMode })
            .onChange((on: boolean) => {
              this.darkMode = on;
            })
        }
        .width('100%')
        .padding(16)
        .borderRadius(10)
        .backgroundColor('#171B21')

        Row() {
          Text('音效')
            .fontSize(14)
            .fontColor('#D9D3C7')
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.soundOn })
            .onChange((on: boolean) => {
              this.soundOn = on;
            })
        }
        .width('100%')
        .padding(16)
        .borderRadius(10)
        .backgroundColor('#171B21')

        Column() {
          Text('正文字号')
            .fontSize(14)
            .fontColor('#D9D3C7')
            .width('100%')
          Row({ space: 8 }) {
            Button('小')
              .layoutWeight(1)
              .height(38)
              .backgroundColor(this.fontScale === 1 ? '#241F19' : '#1F242C')
              .fontColor(this.fontScale === 1 ? '#C8A96A' : '#9AA0A8')
              .onClick(() => {
                this.onFont(1);
              })
            Button('中')
              .layoutWeight(1)
              .height(38)
              .backgroundColor(this.fontScale === 1.15 ? '#241F19' : '#1F242C')
              .fontColor(this.fontScale === 1.15 ? '#C8A96A' : '#9AA0A8')
              .onClick(() => {
                this.onFont(1.15);
              })
            Button('大')
              .layoutWeight(1)
              .height(38)
              .backgroundColor(this.fontScale === 1.3 ? '#241F19' : '#1F242C')
              .fontColor(this.fontScale === 1.3 ? '#C8A96A' : '#9AA0A8')
              .onClick(() => {
                this.onFont(1.3);
              })
          }
          .width('100%')
          .margin({ top: 10 })
        }
        .width('100%')
        .padding(16)
        .borderRadius(10)
        .backgroundColor('#171B21')

        Button('清空全部数据')
          .width('100%')
          .height(44)
          .backgroundColor('#1A1416')
          .fontColor('#C08A8A')
          .border({ width: 1, color: '#3A2A2C' })
          .onClick(() => {
            this.onClear();
          })
          .margin({ top: 6 })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 18 })

      if (this.tip.length > 0) {
        Text(this.tip)
          .fontSize(12)
          .fontColor('#C8A96A')
          .padding({ left: 20, right: 20, top: 12 })
      }

      Blank()

      Text('雾隐档案：雨夜第七人\nDevEco Studio 26.0.0 · API 26.0.0 · ArkTS')
        .fontSize(10)
        .lineHeight(18)
        .fontColor('#4C525A')
        .textAlign(TextAlign.Center)
        .width('100%')
        .margin({ bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0B0E13')
  }
}
