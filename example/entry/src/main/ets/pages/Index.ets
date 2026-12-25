import { router } from '@kit.ArkUI';

@Entry
@Component
struct Index {
  @State demoList: Array<[string, string]> = [
    ['场景A', 'SmartRefreshLayout + Scroll 内容块（仿个人中心页）'],
    ['场景B', 'RecyclerView 内建刷新 + 上拉加载（列表页）'],
    ['场景C', 'SmartRefreshLayout 套 RecyclerView（混用查询页）'],
    ['压力测试', 'Tabs 内横滑 + 下拉（冲突专项）']
  ];

  build() {
    Column() {
      Text('@lenway/smart-refresh')
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 24, bottom: 4 })
      Text('三场景示例')
        .fontSize(13)
        .fontColor('#999999')
        .margin({ bottom: 16 })

      ForEach(this.demoList, (demo: [string, string], index: number) => {
        Row() {
          Text(demo[0])
            .fontSize(15)
            .fontColor('#1A1A1A')
            .width(72)
          Text(demo[1])
            .fontSize(13)
            .fontColor('#666666')
            .layoutWeight(1)
          Text('›')
            .fontSize(16)
            .fontColor('#CCCCCC')
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 15, bottom: 15 })
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .margin({ left: 12, right: 12, bottom: 8 })
        .onClick(() => {
          if (index === 0) {
            router.pushUrl({ url: 'pages/ScenarioA' });
          } else if (index === 1) {
            router.pushUrl({ url: 'pages/ScenarioB' });
          } else if (index === 2) {
            router.pushUrl({ url: 'pages/ScenarioC' });
          } else {
            router.pushUrl({ url: 'pages/ScenarioTabs' });
          }
        })
      }, (demo: [string, string]) => demo[0])
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
