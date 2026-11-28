$filePath = "saudi-iqama-calculator/index.html"
$content = [System.IO.File]::ReadAllText($filePath)

$targetStyle = "    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);"
$replStyle = "    /* Breadcrumbs */`r`n    .breadcrumbs-bar { background: #fff; border-bottom: 1px solid var(--border-light); padding: 12px 0; font-size: 13px; }`r`n    .breadcrumbs-bar a { color: var(--text-muted); text-decoration: none; }`r`n    .breadcrumbs-bar a:hover { color: var(--orange-saudi); }`r`n    .breadcrumbs-bar span { color: #94a3b8; margin: 0 8px; }`r`n    .breadcrumbs-bar .current-crumb { color: var(--navy-dark); font-weight: 600; }`r`n`r`n    /* Hero */`r`n    .hub-hero { background: linear-gradient(180deg, #ffffff 0%, #f8fafc 100%);"

$targetHtml = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero -->`r`n  <section class=""hub-hero"">"
$replHtml = "        </a>`r`n      </div>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Breadcrumbs -->`r`n  <div class=""breadcrumbs-bar"">`r`n    <div class=""container"">`r`n      <a href=""/"">Home</a>`r`n      <span>/</span>`r`n      <span class=""current-crumb"">Saudi Iqama Calculator</span>`r`n    </div>`r`n  </div>`r`n`r`n  <!-- Hero -->`r`n  <section class=""hub-hero"">"

$content = $content.Replace($targetStyle, $replStyle)
$content = $content.Replace($targetHtml, $replHtml)

$utf8WithBom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText($filePath, $content, $utf8WithBom)
Write-Output "Applied to saudi-iqama-calculator/index.html"
