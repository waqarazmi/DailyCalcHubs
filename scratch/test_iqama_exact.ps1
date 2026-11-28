$filePath = "saudi-iqama-calculator/index.html"
$content = [System.IO.File]::ReadAllText($filePath)

# Check line ending at line 188
$targetStyle = "    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);"
$replStyle = @"
    /* Breadcrumbs */
    .breadcrumbs-bar { background: #fff; border-bottom: 1px solid var(--border-light); padding: 12px 0; font-size: 13px; }
    .breadcrumbs-bar a { color: var(--text-muted); text-decoration: none; }
    .breadcrumbs-bar a:hover { color: var(--orange-saudi); }
    .breadcrumbs-bar span { color: #94a3b8; margin: 0 8px; }
    .breadcrumbs-bar .current-crumb { color: var(--navy-dark); font-weight: 600; }

    /* Hero */
    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);
"@

$targetHtml = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero -->`r`n  <section class=""hub-hero"">"
$replHtml = @"
        </a>
      </div>
    </div>
  </div>

  <!-- Breadcrumbs -->
  <div class="breadcrumbs-bar">
    <div class="container">
      <a href="/">Home</a>
      <span>/</span>
      <span class="current-crumb">Saudi Iqama Calculator</span>
    </div>
  </div>

  <!-- Hero -->
  <section class="hub-hero">
"@

Write-Output ("Contains style target: " + $content.Contains($targetStyle))
Write-Output ("Contains html target: " + $content.Contains($targetHtml))
