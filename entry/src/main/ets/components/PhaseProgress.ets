/**
 * 阶段进度条：常驻显示“已走到哪一段”，与行动点一起构成关键状态提示。
 */
@Component
export struct PhaseProgress {
  @Prop progress: number = 0;
  @Prop phase: string = 'Fieldwork';

  phaseName(): string {
    if (this.phase === 'Briefing') {
      return '接案';
    }
    if (this.phase === 'Fieldwork') {
      return '侦查';
    }
    if (this.phase === 'Reasoning') {
      return '推理';
    }
    if (this.phase === 'Verdict') {
      return '判断';
    }
    return '结局';
  }

  build() {
    Column() {
      Row() {
        Text('第 ' + (this.phaseName()) + ' 段')
          .fontSize(12)
          .fontColor('#8B9099')
        Blank()
        Text(this.progress + '%')
          .fontSize(12)
          .fontColor('#C8A96A')
      }
      .width('100%')

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(4)
          .backgroundColor('#232830')
          .borderRadius(2)
        Row()
          .width(this.progress + '%')
          .height(4)
          .backgroundColor('#C8A96A')
          .borderRadius(2)
      }
      .width('100%')
      .margin({ top: 6 })
    }
    .width('100%')
  }
}
