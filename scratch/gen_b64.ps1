$strings = @{
    "hub_label" = "عن المنصة";
    "hub_title" = "عن ديلي كالك هبز";
    "contact_title" = "اتصل بنا والدعم";
    "disclaimer_title" = "إخلاء المسؤولية";
    "privacy_title" = "سياسة الخصوصية";
    "terms_title" = "شروط الاستخدام";
}

foreach ($k in $strings.Keys) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($strings[$k])
    $b64 = [System.Convert]::ToBase64String($bytes)
    Write-Output ("$k = $b64")
}
