# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-25

### Added

- `SmartRefreshLayout`: fixed-content pull-to-refresh container ported from
  Android SmartRefreshLayout. Content never moves during refresh; custom
  header/footer builders; programmatic controller (finishRefresh,
  finishLoadMore, autoRefresh, autoLoadMore, setNoMoreData, resetNoMoreData,
  setEnableRefresh, setEnableLoadMore); parameterized drag rate / trigger
  rate / max drag / damping.
- `RecyclerView`: list/grid/staggered waterfall container ported from
  androidx RecyclerView patterns. Adapter with granular notify operations
  (notifyDataSetChanged, notifyItemChanged/Inserted/Removed and ranges),
  plain-array mode, itemDecoration, header/footer/empty slots, item click
  and long click callbacks, optional built-in refresh kernel
  (enableRefresh / enableLoadMore).
- Classic default header and footer views with Chinese status texts.
- Axis-lock gesture core: vertical pull only starts at scroll edges,
  horizontal and diagonal gestures pass through to native scrolling
  (Tabs/Swiper safe), zero gesture interception.
