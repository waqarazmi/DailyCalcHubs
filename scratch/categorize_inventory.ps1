$repoData = Get-Content "scratch/repo_html_inventory.json" -Raw -Encoding UTF8 | ConvertFrom-Json | Where-Object { $_.RelPath -ne "404.html" }

$enHubs = @()
$enChildren = @()
$enInstitutional = @()
$arHubs = @()
$arChildren = @()
$arInstitutional = @()

foreach ($p in $repoData) {
    $path = $p.RelPath
    $isAr = $path.StartsWith("ar/")
    
    if (-not $isAr) {
        if ($path -eq "index.html") {
            $enInstitutional += $p
        } elseif ($path -in @("about/index.html", "contact/index.html", "privacy-policy/index.html", "terms/index.html")) {
            $enInstitutional += $p
        } else {
            $parts = $path.Split('/')
            if ($parts.Count -eq 2) {
                # Hub: e.g. saudi-salary-calculator/index.html
                $enHubs += $p
            } elseif ($parts.Count -gt 2) {
                # Child: e.g. saudi-salary-calculator/eosb/index.html
                $enChildren += $p
            }
        }
    } else {
        $arPath = $path.Substring(3) # remove "ar/"
        if ($arPath -eq "index.html") {
            $arInstitutional += $p
        } elseif ($arPath -in @("about/index.html", "contact/index.html", "privacy-policy/index.html", "terms/index.html")) {
            $arInstitutional += $p
        } else {
            $parts = $arPath.Split('/')
            if ($parts.Count -eq 2) {
                $arHubs += $p
            } elseif ($parts.Count -gt 2) {
                $arChildren += $p
            }
        }
    }
}

Write-Output "EN Category Hubs: $($enHubs.Count)"
Write-Output "EN Child Calculators: $($enChildren.Count)"
Write-Output "EN Institutional / Home: $($enInstitutional.Count)"
Write-Output "Total EN Canonical Pages: $($enHubs.Count + $enChildren.Count + $enInstitutional.Count)"

Write-Output "`nAR Category Hubs: $($arHubs.Count)"
Write-Output "AR Child Calculators: $($arChildren.Count)"
Write-Output "AR Institutional / Home: $($arInstitutional.Count)"
Write-Output "Total AR Canonical Pages: $($arHubs.Count + $arChildren.Count + $arInstitutional.Count)"
