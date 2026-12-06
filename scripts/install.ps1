[CmdletBinding()]
param([switch]$Uninstall)
# 在開始功能表建立「Claude（白龍開屏）」捷徑。
# 捷徑設成和 Claude App 相同的 AppUserModelID，釘到工作列後，開屏與 Claude 視窗只會顯示一個圖示。
# 圖示直接引用本機已安裝的 Claude.exe（本倉庫不附 Claude 圖示檔）。
$ErrorActionPreference = 'Stop'
$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$exePath = Join-Path $repoRoot 'DragonClaudeBoot.exe'
$programs = [Environment]::GetFolderPath('Programs')
$shortcutPath = Join-Path $programs ('Claude' + [char]0xFF08 + '白龍開屏' + [char]0xFF09 + '.lnk')

if ($Uninstall) {
    if (Test-Path -LiteralPath $shortcutPath) { Remove-Item -LiteralPath $shortcutPath; Write-Output "已移除：$shortcutPath" }
    else { Write-Output '沒有找到捷徑。' }
    Write-Output '若已釘到工作列，請在工作列圖示上按右鍵「從工作列取消釘選」。'
    return
}
if (!(Test-Path -LiteralPath $exePath -PathType Leaf)) { throw '找不到 DragonClaudeBoot.exe，請先執行 scripts\build.ps1 或使用 Release 壓縮檔。' }
$pkg = Get-AppxPackage -Name 'AnthropicPBC.Claude' -ErrorAction SilentlyContinue | Select-Object -First 1
if (!$pkg) { throw '這台電腦沒有安裝 Claude 桌面版（Microsoft Store／官方安裝程式的 MSIX 版）。' }
$appId = 'AnthropicPBC.Claude_' + $pkg.PublisherId + '!Claude'

# 工作列讀不到 WindowsApps 裡的圖示，所以從本機 Claude 安裝包的 PNG 組一個 .ico 放在本資料夾（不隨倉庫散佈）。
function New-LocalIcon([string]$assets, [string]$out) {
    $sizes = 16,24,32,48,256; $imgs = @()
    foreach ($s in $sizes) {
        $p = Join-Path $assets "Square44x44Logo.targetsize-${s}_altform-unplated.png"
        if (!(Test-Path -LiteralPath $p)) { $p = Join-Path $assets "Square44x44Logo.targetsize-$s.png" }
        if (Test-Path -LiteralPath $p) { $imgs += ,@($s, [IO.File]::ReadAllBytes($p)) }
    }
    if ($imgs.Count -eq 0) { return $false }
    $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter $ms
    $bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$imgs.Count)
    $offset = 6 + 16 * $imgs.Count
    foreach ($i in $imgs) {
        $d = if ($i[0] -ge 256) { 0 } else { $i[0] }
        $bw.Write([byte]$d); $bw.Write([byte]$d); $bw.Write([byte]0); $bw.Write([byte]0)
        $bw.Write([uint16]1); $bw.Write([uint16]32); $bw.Write([uint32]$i[1].Length); $bw.Write([uint32]$offset)
        $offset += $i[1].Length
    }
    foreach ($i in $imgs) { $bw.Write([byte[]]$i[1]) }
    $bw.Flush(); [IO.File]::WriteAllBytes($out, $ms.ToArray()); return $true
}
$iconPath = Join-Path $repoRoot 'claude-local.ico'
$hasIcon = New-LocalIcon (Join-Path $pkg.InstallLocation 'Assets') $iconPath

# 讓 launcher.json 指向這台電腦的 Claude（PublisherId 通常相同，這裡保險起見重寫）。
$cfgPath = Join-Path $repoRoot 'launcher.json'
$cfg = [IO.File]::ReadAllText($cfgPath, [Text.Encoding]::UTF8)
$cfg = [regex]::Replace($cfg, '"AppLaunch":\s*"[^"]*"', '"AppLaunch": "shell:AppsFolder\\' + $appId + '"')
[IO.File]::WriteAllText($cfgPath, $cfg, (New-Object Text.UTF8Encoding $false))

$shell = New-Object -ComObject WScript.Shell
$link = $shell.CreateShortcut($shortcutPath)
$link.TargetPath = $exePath; $link.WorkingDirectory = $repoRoot
$link.IconLocation = if ($hasIcon) { $iconPath + ',0' } else { $exePath + ',0' }
$link.Description = '播放白龍開屏動畫後開啟 Claude（非官方）'
$link.Save()

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
public static class DcbAumid {
  [StructLayout(LayoutKind.Sequential, Pack=4)] public struct PROPERTYKEY { public Guid fmtid; public uint pid; }
  [StructLayout(LayoutKind.Explicit)] public struct PROPVARIANT { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr p; }
  [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IPropertyStore {
    [PreserveSig] int GetCount(out uint c); [PreserveSig] int GetAt(uint i, out PROPERTYKEY k);
    [PreserveSig] int GetValue(ref PROPERTYKEY k, out PROPVARIANT v);
    [PreserveSig] int SetValue(ref PROPERTYKEY k, ref PROPVARIANT v); [PreserveSig] int Commit();
  }
  [ComImport, Guid("00021401-0000-0000-C000-000000000046")] class ShellLink {}
  static PROPERTYKEY Key() { var k = new PROPERTYKEY(); k.fmtid = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3"); k.pid = 5; return k; }
  // 先讀再寫；id 為 null 時只讀。回傳寫入前的值。
  public static string Run(string path, string id) {
    object link = new ShellLink(); var pf = (IPersistFile)link; pf.Load(path, 2);
    var ps = (IPropertyStore)link; var k = Key();
    PROPVARIANT cur; ps.GetValue(ref k, out cur);
    string before = cur.vt == 31 ? Marshal.PtrToStringUni(cur.p) : "";
    if (!string.IsNullOrEmpty(id)) {
      var v = new PROPVARIANT(); v.vt = 31; v.p = Marshal.StringToCoTaskMemUni(id);
      try {
        int hr = ps.SetValue(ref k, ref v); if (hr < 0) throw new Exception("SetValue 0x" + hr.ToString("X"));
        hr = ps.Commit(); if (hr < 0) throw new Exception("Commit 0x" + hr.ToString("X"));
        pf.Save(path, true);
      } finally { Marshal.FreeCoTaskMem(v.p); }
    }
    Marshal.ReleaseComObject(link);
    return before;
  }
}
'@
# 先放掉 WScript 捷徑物件，避免它還拿著檔案
[void][Runtime.InteropServices.Marshal]::ReleaseComObject($link); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($shell)
[GC]::Collect(); [GC]::WaitForPendingFinalizers()
[void][DcbAumid]::Run($shortcutPath, $appId)
if ([DcbAumid]::Run($shortcutPath, $null) -ne $appId) { throw '捷徑的 AppUserModelID 寫入失敗。' }
Write-Output "已建立：$shortcutPath"
Write-Output '接著：開始功能表搜尋「Claude（白龍開屏）」→ 右鍵「釘選到工作列」（並把原本的 Claude 取消釘選）。'
