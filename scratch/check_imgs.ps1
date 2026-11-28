Add-Type -AssemblyName System.Drawing
$imgLight = [System.Drawing.Image]::FromFile("C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\audit_iqama_badge_light.png")
Write-Output ("Light screenshot size: " + $imgLight.Width + "x" + $imgLight.Height)
$imgLight.Dispose()

$imgDark = [System.Drawing.Image]::FromFile("C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\audit_iqama_badge_dark.png")
Write-Output ("Dark screenshot size: " + $imgDark.Width + "x" + $imgDark.Height)
$imgDark.Dispose()
