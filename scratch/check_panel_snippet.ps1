$raw = [System.IO.File]::ReadAllBytes('about/index.html')
$text = [System.Text.Encoding]::UTF8.GetString($raw)
$oldPanelSnippet = '<div class="mega-panel-title">Company</div>' + "`n" + '                  <p class="mega-panel-desc">Company information and legal policies</p>' + "`n" + '                </div>' + "`n" + '              </div>' + "`n" + '              <a href="/about/" class="mega-panel-hub-btn">' + "`n" + '                <span>About DailyCalcHubs</span>'
Write-Output ("Contains panel snippet: {0}" -f $text.Contains($oldPanelSnippet))
