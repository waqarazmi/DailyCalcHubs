$transcriptPath = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\.system_generated\logs\transcript.jsonl"
$fullTranscriptPath = "C:\Users\HP\.gemini\antigravity\brain\a234cba5-0bfd-4354-8dc1-7a77131beb52\.system_generated\logs\transcript_full.jsonl"

$lastStep = $null
$lines = [System.IO.File]::ReadLines($transcriptPath)
foreach ($line in $lines) {
    if ($line.Contains('"type":"USER_INPUT"')) {
        $json = $line | ConvertFrom-Json
        $lastStep = $json.step_index
    }
}
Write-Output "Last step index: $lastStep"

if ($lastStep -ne $null) {
    $fullLines = [System.IO.File]::ReadLines($fullTranscriptPath)
    foreach ($line in $fullLines) {
        if ($line.Contains("""step_index"":$lastStep")) {
            $json = $line | ConvertFrom-Json
            [System.IO.File]::WriteAllText("scratch/current_task_prompt.txt", $json.content, [System.Text.Encoding]::UTF8)
            Write-Output "Saved to scratch/current_task_prompt.txt"
            break
        }
    }
}
