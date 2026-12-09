import { router } from '@kit.ArkUI';
import { ClueItem, ReasoningResult } from '../common/Types';
import { ClueCard } from '../components/ClueCard';
import { GameVM } from '../viewmodel/GameVM';

const TABS: string[] = ['all', 'unread', 'pinned'];

@Entry
@Component
struct ClueBoardPage {
  @State items: ClueItem[] = [];
  @State selected: string[] = [];
  @State result: string = '';
  @State hit: boolean = false;
  @State filter: string = 'all';
  private vm: GameVM = GameVM.instance();

  aboutToAppear(): void {
    this.refresh();
  }

  onPageShow(): void {
    this.refresh();
  }

  refresh(): void {
    this.items = this.vm.clues();
  }

  visible(): ClueItem[] {
    const list: ClueItem[] = [];
    for (let i = 0; i < this.items.length; i++) {
      const it: ClueItem = this.items[i];
      if (this.filter === 'all') {
        list.push(it);
      } else if (this.filter === 'pinned' && it.state === 'Pinned') {
        list.push(it);
      } else if (this.filter === 'unread' && it.state === 'Discovered') {
        list.push(it);
      }
    }
    return list;
  }

  async onCard(it: ClueItem): Promise<void> {
    if (it.state === 'Discovered') {
      await this.vm.review(it.id);
    }
    const idx = this.selected.indexOf(it.id);
    if (idx >= 0) {
      this.selected.splice(idx, 1);
    } else if (this.selected.length < 2) {
      this.selected.push(it.id);
    } else {
      this.selected.shift();
      this.selected.push(it.id);
    }
    this.refresh();
  }

  onPin(it: ClueItem): void {
    this.vm.togglePin(it.id);
    this.refresh();
  }

  onVerify(): void {
    const r: ReasoningResult = this.vm.combine(this.selected);
    this.result = r.message;
    this.hit = r.code === 'HIT';
    this.refresh();
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('线索板')
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .fontColor('#E8E4DC')
          Text('已收 ' + this.items.length + ' / 7 条，选中两条可以发起验证')
            .fontSize(11)
            .fontColor('#7C838C')
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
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

      Row({ space: 8 }) {
        ForEach(TABS, (key: string) => {
          Text(key === 'all' ? '全部' : (key === 'unread' ? '未查阅' : '已钉选'))
            .fontSize(11)
            .fontColor(this.filter === key ? '#C8A96A' : '#7C838C')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(12)
            .backgroundColor(this.filter === key ? '#241F19' : '#171B21')
            .onClick(() => {
              this.filter = key;
            })
        }, (key: string) => key)
        Blank()
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 12 })

      if (this.items.length === 0) {
        Column() {
          Text('还没有线索')
            .fontSize(13)
            .fontColor('#5A6068')
          Text('回到场景里点点看，书架和值班台都还没翻')
            .fontSize(11)
            .fontColor('#3F454D')
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 10 }) {
            ForEach(this.visible(), (it: ClueItem) => {
              ClueCard({
                clueId: it.id,
                title: it.title,
                tagText: it.tags.join('、'),
                detail: it.detail,
                state: it.state,
                selected: this.selected.indexOf(it.id) >= 0,
                onTap: () => {
                  this.onCard(it);
                },
                onPin: () => {
                  this.onPin(it);
                }
              })
            }, (it: ClueItem) => it.id + it.state)
          }
          .padding({ left: 20, right: 20, top: 10, bottom: 12 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }

      if (this.result.length > 0) {
        Column() {
          Text(this.hit ? '推理成立' : '还不能对上')
            .fontSize(12)
            .fontColor(this.hit ? '#C8A96A' : '#C08A8A')
            .width('100%')
          Text(this.result)
            .fontSize(13)
            .lineHeight(21)
            .fontColor('#D9D3C7')
            .width('100%')
            .margin({ top: 8 })
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 12, bottom: 4 })
        .backgroundColor(this.hit ? '#1A1712' : '#1A1416')
      }

      Row({ space: 10 }) {
        Text('已选 ' + this.selected.length + ' / 2')
          .fontSize(11)
          .fontColor('#7C838C')
          .layoutWeight(1)
        Button('发起验证')
          .width(120)
          .height(44)
          .backgroundColor(this.selected.length === 2 ? '#C8A96A' : '#2A2F36')
          .fontColor(this.selected.length === 2 ? '#14171C' : '#6B7280')
          .enabled(this.selected.length === 2)
          .onClick(() => {
            this.onVerify();
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 10, bottom: 18 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0B0E13')
  }
}

