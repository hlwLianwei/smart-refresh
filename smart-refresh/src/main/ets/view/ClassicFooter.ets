import { SmartRefreshState } from '../core/SmartRefreshState';

/**
 * Classic style load-more footer, SmartRefreshLayout ClassicsFooter flavor.
 * - Pulling up: "Pull up to load more"
 * - Loading: spinner + "Loading…"
 * - No more data: "No more data" (driven by controller.setNoMoreData)
 */
@Component
export struct ClassicFooter {
  @Prop state: SmartRefreshState = SmartRefreshState.None;
  @Prop noMoreData: boolean = false;
  @Prop pullingText: string = '';
  @Prop loadingText: string = '';
  @Prop noMoreText: string = '';
  @Prop finishText: string = '';
  @Prop indicatorColor: string = '#888888';
  @Prop textColor: string = '#666666';

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Row() {
        if (this.isLoading() && !this.noMoreData) {
          LoadingProgress()
            .width(22)
            .height(22)
            .color(this.indicatorColor)
        }
        Text(this.statusText())
          .fontSize(13)
          .fontColor(this.textColor)
          .margin({ left: this.isLoading() && !this.noMoreData ? 8 : 0 })
      }
    }
    .width('100%')
    .height('100%')
  }

  private isLoading(): boolean {
    return this.state === SmartRefreshState.Loading
      || this.state === SmartRefreshState.PullUpReleasing;
  }

  private statusText(): string {
    if (this.noMoreData) {
      return this.noMoreText !== '' ? this.noMoreText : '— 没有更多了 —';
    }
    if (this.state === SmartRefreshState.Loading) {
      return this.loadingText !== '' ? this.loadingText : '正在加载…';
    }
    if (this.state === SmartRefreshState.PullUpReleasing) {
      return this.finishText !== '' ? this.finishText : '释放立即加载';
    }
    if (this.state === SmartRefreshState.LoadFinish) {
      return this.finishText !== '' ? this.finishText : '加载完成';
    }
    return this.pullingText !== '' ? this.pullingText : '上拉加载更多';
  }
}
