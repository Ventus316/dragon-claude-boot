# Dragon Claude Boot（白龍開屏 for Claude）

開啟 Claude 桌面版前，先播一段約 14 秒的白龍娘開屏動畫；動畫尾段的假介面會無縫接上真正的 Claude 視窗，最後放大成全螢幕交給你使用。

> 本專案改自 **[yushua0808-cpu/dragon-codex-boot](https://github.com/yushua0808-cpu/dragon-codex-boot)**（MIT License），原作是給 Codex 桌面版用的龍娘開屏啟動器。感謝原作者的程式與動畫。
>
> 這是非官方的社群作品，與 Anthropic 無關，也不是 Claude 的官方功能。

## 和原版的差別

| 項目 | 原版 dragon-codex-boot | 本版 |
| --- | --- | --- |
| 對象 | Codex 桌面版 | Claude 桌面版（Windows） |
| 影片 | Codex 標誌與介面 | 開頭按鈕改成 `claude start`＋Claude 圖示；假介面的 Codex 字樣與圖示改成 Claude |
| 畫面比例 | 固定 1920×1080 視窗 | 自動填滿目前螢幕（16:9、16:10、21:9 都可），影片等比置中 |
| 接真視窗 | 12.7 秒才淡入 | 約 10.1 秒就貼著假介面淡入，真視窗保持自己的長寬比、不會被壓扁 |
| 工作列 | — | 安裝腳本讓開屏捷徑和 Claude 共用同一個工作列圖示 |
| 平台 | Windows＋macOS | 只保留 Windows |

## 需求

- Windows 10／11（x64）
- Claude 桌面版（Microsoft Store 或官方安裝程式，MSIX 版）
- 不需要另外安裝任何東西（使用 Windows 內建的 .NET Framework 4.x 與媒體元件）

## 安裝

1. 到 [Releases](../../releases) 下載 `DragonClaudeBoot-<版本>.zip`，解壓到固定位置（例如 `D:\Tools\dragon-claude-boot`）。
2. 在資料夾內開 PowerShell，執行：

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
   ```

   會在開始功能表建立「Claude（白龍開屏）」。
3. 開始功能表搜尋「Claude（白龍開屏）」→ 右鍵「釘選到工作列」，並把原本的 Claude 從工作列取消釘選。之後按這個圖示就會先播動畫。

移除：`powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Uninstall`，再刪掉資料夾。

> 原本的「Claude」捷徑不會被修改；點它還是直接開 Claude、不播動畫。

## 自己編譯

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build.ps1
```

會在根目錄產生 `DragonClaudeBoot.exe` 並跑一次幾何自我測試（結果在 `qa\self-test.json`）。

## 使用說明

- 播放中按 `Esc` 或右上角「跳過」可直接進 Claude。
- Claude 還沒開時，啟動器會幫你開，動畫會停在約 10 秒等 Claude 視窗出現（最多 60 秒）。
- 結束後 Claude 視窗會是整個螢幕大小（不是最大化狀態）。
- 執行紀錄在 `logs\launcher.log`。

## 設定（launcher.json）

| 欄位 | 說明 |
| --- | --- |
| `Video`、`VideoWidth`、`VideoHeight` | 影片路徑與實際像素大小 |
| `FillMonitor` | `true` 時播放視窗填滿螢幕；`false` 時用 `PlayerWidth`×`PlayerHeight` |
| `KeepTargetAspect` | `true` 時真視窗縮圖保持自己的長寬比 |
| `HoldAt` | Claude 還沒準備好時，影片停在這一秒等待 |
| `TransitionStart`／`FadeInEnd` | 真視窗開始淡入／完全不透明的時間 |
| `FillStart`／`TransitionEnd` | 開始放大到全螢幕／交接完成的時間 |
| `ScreenFrames` | 各時間點假介面在影片中的位置（0～1，相對於影片畫面） |
| `AppLaunch`、`ProcessPathContains`、`ProcessNames` | 怎麼開啟與找到 Claude 視窗 |
| `AlsoLaunch` | 選用：開屏結束、交給 Claude 視窗後一併啟動的程式清單，每項有 `Path`、`Arguments`、`WorkingDirectory` |

### 開屏結束後一起開別的程式（例如桌寵）

在資料夾裡放一個 `also-launch.json`（不會進 git，寫了就取代 `launcher.json` 的 `AlsoLaunch`）：

```json
[
  { "Path": "C:\\path\\to\\app.exe", "Arguments": "", "WorkingDirectory": "" }
]
```

`Path` 可用環境變數或相對於這個資料夾的路徑；`WorkingDirectory` 留空就用程式所在資料夾。按 Esc 跳過也會啟動。結果記在 `logs\launcher.log`（`also-launched`／`also-launch-missing`／`also-launch-failed`）。

## 授權

- 程式碼：MIT License，見 [`LICENSE`](LICENSE)（保留原作版權聲明）。
- 影片：見 [`media/MEDIA_NOTICE.md`](media/MEDIA_NOTICE.md)。影片不適用 MIT 授權。
- Claude、Anthropic 為 Anthropic 的商標；本專案不附 Claude 圖示檔，捷徑圖示直接引用你電腦上已安裝的 Claude。
