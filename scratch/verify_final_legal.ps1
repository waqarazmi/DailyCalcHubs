$urls = @{
    "en_privacy" = "https://dailycalchubs.com/privacy-policy/"
    "ar_privacy" = "https://dailycalchubs.com/ar/privacy-policy/"
    "en_disclaimer" = "https://dailycalchubs.com/disclaimer/"
    "ar_disclaimer" = "https://dailycalchubs.com/ar/disclaimer/"
}

Write-Host "Polling Cloudflare Pages deployment for DailyCalcHubs legal disclosure refinements..."

$maxAttempts = 30
$attempt = 0
$deployed = $false

while ($attempt -lt $maxAttempts -and -not $deployed) {
    $attempt++
    Write-Host "Attempt $attempt of $maxAttempts..."
    
    try {
        $cacheBuster = "?cb=" + (Get-Random)
        $en_priv = (Invoke-WebRequest -Uri ($urls["en_privacy"] + $cacheBuster) -UseBasicParsing).Content
        $ar_priv = (Invoke-WebRequest -Uri ($urls["ar_privacy"] + $cacheBuster) -UseBasicParsing).Content
        $en_disc = (Invoke-WebRequest -Uri ($urls["en_disclaimer"] + $cacheBuster) -UseBasicParsing).Content
        $ar_disc = (Invoke-WebRequest -Uri ($urls["ar_disclaimer"] + $cacheBuster) -UseBasicParsing).Content
        
        $cuelinksLinkPattern = 'href="https://www\.cuelinks\.com/privacy"\s+target="_blank"\s+rel="noopener noreferrer">Cuelinks</a>'
        
        $enPrivOk = ($en_priv -match "No Additional Fee:") -and 
                    ($en_priv -match $cuelinksLinkPattern) -and 
                    (-not ($en_priv -match "Zero Surcharge"))
                    
        $arPrivOk = ($ar_priv -match "انعدام الرسوم الإضافية:") -and 
                    ($ar_priv -match $cuelinksLinkPattern) -and 
                    (-not ($ar_priv -match "العمولة دون تكلفة إضافية"))
                    
        $enDiscOk = ($en_disc -match "No Additional Fee:") -and 
                    (-not ($en_disc -match "No Surcharges")) -and 
                    (-not ($en_disc -match "href=.*cuelinks"))
                    
        $arDiscOk = ($ar_disc -match "انعدام الرسوم الإضافية:") -and 
                    (-not ($ar_disc -match "انعدام التكلفة الإضافية")) -and 
                    (-not ($ar_disc -match "href=.*cuelinks"))
                    
        Write-Host "Status -> EN Priv: $enPrivOk, AR Priv: $arPrivOk, EN Disc: $enDiscOk, AR Disc: $arDiscOk"
        
        if ($enPrivOk -and $arPrivOk -and $enDiscOk -and $arDiscOk) {
            $deployed = $true
            Write-Host "SUCCESS: Cloudflare deployment is LIVE across all 4 legal pages!"
            break
        }
    }
    catch {
        Write-Host "Error during fetch: $_"
    }
    
    Start-Sleep -Seconds 5
}

if (-not $deployed) {
    Write-Host "Failed to verify deployment within timeout."
    exit 1
}
