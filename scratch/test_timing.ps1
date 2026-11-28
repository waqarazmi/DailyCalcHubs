function calculateSmartTiming() {
  const now = new Date("2026-11-09T07:20:00Z"); // 10:20 AM AST
  const astOffsetMs = 3 * 60 * 60 * 1000;
  const astNow = new Date(now.getTime() + astOffsetMs);

  const dayOfWeek = astNow.getUTCDay();
  const astHours = astNow.getUTCHours();

  let targetDate = new Date(now.getTime());
  const isBusinessDay = (dayOfWeek >= 0 && dayOfWeek <= 4);
  const isBusinessHours = (astHours >= 9 && astHours < 16);

  if (isBusinessDay && isBusinessHours) {
    const jitterMinutes = Math.floor(14 + Math.random() * 25);
    const delayMs = (3 * 60 + jitterMinutes) * 60 * 1000;
    targetDate = new Date(now.getTime() + delayMs);
  }

  const astTarget = new Date(targetDate.getTime() + astOffsetMs);
  const scheduledAstText = astTarget.toISOString().replace('T', ' ').slice(0, 16);

  return {
    now: now.toISOString(),
    dayOfWeek,
    astHours,
    isBusinessDay,
    isBusinessHours,
    scheduledIso: targetDate.toISOString(),
    scheduledAstText: scheduledAstText
  };
}

Write-Output (calculateSmartTiming() | ConvertTo-Json)
