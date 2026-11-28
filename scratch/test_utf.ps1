$test = "تحتاج إلى مراجعة"
[System.IO.File]::WriteAllText("scratch/test_utf.txt", $test, [System.Text.UTF8Encoding]::new($false))
