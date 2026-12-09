/**
 * 线索卡：展示标题、标签、摘要与当前状态。
 * 点击一次即“已查阅”，这是硬前置判定的依据。
 */
@Component
export struct ClueCard {
  @Prop clueId: string = '';
  @Prop title: string = '';
  @Prop tagText: string = '';
  @Prop detail: string = '';
  @Prop state: string = 'Discovered';
  @Prop selected: boolean = false;
  onTap: () => void = () => {
  };
  onPin: () => void = () => {
  };

  stateText(): string {
    if (this.state === 'Pinned') {
      return '已钉选';
    }
    if (this.state === 'Reviewed') {
      return '已查阅';
    }
    return '未查阅';
  }

  build() {
    Column() {
      Row() {
        Text(this.title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#E8E4DC')
          .layoutWeight(1)
        Text(this.stateText())
          .fontSize(11)
          .fontColor(this.state === 'Discovered' ? '#8B9099' : '#C8A96A')
      }
      .width('100%')

      Row() {
        ForEach(this.tagText.split('、'), (tag: string) => {
          Text(tag)
            .fontSize(10)
            .fontColor('#7F7460')
            .backgroundColor('#241F19')
            .borderRadius(3)
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .margin({ right: 6 })
        }, (tag: string) => tag)
      }
      .width('100%')
      .margin({ top: 8 })

      if (this.state !== 'Discovered') {
        Text(this.detail)
          .fontSize(12)
          .lineHeight(18)
          .fontColor('#9AA0A8')
          .width('100%')
          .margin({ top: 8 })
      }
    }
    .width('100%')
    .padding(14)
    .borderRadius(10)
    .backgroundColor(this.selected ? '#221E18' : '#171B21')
    .border({ width: 1, color: this.selected ? '#C8A96A' : '#262C34' })
    .onClick(() => {
      this.onTap();
    })
    .gesture(
      LongPressGesture().onAction(() => {
        this.onPin();
      })
    )
  }
}
