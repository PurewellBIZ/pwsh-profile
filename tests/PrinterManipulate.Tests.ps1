$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\src\Functions\PrinterManipulate.ps1"

$script:document = [System.Drawing.Printing.PrintDocument]::new()
$script:preview = [System.Drawing.Printing.PreviewPrintController]::new()
$script:document.PrintController = $script:preview

function New-Object {
  param([string]$TypeName)
  if ($TypeName -ne 'System.Drawing.Printing.PrintDocument') {
    throw "예상하지 못한 형식: $TypeName"
  }
  $script:document
}

if (-not $script:document.PrinterSettings.IsValid -or -not $script:document.PrinterSettings.SupportsColor) {
  throw '미리보기 테스트에는 컬러 기본 프린터가 필요합니다.'
}

Print-InkLines
$pages = $script:preview.GetPreviewPageInfo()
if ($pages.Count -ne 1 -or -not $script:document.DefaultPageSettings.Color) {
  throw '컬러 미리보기 한 장을 생성하지 못했습니다.'
}

$bitmap = [System.Drawing.Bitmap]::new($pages[0].PhysicalSize.Width, $pages[0].PhysicalSize.Height)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
try {
  $graphics.DrawImage($pages[0].Image, 0, 0, $bitmap.Width, $bitmap.Height)
  $expected = @(
    [System.Drawing.Color]::Cyan
    [System.Drawing.Color]::Magenta
    [System.Drawing.Color]::Yellow
    [System.Drawing.Color]::Black
  )
  for ($i = 0; $i -lt $expected.Count; $i++) {
    if ($bitmap.GetPixel(150, (101 + 10 * $i)).ToArgb() -ne $expected[$i].ToArgb()) {
      throw "줄무늬 색상이 올바르지 않습니다: $i"
    }
  }
}
finally {
  $graphics.Dispose()
  $bitmap.Dispose()
  foreach ($page in $pages) {
    $page.Image.Dispose()
  }
}

$script:document = [System.Drawing.Printing.PrintDocument]::new()
$script:document.PrinterSettings.PrinterName = '__missing_printer__'
$failed = $false
try {
  Print-InkLines
}
catch {
  if ($_.Exception.Message -notmatch '기본 프린터를 찾을 수 없습니다') {
    throw
  }
  $failed = $true
}
if (-not $failed) {
  throw '프린터가 없을 때 오류가 발생하지 않았습니다.'
}

Write-Host '프린터 미리보기 테스트 통과'
