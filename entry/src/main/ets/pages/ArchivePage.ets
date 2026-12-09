import { router } from '@kit.ArkUI';
import { SlotMeta } from '../common/Types';
import { GameVM } from '../viewmodel/GameVM';

@Entry
@Component
struct ArchivePage {
  @State slots: SlotMeta[] = [];
  @State tip: string = '';
  private vm: GameVM = GameVM.instance();

  aboutToAppear(): void {
    this.refresh();
  }

  onPageShow(): void {
    this.refresh();
  }

  async refresh(): Promise<void> {
    this.slots = await this.vm.slots();
  }

  phaseName(phase: string): string {
    if (phase === 'Briefing') {
      return '接案';
    }
    if (phase === 'Fieldwork') {
      return '侦查';
    }
    if (phase === 'Reasoning') {
      return '推理';
    }
    if (phase === 'Verdict') {
      return '判断';
    }
    if (phase === 'Ending') {
      return '结局';
    }
    return '未使用';
  }

  async onSave(index: number): Promise<void> {
    const slot = index + 1;
    const ok = await this.vm.persist(slot);
    this.tip = ok ? '已保存到存档 ' + slot : '保存失败，请检查存储空间';
    await this.refresh();
  }

  async onLoad(index: number): Promise<void> {
    const slot = index + 1;
    const ok = await this.vm.loadSlot(slot);
    if (ok) {
      router.pushUrl({ url: 'pages/ScenePage' });
    } else {
      this.tip = '存档 ' + slot + ' 读取失败或已损坏';
    }
  }

  onRemove(index: number): void {
    const slot = index + 1;
    AlertDialog.show({
      title: '删除存档 ' + slot,
      message: '进度、线索与事件日志会一起清掉，不能恢复。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '删除',
        action: () => {
          this.vm.removeSlot(slot).then(() => {
            this.tip = '存档 ' + slot + ' 已删除';
            this.refresh();
          });
        }
      }
    });
  }

  build() {
    Column() {
      Row() {
        Text('档案库')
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

      Text('三个独立存档槽。退出应用再进来，可以从这里继续。')
        .fontSize(11)
        .fontColor('#7C838C')
        .padding({ left: 20, right: 20, top: 6 })

      Scroll() {
        Column({ space: 12 }) {
          ForEach(this.slots, (meta: SlotMeta, index: number) => {
            Column() {
              Row() {
                Text('存档 ' + meta.slot)
                  .fontSize(13)
                  .fontColor('#C8A96A')
                Blank()
                Text(meta.used ? this.phaseName(meta.phase) : '未使用')
                  .fontSize(11)
                  .fontColor(meta.used ? '#9AA0A8' : '#4C525A')
              }
              .width('100%')

              if (meta.used) {
                Row() {
                  Text('进度 ' + meta.progress + '%')
                    .fontSize(11)
                    .fontColor('#7C838C')
                  Text('线索 ' + meta.clueCount + '/7')
                    .fontSize(11)
                    .fontColor('#7C838C')
                    .margin({ left: 12 })
                }
                .width('100%')
                .margin({ top: 8 })
              }

              Row({ space: 8 }) {
                Button(meta.used ? '覆盖保存' : '保存到此处')
                  .layoutWeight(1)
                  .height(38)
                  .backgroundColor('#1F242C')
                  .fontColor('#D9D3C7')
                  .onClick(() => {
                    this.onSave(index);
                  })
                Button('载入')
                  .layoutWeight(1)
                  .height(38)
                  .backgroundColor(meta.used ? '#241F19' : '#171B21')
                  .fontColor(meta.used ? '#C8A96A' : '#5A6068')
                  .enabled(meta.used)
                  .onClick(() => {
                    this.onLoad(index);
                  })
                Button('删除')
                  .width(64)
                  .height(38)
                  .backgroundColor('#171B21')
                  .fontColor(meta.used ? '#C08A8A' : '#5A6068')
                  .enabled(meta.used)
                  .onClick(() => {
                    this.onRemove(index);
                  })
              }
              .width('100%')
              .margin({ top: 12 })
            }
            .width('100%')
            .padding(16)
            .borderRadius(10)
            .backgroundColor('#171B21')
            .border({ width: 1, color: '#262C34' })
          }, (meta: SlotMeta) => meta.slot.toString())
        }
        .padding({ left: 20, right: 20, top: 14, bottom: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      if (this.tip.length > 0) {
        Text(this.tip)
          .fontSize(12)
          .fontColor('#C8A96A')
          .padding({ left: 20, right: 20, bottom: 18 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0B0E13')
  }
}
