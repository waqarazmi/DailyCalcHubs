# Test breadcrumbs-bar rendering on saudi-iqama-calculator/index.html
$content = Get-Content "saudi-iqama-calculator/index.html" -Raw

$bcBlock = @"
  <!-- Breadcrumbs -->
  <div class="breadcrumbs-bar">
    <div class="container">
      <a href="/">Home</a>
      <span>/</span>
      <span class="current-crumb">Saudi Iqama Calculator</span>
    </div>
  </div>
"@

$target = "  </div>`r`n`r`n  <!-- Hero -->"
if (-not ($content -match [regex]::Escape($target))) {
    $target = "  </div>`n`n  <!-- Hero -->"
}

$replacement = "  </div>`r`n`r`n" + $bcBlock + "`r`n`r`n  <!-- Hero -->"
$testHtml = $content.Replace($target, $replacement)
[System.IO.File]::WriteAllText("scratch/test_iqama.html", $testHtml, [System.Text.Encoding]::UTF8)

Write-Output "Test HTML written to scratch/test_iqama.html"
