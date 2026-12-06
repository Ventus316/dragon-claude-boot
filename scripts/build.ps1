[CmdletBinding()]
param()
# 用 Windows 內建的 .NET Framework 4.x 編譯器把啟動器編成 DragonClaudeBoot.exe，放在倉庫根目錄（和 launcher.json、media 同一層）。
$ErrorActionPreference = 'Stop'
$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$frameworkRoot = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319'
$compiler = Join-Path $frameworkRoot 'csc.exe'
if (!(Test-Path -LiteralPath $compiler -PathType Leaf)) { throw '找不到 .NET Framework 4.x x64 編譯器（Windows 10/11 內建）。' }
$references = @('System.dll','System.Core.dll','System.Xaml.dll','System.Web.Extensions.dll','System.Drawing.dll','System.Windows.Forms.dll')
foreach ($name in @('WindowsBase.dll','PresentationCore.dll','PresentationFramework.dll')) { $references += Join-Path $frameworkRoot ('WPF/' + $name) }
$out = Join-Path $repoRoot 'DragonClaudeBoot.exe'
$argsList = @('/nologo','/target:winexe','/platform:x64','/optimize+','/codepage:65001',
  ('/win32manifest:' + (Join-Path $repoRoot 'src/app.manifest')),('/out:' + $out))
foreach ($reference in $references) { $argsList += '/reference:' + $reference }
$argsList += Join-Path $repoRoot 'src/DragonClaudeBoot.cs'
& $compiler @argsList
if ($LASTEXITCODE -ne 0) { throw '編譯失敗。' }
& $out --self-test | Out-Null
$selfTest = Join-Path $repoRoot 'qa/self-test.json'
if (!(Test-Path -LiteralPath $selfTest)) { throw ('自我測試失敗，請看 ' + (Join-Path $repoRoot 'self-test-error.txt')) }
Write-Output ('Built: ' + $out)
Write-Output ('Self-test: ' + (Get-Content -LiteralPath $selfTest -Raw))
