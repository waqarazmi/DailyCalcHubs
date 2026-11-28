$lines = Get-Content -Encoding UTF8 'C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\.system_generated\logs\transcript_full.jsonl'
$lastUser = ($lines | ConvertFrom-Json | Where-Object { $_.type -eq 'USER_INPUT' })[-1]
$lastUser.content | Out-File -Encoding UTF8 'scratch/full_user_prompt.txt'
Write-Output "Extracted full prompt. Length: $($lastUser.content.Length)"
