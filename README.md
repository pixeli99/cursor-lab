# 论文速读

把 Notion「研究工作台 / AI Research Daily」里的条目做成可交互阅读的应用。

## iPhone Duo

原生 iOS 工程在 `PaperReader/`。合上时用外屏单栏阅读，打开后左边是目录、右边是正文。

```bash
cd PaperReader
xcodegen generate
xcodebuild -project PaperReader.xcodeproj -scheme PaperReader -destination 'platform=iOS Simulator,name=iPhone Duo,OS=27.1' build
```

iPhone Duo 模拟器需要 iOS 27.1 运行时。这是模拟器里的原生应用，没有签名安装包，不能直接装到手机上。

## 网页版

- 今日：最近一次收录
- 文库：搜索、按主题筛选，含「循环」快捷筛选
- 阅读：中文、英文、中英对照，点句子标注，写笔记，打开 arXiv / PDF / 原文
- 收藏与稍后读存在本机

数据快照在 `data/papers.json`，导出日期 2026-12-20，共 510 条。

本地打开：

```bash
python3 -m http.server 8000 --bind 127.0.0.1
```
