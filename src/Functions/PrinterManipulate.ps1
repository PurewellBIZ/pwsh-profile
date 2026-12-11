function Print-InkLines {
  [CmdletBinding()]
  param()

  $document = New-Object System.Drawing.Printing.PrintDocument
  try {
    if (-not $document.PrinterSettings.IsValid) {
      throw "기본 프린터를 찾을 수 없습니다."
    }
    if (-not $document.PrinterSettings.SupportsColor) {
      throw "기본 프린터가 컬러 출력을 지원하지 않습니다: $($document.PrinterSettings.PrinterName)"
    }

    $document.DocumentName = 'CMYK ink lines'
    $document.DefaultPageSettings.Color = $true
    $document.add_PrintPage({
        param($sender, $page)

        $brushes = @(
          [System.Drawing.Brushes]::Cyan
          [System.Drawing.Brushes]::Magenta
          [System.Drawing.Brushes]::Yellow
          [System.Drawing.Brushes]::Black
        )
        for ($i = 0; $i -lt $brushes.Count; $i++) {
          $page.Graphics.FillRectangle($brushes[$i], 100, (100 + 10 * $i), 100, 3)
        }
      })
    $document.Print()
  }
  finally {
    $document.Dispose()
  }
}
