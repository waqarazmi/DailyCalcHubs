function Get-Luminance($r, $g, $b) {
    $r = $r / 255.0; $g = $g / 255.0; $b = $b / 255.0;
    $r = if ($r -le 0.03928) { $r / 12.92 } else { [Math]::Pow(($r + 0.055) / 1.055, 2.4) }
    $g = if ($g -le 0.03928) { $g / 12.92 } else { [Math]::Pow(($g + 0.055) / 1.055, 2.4) }
    $b = if ($b -le 0.03928) { $b / 12.92 } else { [Math]::Pow(($b + 0.055) / 1.055, 2.4) }
    return 0.2126 * $r + 0.7152 * $g + 0.0722 * $b
}

function Get-ContrastRatio($c1, $c2) {
    $l1 = Get-Luminance $c1[0] $c1[1] $c1[2]
    $l2 = Get-Luminance $c2[0] $c2[1] $c2[2]
    $lighter = [Math]::Max($l1, $l2)
    $darker = [Math]::Min($l1, $l2)
    return ($lighter + 0.05) / ($darker + 0.05)
}

# 1. Text #c2410c on background #fff7ed
$text = @(194, 65, 12)
$bg = @(255, 247, 237)
$cardBg = @(255, 255, 255)
$ratio1 = Get-ContrastRatio $text $bg
Write-Output ("Contrast of text #c2410c on badge bg #fff7ed: " + [Math]::Round($ratio1, 2) + ":1")

# 2. Text #c2410c on card bg #ffffff
$ratio2 = Get-ContrastRatio $text $cardBg
Write-Output ("Contrast of text #c2410c on card bg #ffffff: " + [Math]::Round($ratio2, 2) + ":1")

# 3. Badge bg #fff7ed on card bg #ffffff
$ratio3 = Get-ContrastRatio $bg $cardBg
Write-Output ("Contrast of badge bg #fff7ed on card bg #ffffff: " + [Math]::Round($ratio3, 2) + ":1")

# 4. Night mode text #c2410c on badge bg #fff7ed
Write-Output ("Night mode: badge bg remains #fff7ed with text #c2410c on dark card #131b2e")
$darkCard = @(19, 27, 46)
$ratioDarkCard = Get-ContrastRatio $bg $darkCard
Write-Output ("Contrast of badge bg #fff7ed on dark card #131b2e: " + [Math]::Round($ratioDarkCard, 2) + ":1")
