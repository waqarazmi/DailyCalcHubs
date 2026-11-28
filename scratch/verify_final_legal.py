import urllib.request
import time
import random
import re
import json

urls = {
    "en_privacy": "https://dailycalchubs.com/privacy-policy/",
    "ar_privacy": "https://dailycalchubs.com/ar/privacy-policy/",
    "en_disclaimer": "https://dailycalchubs.com/disclaimer/",
    "ar_disclaimer": "https://dailycalchubs.com/ar/disclaimer/"
}

print("Polling Cloudflare Pages deployment for DailyCalcHubs legal disclosure refinements...")

max_attempts = 30
deployed = False

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
}

def fetch(url):
    cb = f"?cb={random.randint(100000, 999999)}"
    req = urllib.request.Request(url + cb, headers=headers)
    with urllib.request.urlopen(req, timeout=10) as response:
        return response.read().decode('utf-8')

for attempt in range(1, max_attempts + 1):
    print(f"Attempt {attempt} of {max_attempts}...")
    try:
        en_priv = fetch(urls["en_privacy"])
        ar_priv = fetch(urls["ar_privacy"])
        en_disc = fetch(urls["en_disclaimer"])
        ar_disc = fetch(urls["ar_disclaimer"])

        cuelinks_pattern = r'href="https://www\.cuelinks\.com/privacy"\s+target="_blank"\s+rel="noopener noreferrer">Cuelinks</a>'

        en_priv_has_fee = "No Additional Fee:" in en_priv
        en_priv_has_cuelinks = bool(re.search(cuelinks_pattern, en_priv))
        en_priv_no_old = "Zero Surcharge" not in en_priv and "identical to direct provider rates" not in en_priv
        en_priv_plain_mmt = '<a href' not in re.search(r'MakeMyTrip.*?\)', en_priv).group(0) if 'MakeMyTrip' in en_priv else False

        ar_priv_has_fee = "انعدام الرسوم الإضافية:" in ar_priv
        ar_priv_has_cuelinks = bool(re.search(cuelinks_pattern, ar_priv))
        ar_priv_no_old = "العمولة دون تكلفة إضافية" not in ar_priv and "دون أن تدفع أي مبلغ إضافي" not in ar_priv
        ar_priv_plain_mmt = '<a href' not in re.search(r'MakeMyTrip.*?\)', ar_priv).group(0) if 'MakeMyTrip' in ar_priv else False

        en_disc_has_fee = "No Additional Fee:" in en_disc
        en_disc_no_old = "No Surcharges" not in en_disc and "identical to direct provider rates" not in en_disc
        en_disc_no_cuelinks_link = 'href="https://www.cuelinks' not in en_disc and 'cuelinks.com' not in en_disc

        ar_disc_has_fee = "انعدام الرسوم الإضافية:" in ar_disc
        ar_disc_no_old = "انعدام التكلفة الإضافية" not in ar_disc and "فالأسعار المعروضة مطابقة للأسعار المباشرة" not in ar_disc
        ar_disc_no_cuelinks_link = 'href="https://www.cuelinks' not in ar_disc and 'cuelinks.com' not in ar_disc

        print(f"  EN Privacy: fee={en_priv_has_fee}, cuelinks_link={en_priv_has_cuelinks}, old_removed={en_priv_no_old}, plain_mmt={en_priv_plain_mmt}")
        print(f"  AR Privacy: fee={ar_priv_has_fee}, cuelinks_link={ar_priv_has_cuelinks}, old_removed={ar_priv_no_old}, plain_mmt={ar_priv_plain_mmt}")
        print(f"  EN Disclaimer: fee={en_disc_has_fee}, old_removed={en_disc_no_old}, no_cuelinks_link={en_disc_no_cuelinks_link}")
        print(f"  AR Disclaimer: fee={ar_disc_has_fee}, old_removed={ar_disc_no_old}, no_cuelinks_link={ar_disc_no_cuelinks_link}")

        all_ok = (
            en_priv_has_fee and en_priv_has_cuelinks and en_priv_no_old and
            ar_priv_has_fee and ar_priv_has_cuelinks and ar_priv_no_old and
            en_disc_has_fee and en_disc_no_old and en_disc_no_cuelinks_link and
            ar_disc_has_fee and ar_disc_no_old and ar_disc_no_cuelinks_link
        )

        if all_ok:
            deployed = True
            print("\n>>> ALL CHECKS PASSED ON LIVE PRODUCTION! <<<")
            
            # Save results
            results = {
                "en_privacy": {
                    "url": urls["en_privacy"],
                    "has_no_additional_fee": en_priv_has_fee,
                    "has_cuelinks_link": en_priv_has_cuelinks,
                    "old_guarantee_removed": en_priv_no_old,
                    "plain_text_mmt_emt": en_priv_plain_mmt
                },
                "ar_privacy": {
                    "url": urls["ar_privacy"],
                    "has_no_additional_fee": ar_priv_has_fee,
                    "has_cuelinks_link": ar_priv_has_cuelinks,
                    "old_guarantee_removed": ar_priv_no_old,
                    "plain_text_mmt_emt": ar_priv_plain_mmt
                },
                "en_disclaimer": {
                    "url": urls["en_disclaimer"],
                    "has_no_additional_fee": en_disc_has_fee,
                    "old_guarantee_removed": en_disc_no_old,
                    "no_external_links": en_disc_no_cuelinks_link
                },
                "ar_disclaimer": {
                    "url": urls["ar_disclaimer"],
                    "has_no_additional_fee": ar_disc_has_fee,
                    "old_guarantee_removed": ar_disc_no_old,
                    "no_external_links": ar_disc_no_cuelinks_link
                }
            }
            with open("scratch/live_verification_results.json", "w", encoding="utf-8") as f:
                json.dump(results, f, indent=2, ensure_ascii=False)
            break
    except Exception as e:
        print(f"  Error fetching: {e}")
    time.sleep(5)

if not deployed:
    print("Deployment verification timed out.")
    exit(1)
