# 動手 AI · 香港學生課堂實驗

面向香港零基礎學生的 AI 動手實驗指南網站。建議組合：

1. **Teachable Machine** — 圖片分類（資料與泛化）
2. **Transformer Explainer** — LLM 生成（分詞、機率、採樣）
3. **Dify Cloud** — 課程問答助手（RAG，可作下一堂 lab）

## 本機預覽

```bash
# 任選一種靜態伺服器
python3 -m http.server 8080
# 或
npx --yes serve -l 8080
```

瀏覽 http://localhost:8080

## 啟用 GitHub Pages

1. 打開倉庫 **Settings → Pages**
2. Source 選 **Deploy from a branch**
3. Branch 選 `main`（或合併本 PR 後的預設分支），資料夾選 `/ (root)`
4. 儲存後約一分鐘可透過  
   `https://<username>.github.io/<repo>/` 存取

本站為純靜態頁面（`index.html` + `css/` + `js/`），無需建置步驟。

## 授權

教學內容整理自公開工具官方說明與課堂建議；各工具商標與產品歸原作者所有。
