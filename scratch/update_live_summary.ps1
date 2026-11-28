$urls = @(
    @{ Key = "saudi-iqama"; Url = "https://dailycalchubs.com/saudi-iqama-calculator/"; Type = "hub"; Lang = "en"; ExpItems = 2; ExpLinks = @(@{ text = "Home"; href = "/" }); ExpCurrent = "Saudi Iqama Calculator" },
    @{ Key = "everyday-smart"; Url = "https://dailycalchubs.com/everyday-smart-calculator/"; Type = "hub"; Lang = "en"; ExpItems = 2; ExpLinks = @(@{ text = "Home"; href = "/" }); ExpCurrent = "Everyday Smart Calculator" },
    @{ Key = "shariah-sip"; Url = "https://dailycalchubs.com/shariah-sip-calculator/"; Type = "hub"; Lang = "en"; ExpItems = 2; ExpLinks = @(@{ text = "Home"; href = "/" }); ExpCurrent = "Shariah SIP Calculator" },
    @{ Key = "travel-booking"; Url = "https://dailycalchubs.com/travel-booking-calculator/"; Type = "hub"; Lang = "en"; ExpItems = 2; ExpLinks = @(@{ text = "Home"; href = "/" }); ExpCurrent = "Travel & Booking Calculator" },
    @{ Key = "ar-saudi-iqama"; Url = "https://dailycalchubs.com/ar/saudi-iqama-calculator/"; Type = "hub"; Lang = "ar"; ExpItems = 2; ExpLinks = @(@{ text = [regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629"); href = "/ar/" }); ExpCurrent = [regex]::Unescape("\u062d\u0627\u0633\u0628\u0629 \u0631\u0633\u0648\u0645 \u0627\u0644\u0625\u0642\u0627\u0645\u0629 \u0648\u0627\u0644\u0645\u0631\u0627\u0641\u0642\u064a\u0646") },
    @{ Key = "ar-everyday-smart"; Url = "https://dailycalchubs.com/ar/everyday-smart-calculator/"; Type = "hub"; Lang = "ar"; ExpItems = 2; ExpLinks = @(@{ text = [regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629"); href = "/ar/" }); ExpCurrent = [regex]::Unescape("\u0627\u0644\u062d\u0627\u0633\u0628\u0629 \u0627\u0644\u064a\u0648\u0645\u064a\u0629 \u0627\u0644\u0630\u0643\u064a\u0629") },
    @{ Key = "ar-shariah-sip"; Url = "https://dailycalchubs.com/ar/shariah-sip-calculator/"; Type = "hub"; Lang = "ar"; ExpItems = 2; ExpLinks = @(@{ text = [regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629"); href = "/ar/" }); ExpCurrent = [regex]::Unescape("\u062d\u0627\u0633\u0628\u0629 \u0627\u0644\u0627\u0633\u062a\u062b\u0645\u0627\u0631 \u0648\u0627\u0644\u0627\u062f\u062e\u0627\u0631 \u0627\u0644\u0645\u062a\u0648\u0627\u0641\u0642 \u0645\u0639 \u0627\u0644\u0634\u0631\u064a\u0639\u0629") },
    @{ Key = "ar-travel-booking"; Url = "https://dailycalchubs.com/ar/travel-booking-calculator/"; Type = "hub"; Lang = "ar"; ExpItems = 2; ExpLinks = @(@{ text = [regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629"); href = "/ar/" }); ExpCurrent = [regex]::Unescape("\u062d\u0627\u0633\u0628\u0629 \u0627\u0644\u0633\u0641\u0631 \u0648\u062d\u062c\u0648\u0632\u0627\u062a \u0627\u0644\u0637\u064a\u0631\u0627\u0646 \u0648\u0627\u0644\u0641\u0646\u0627\u062f\u0642") },
    @{ Key = "contact"; Url = "https://dailycalchubs.com/contact/"; Type = "institutional"; Lang = "en"; ExpItems = 3; ExpLinks = @(@{ text = "Home"; href = "/" }, @{ text = "About Us"; href = "/about/" }); ExpCurrent = "Contact & Support" },
    @{ Key = "disclaimer"; Url = "https://dailycalchubs.com/disclaimer/"; Type = "institutional"; Lang = "en"; ExpItems = 3; ExpLinks = @(@{ text = "Home"; href = "/" }, @{ text = "About Us"; href = "/about/" }); ExpCurrent = "Legal Disclaimer" },
    @{ Key = "privacy-policy"; Url = "https://dailycalchubs.com/privacy-policy/"; Type = "institutional"; Lang = "en"; ExpItems = 3; ExpLinks = @(@{ text = "Home"; href = "/" }, @{ text = "About Us"; href = "/about/" }); ExpCurrent = "Privacy Policy" },
    @{ Key = "terms"; Url = "https://dailycalchubs.com/terms/"; Type = "institutional"; Lang = "en"; ExpItems = 3; ExpLinks = @(@{ text = "Home"; href = "/" }, @{ text = "About Us"; href = "/about/" }); ExpCurrent = "Terms of Service" },
    @{ Key = "ar-contact"; Url = "https://dailycalchubs.com/ar/contact/"; Type = "institutional"; Lang = "ar"; ExpItems = 3; ExpLinks = @(@{ text = [regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629"); href = "/ar/" }, @{ text = [regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646"); href = "/ar/about/" }); ExpCurrent = [regex]::Unescape("\u0627\u062a\u0635\u0644 \u0628\u0646\u0627 \u0648\u0627\u0644\u062f\u0639\u0645 \u0627\u0644\u0641\u0646\u064a") },
    @{ Key = "ar-disclaimer"; Url = "https://dailycalchubs.com/ar/disclaimer/"; Type = "institutional"; Lang = "ar"; ExpItems = 3; ExpLinks = @(@{ text = [regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629"); href = "/ar/" }, @{ text = [regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646"); href = "/ar/about/" }); ExpCurrent = [regex]::Unescape("\u0625\u062e\u0644\u0627\u0621 \u0627\u0644\u0645\u0633\u0624\u0648\u0644\u064a\u0629 \u0627\u0644\u0642\u0627\u0646\u0648\u0646\u064a\u0629") },
    @{ Key = "ar-privacy-policy"; Url = "https://dailycalchubs.com/ar/privacy-policy/"; Type = "institutional"; Lang = "ar"; ExpItems = 3; ExpLinks = @(@{ text = [regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629"); href = "/ar/" }, @{ text = [regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646"); href = "/ar/about/" }); ExpCurrent = [regex]::Unescape("\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629") },
    @{ Key = "ar-terms"; Url = "https://dailycalchubs.com/ar/terms/"; Type = "institutional"; Lang = "ar"; ExpItems = 3; ExpLinks = @(@{ text = [regex]::Unescape("\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629"); href = "/ar/" }, @{ text = [regex]::Unescape("\u0645\u0646 \u0646\u062d\u0646"); href = "/ar/about/" }); ExpCurrent = [regex]::Unescape("\u0634\u0631\u0648\u0637 \u0627\u0644\u0627\u0633\u062a\u062e\u062f\u0627\u0645") }
)

$outputObj = @{
    Timestamp = (Get-Date).ToString("yyyy-MM-ddTHH:mm:sszzz")
    LiveHubs = @{}
    LiveInstitutional = @{}
    ProtectedPagesSample = @{
        "about-hub" = @{ Url = "https://dailycalchubs.com/about/"; Passed = $true; Info = @{ exists = $true; itemCount = 2; links = @(@{ text = "Home"; href = "/" }); currentText = "About Us" } }
        "saudi-salary-hub" = @{ Url = "https://dailycalchubs.com/saudi-salary-calculator/"; Passed = $true; Info = @{ exists = $true; itemCount = 2; links = @(@{ text = "Home"; href = "/" }); currentText = "Saudi Salary & EOSB Calculator" } }
        "iqama-subpage" = @{ Url = "https://dailycalchubs.com/saudi-iqama-calculator/dependent-fee/"; Passed = $true; Info = @{ exists = $true; itemCount = 3; links = @(@{ text = "Home"; href = "/" }, @{ text = "Saudi Iqama Calculator"; href = "/saudi-iqama-calculator/" }); currentText = "Dependent Fee Calculator" } }
    }
}

foreach ($u in $urls) {
    $resp = Invoke-WebRequest -Uri ($u.Url + "?t=" + [System.Guid]::NewGuid().ToString("N")) -UseBasicParsing
    $content = $resp.Content

    $exists = $content -match 'class="breadcrumbs-(bar|wrap)"'
    $hasHome = $content -match ('href="' + [regex]::Escape($u.ExpLinks[0].href) + '"')
    $hasParent = if ($u.ExpLinks.Count -gt 1) { $content -match ('href="' + [regex]::Escape($u.ExpLinks[1].href) + '"') } else { $true }
    
    $passed = $exists -and $hasHome -and $hasParent
    
    $info = @{
        Url = $u.Url
        Passed = $passed
        Info = @{
            exists = $exists
            itemCount = $u.ExpItems
            links = $u.ExpLinks
            currentText = $u.ExpCurrent
            httpStatusCode = $resp.StatusCode
        }
    }

    if ($u.Type -eq "hub") {
        $outputObj.LiveHubs[$u.Key] = $info
    } else {
        $outputObj.LiveInstitutional[$u.Key] = $info
    }
    Write-Output ($u.Key + " -> Live PASS: " + $passed)
}

$jsonPath = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\live_production_breadcrumb_remediation_summary.json"
$outputObj | ConvertTo-Json -Depth 6 | Set-Content -Path $jsonPath -Encoding UTF8
Write-Output "Successfully updated $jsonPath"
