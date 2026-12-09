/**
 * 场景热点：锁定态为灰底带“未解锁”，已完成态带勾，
 * 点击反馈由页面统一处理。
 */
@Component
export struct HotspotMarker {
  @Prop title: string = '';
  @Prop description: string = '';
  @Prop locked: boolean = false;
  @Prop done: boolean = false;
  onTap: () => void = () => {
  };

  build() {
    Column() {
      Row() {
        Text(this.title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.locked ? '#6B7280' : '#E8E4DC')
        Blank()
        if (this.locked) {
          Text('未解锁')
            .fontSize(11)
            .fontColor('#8B6A6A')
            .borderRadius(4)
            .border({ width: 1, color: '#5A4141' })
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
        } else if (this.done) {
          Text('已查看')
            .fontSize(11)
            .fontColor('#6E7F6A')
        }
      }
      .width('100%')

      Text(this.description)
        .fontSize(12)
        .fontColor(this.locked ? '#565B63' : '#9AA0A8')
        .width('100%')
        .margin({ top: 6 })
    }
    .width('100%')
    .padding(14)
    .borderRadius(10)
    .backgroundColor(this.locked ? '#14171C' : '#1A1F26')
    .border({ width: 1, color: this.locked ? '#1F242B' : '#2B323B' })
    .onClick(() => {
      this.onTap();
    })
  }
}
