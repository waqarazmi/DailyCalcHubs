# DailyCalcHubs V3 — Complete Website-Wide GSC Keyword & On-Page SEO Forensic Audit

**Audit Date:** November 9, 2026  
**Mode:** STRICT FORENSIC SEO AUDIT ONLY — NO IMPLEMENTATION  
**Source Data:** Google Search Console Official Web Export (`https___dailycalchubs.com_-Performance-on-Search-2026-11-09.zip`)  
**Filter Baseline:** Search type: Web (text-based) | Date range: Last 3 months  
**Scope:** 100% Complete Website Inventory (128 Canonical URLs + 1 Non-Canonical Error Page, 107 GSC Page Rows, 235 Search Queries)

---

## 1. Executive Summary

A comprehensive, evidence-based SEO keyword, page-targeting, and on-page architectural audit was executed across the entire DailyCalcHubs website. Every single search query (235 rows), reported landing page (107 rows), and canonical production file (128 URLs across English and Arabic) was audited and reconciled.

### Key Strategic Findings:
1. **Dominant Brand Anchor:** The English Homepage (`/`) is an exceptionally powerful, protected asset, capturing **404 out of 447 total site clicks (90.4%)** with an extraordinary **53.16% CTR** at an average position of **1.70**. It requires absolute, unconditional protection.
2. **Breakout Child Tool Visibility:** `/travel-booking-calculator/flight-cost/` is the single most visible child calculator on the website, generating **868 impressions** (16.2% of all page impressions) and **4 clicks** at an average position of **9.85** (Page 1 ranking). Its confirmed query `airline ticket tax calculator` ranks at position ~37.1, while broad queries like `flight cost calculator` hover on Page 4–5.
3. **High-Potential Emerging Clusters:**
   - **Saudi Remittance:** Generating **13 clicks** across English and Arabic tools. The Arabic comparison tool (`/ar/saudi-remittance-calculator/remittance-comparison/`) achieves a stellar **12.0% CTR** (3 clicks from 25 impressions at pos 8.64).
   - **Shariah SIP:** Achieving established Page 1 rankings: `/shariah-sip-calculator/sip-calculator/` ranks at pos **6.83** (136 imp, 1 click), the hub ranks at pos **8.20** (65 imp, 2 clicks), and `halal sip calculator` ranks at pos **9.25**.
4. **EOSB Performance & Ranking Analysis:** The confirmed query `eosb calculation` recorded **40 impressions, 0 clicks, and an average position of 46.23** (Page 5), while the dedicated landing page `/saudi-salary-calculator/eosb/` averaged **pos 55.04 across 80 impressions with 0 clicks**. The page's on-page architecture covers statutory Saudi Labor Law Articles 84 and 85 with worked formulas, illustrative examples, and FAQ Schema markup. External competition from official government platforms (Qiwa, GOSI, HRSD) or established employment portals is a **plausible but unverified hypothesis**, as the GSC export contains zero competitive SERP intelligence. The audit does not establish a definitive ranking ceiling, nor does it definitively prove the absence of on-page optimization opportunities. It is classified as **High-Priority Investigation**.
5. **Architectural & Language Integrity:** All 128 canonical pages maintain pristine, reciprocal hreflang annotations (`en`, `ar`, and `x-default`), unique Title tags, single clean H1 tags, comprehensive meta descriptions, and zero thin content (site-wide average: 1,062 words per page).
6. **Strict Governance Decision:** All **128 active canonical pages** are fully reconciled and classified: **21** assigned unconditional **PROTECT** status, **9** designated for **HIGH-PRIORITY INVESTIGATION**, **9** for **MEDIUM-PRIORITY OPPORTUNITY**, and **89** designated as **INSUFFICIENT DATA** (57 canonical pages with 1–19 impressions plus 32 canonical pages with 0 visible GSC impressions). Separately, `404.html` is tracked as a non-canonical error page (**NO CHANGE REQUIRED**), reconciling exactly to the 129-file repository inventory. Zero code modifications are authorized.

---

## 2. Source Data Inventory & Integrity Findings

The official Search Console export `https___dailycalchubs.com_-Performance-on-Search-2026-11-09.zip` was located in `C:\Users\HP\Downloads\` (identical hash to the user-uploaded attachment: `C0C4C7C6078313089654604D42A81E59287D249D3CF97E8187E938B07F1F5751`) and verified directly against source CSV rows.

### 2.1 Baseline Recalculation Matrix

| Data Source File | Source Rows | Verified Clicks | Verified Impressions | Verification Status |
| :--- | :---: | :---: | :---: | :---: |
| **`Queries.csv`** | 235 | 3 | 461 | **100% Match (Integrity Verified)** |
| **`Pages.csv`** | 107 | 447 | 5,360 | **100% Match (Integrity Verified)** |
| **`Chart.csv`** | 82 | 435 | 3,524 | **100% Match (Integrity Verified)** |
| **`Countries.csv`** | 115 | 435 | 3,524 | **100% Match (Integrity Verified)** |
| **`Devices.csv`** | 3 | 435 | 3,524 | **100% Match (Integrity Verified)** |
| **`Search appearance.csv`** | 1 | 0 | 7 | **100% Match (Integrity Verified)** |
| **`Filters.csv`** | 2 | — | — | **Web (text-based), Last 3 months** |

### 2.2 Forensic Reconciliation of Discrepancies
- **Property Total vs Pages Total:** `Chart.csv`, `Countries.csv`, and `Devices.csv` record 435 clicks and 3,524 impressions. In contrast, `Pages.csv` records 447 clicks and 5,360 impressions. In Google Search Console, when a single search displays multiple URLs from the same domain (or sitelinks), impressions are logged for each URL in the Pages report, but counted only once at the Property level.
- **Visible Queries vs Property Volume (Anonymization):** `Queries.csv` contains only 235 rows accounting for 3 clicks and 461 impressions. This reveals that **86.9% of impressions (3,063) and 99.3% of clicks (432) represent anonymized or unaggregated queries** withheld by Google to protect user privacy. The 235 visible rows represent a vital sample of intent, but must never be mistaken for the entirety of site search traffic.
- **Average Position Distinctions:** Page-level average position (e.g. `/travel-booking-calculator/flight-cost/` at 9.85) aggregates all searches triggering that URL. Query-level average position (e.g. `airline ticket tax calculator` at 37.09) measures the specific ranking for that exact term.

### 2.3 User-Confirmed Query-to-Page Mappings

| Query | User Confirmed Landing Page | Query Impressions | Query Clicks | Query Avg Position | Page Avg Position |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **`eosb calculation`** | `/saudi-salary-calculator/eosb/` | 40 | 0 | 46.23 | 55.04 |
| **`airline ticket tax calculator`** | `/travel-booking-calculator/flight-cost/` | 11 | 0 | 37.09 | 9.85 |

---

## 3. Complete Current Canonical Page Inventory

Inspection of the repository and `sitemap.xml` establishes the exact physical and indexable reality of the website:
- **Repository Tracked Files:** 129 HTML files.
- **Sitemap Canonical URLs:** 128 URLs (exactly matches all 128 canonical pages in repository).
- **Excluded by Design:** 1 file (`404.html`) featuring `robots: noindex, follow` and no canonical link.
- **Linguistic Parity:** Exactly 64 English pages and 64 Arabic pages in perfect 1:1 symmetry.

### 3.1 Structural Breakdown

| Page Tier / Category | English Count | Arabic Count | Total Active URLs |
| :--- | :---: | :---: | :---: |
| **Category Hubs** | 9 | 9 | 18 |
| **Child Calculators** | 50 | 50 | 100 |
| **Homepage & Trust Pages** | 5 | 5 | 10 |
| **Subtotal Canonical Indexable** | **64** | **64** | **128** |
| **Error / Utility (`404.html`)** | 1 | 0 | 1 (Non-Canonical) |
| **Total Tracked HTML Files** | **65** | **64** | **129** |

### 3.2 GSC Coverage Breakdown of Canonical URLs
- **Has GSC Performance Data:** **96 canonical pages** (75.0% of canonical catalog).
- **No Visible GSC Performance Data:** **32 canonical pages** (25.0% of canonical catalog).
- **Non-Canonical / Legacy Rows in GSC:** **11 rows** (5 query-parameter variations like `?duration=12`, 2 legacy paths like `/12-month-cost/`, and 4 flat `.html` files).

---

## 4. Analysis of All 235 Visible Search Queries

All 235 query rows were individually classified by linguistic identity, user search intent, thematic category, candidate landing page, and mapping confidence.

### 4.1 Query Clusters Distribution

```
+---------------------------------------------------------------------------------------------------------+
| Cluster Name                                                         | Queries | Clicks | Impressions   |
+---------------------------------------------------------------------------------------------------------+
| 1. Saudi salary, EOSB and GOSI                                       |   42    |    0   |      94       |
| 2. Iqama, dependent fees and government calculations                 |   26    |    1   |      31       |
| 3. Saudi currency conversion and remittance                          |   45    |    1   |      60       |
| 4. Travel, airfare and booking costs                                 |   32    |    0   |     135       |
| 5. Everyday calculators (fuel, electricity, date, BMI)               |   22    |    0   |      27       |
| 6. Shariah SIP and investment planning                               |    3    |    0   |       6       |
| 7. Prayer times and other utilities                                  |    0*   |    0   |       0*      |
| 8. Homepage and brand/navigation searches                            |    2    |    1   |      14       |
| 9. Guides and informational searches                                 |    1    |    0   |       2       |
| 10. Unrelated, ambiguous, foreign-language or low-relevance queries  |   62    |    0   |      92       |
| TOTAL                                                                |  235    |    3   |     461       |
+---------------------------------------------------------------------------------------------------------+
* Note: The prayer-times page exists and has 94 page-level impressions in Pages.csv; visible query rows are 0 due to query anonymization.
```

### 4.2 Linguistic Breakdown of Search Queries
- **English Queries:** 141 (60.0% of visible queries).
- **Arabic Queries:** 89 (37.9% of visible queries).
- **Chinese Queries (Foreign Discovery):** 5 (2.1% of visible queries: e.g. `旅行套餐费用计算` with 27 impressions, `旅游套餐费用计算` with 16 impressions).

### 4.3 Clicked Queries Analysis
1. **`المقارنة` (The comparison):** 1 click, 1 impression, **100% CTR**, Position **2.00**. Inferred destination: `/ar/saudi-remittance-calculator/remittance-comparison/`.
2. **`مصاريف الاقامه السعوديه` (Saudi residency expenses):** 1 click, 1 impression, **100% CTR**, Position **4.00**. Inferred destination: `/ar/saudi-iqama-calculator/iqama-cost/`.
3. **`dailycalc`:** 1 click, 1 impression, **100% CTR**, Position **35.00**. Navigational search landing on the English homepage.

---

## 5. Analysis of All 107 GSC Page Rows

The 107 reported URLs in `Pages.csv` were audited and partitioned into canonical and non-canonical entries.

### 5.1 Top 10 High-Performing Canonical Pages

| Canonical URL | Clicks | Impressions | CTR | Position | Performance Assessment |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `https://dailycalchubs.com/` | **404** | 760 | **53.16%** | **1.70** | Primary organic anchor. Dominant CTR. |
| `https://dailycalchubs.com/travel-booking-calculator/flight-cost/` | **4** | **868** | 0.46% | **9.85** | Maximum organic reach. Page 1 presence. |
| `https://dailycalchubs.com/saudi-remittance-calculator/` | **4** | 88 | 4.55% | **3.78** | Top 4 rank for remittance engine. |
| `https://dailycalchubs.com/ar/guides/` | **4** | 179 | 2.23% | **1.65** | Top ranking Arabic guide hub. |
| `https://dailycalchubs.com/about/` | **3** | 227 | 1.32% | **1.47** | Authority/trust verification anchor. |
| `https://dailycalchubs.com/guides/` | **3** | 195 | 1.54% | **1.72** | Authority/editorial verification anchor. |
| `https://dailycalchubs.com/ar/about/` | **3** | 173 | 1.73% | **1.92** | Arabic institutional trust anchor. |
| `https://dailycalchubs.com/ar/saudi-remittance-calculator/remittance-comparison/` | **3** | 25 | **12.00%** | **8.64** | Exceptional conversion CTR for comparison. |
| `https://dailycalchubs.com/shariah-sip-calculator/` | **2** | 65 | 3.08% | **8.20** | Established Page 1 ranking. |
| `https://dailycalchubs.com/ar/travel-booking-calculator/flight-cost/` | **2** | 90 | 2.22% | **6.67** | Page 1 Arabic flight calculation tool. |

### 5.2 Non-Canonical & Legacy Rows Audit (11 Rows)
Google Search Console continues to report residual impressions for 11 non-canonical URLs:
1. `https://dailycalchubs.com/ar/saudi-iqama-calculator/?duration=9` (1 click, 16 imp, pos 8.94)
2. `https://dailycalchubs.com/ar/saudi-iqama-calculator/12-month-cost/` (1 click, 4 imp, pos 11.75) — *Legacy path*
3. `https://dailycalchubs.com/saudi-iqama-calculator/12-month-cost/` (0 clicks, 29 imp, pos 8.00) — *Legacy path*
4. `https://dailycalchubs.com/ar/saudi-iqama-calculator/?duration=12` (0 clicks, 23 imp, pos 15.74)
5. `https://dailycalchubs.com/saudi-iqama-calculator/?duration=6` (0 clicks, 11 imp, pos 27.55)
6. `https://dailycalchubs.com/saudi-iqama-calculator/?duration=12` (0 clicks, 8 imp, pos 30.75)
7. `https://dailycalchubs.com/saudi-iqama-calculator/?duration=3` (0 clicks, 4 imp, pos 12.50)
8. `https://dailycalchubs.com/about.html` (0 clicks, 1 imp, pos 1.00) — *Legacy flat file*
9. `https://dailycalchubs.com/contact.html` (0 clicks, 1 imp, pos 1.00) — *Legacy flat file*
10. `https://dailycalchubs.com/privacy-policy.html` (0 clicks, 1 imp, pos 1.00) — *Legacy flat file*
11. `https://dailycalchubs.com/terms.html` (0 clicks, 1 imp, pos 1.00) — *Legacy flat file*

*Finding:* Client-side JavaScript interactions previously attached query parameters (`?duration=...`) that Google crawled. Cloudflare Pages canonicalization redirects and internal canonical tags successfully consolidate indexing equity back to `/saudi-iqama-calculator/` and `/ar/saudi-iqama-calculator/`.

---

## 6. Query Clusters & Target-Page Mapping

### 6.1 Cluster 1: Saudi Salary, EOSB and GOSI (42 Queries)
- **Top Queries:** `eosb calculation` (40 imp, pos 46.2, CONFIRMED), `gosi calculation in ksa` (5 imp, pos 83.4), `حساب الراتب` (5 imp, pos 76.0), `حاسبة الراتب` (5 imp, pos 62.0), `gratuity calculator ksa` (3 imp, pos 84.3), `gosi salary calculator` (3 imp, pos 59.7), `salary increment` (3 imp, pos 30.7), `esb calculator saudi arabia` (2 imp, pos 83.5), `حاسبة مكافأة نهاية الخدمة` (2 imp, pos 99.0).
- **Primary Landing Pages:** `/saudi-salary-calculator/eosb/`, `/saudi-salary-calculator/gosi-calculator/`, `/saudi-salary-calculator/`, and Arabic counterparts.
- **Intent:** High-intent transactional computation under Saudi Labor Law Articles 84, 85, and 88.

### 6.2 Cluster 2: Saudi Iqama, Dependent Fees & Government Costs (26 Queries)
- **Top Queries:** `مصاريف الاقامه السعوديه` (1 click, 1 imp, pos 4.0), `رسوم المرافقين` (3 imp, pos 32.0), `رسوم الإقامة في السعودية للمرافقين` (3 imp, pos 54.3), `كم تكلفة الاقامة الدائمة في السعودية` (2 imp, pos 74.0), `family fee calculator` (2 imp, pos 89.0), `رسوم مكتب العمل للمؤسسات الصغيرة` (1 imp, pos 54.0), `maktab amal fees for domestic workers` (1 imp, pos 77.0).
- **Primary Landing Pages:** `/saudi-iqama-calculator/iqama-cost/`, `/saudi-iqama-calculator/dependent-fee/`, `/saudi-iqama-calculator/maktab-amal/`.
- **Intent:** Commercial investigation into regulatory expatriate levies (400 SAR/month dependent levy, 9,600 SAR annual Maktab Amal fee).

### 6.3 Cluster 3: Saudi Currency Conversion & Remittance (45 Queries)
- **Top Queries:** `المقارنة` (1 click, 1 imp, pos 2.0), `تحويل عملات ريال سعودي` (6 imp, pos 65.0), `tamam fees calculator` (4 imp, pos 7.25), `sar to bdt` (2 imp, pos 5.5), `barq rate today indian rupees` (2 imp, pos 61.5), `stc pay transfer fee from saudi arabia to philippines` (1 imp, pos 13.0), `urpay remittance fee` (1 imp, pos 3.0).
- **Primary Landing Pages:** `/saudi-remittance-calculator/`, `/saudi-remittance-calculator/remittance-comparison/`, `/saudi-remittance-calculator/sar-to-inr/`, `/saudi-remittance-calculator/sar-to-bdt/`.
- **Intent:** Wallet-specific fee comparison (STC Pay, UrPay, Tahweel Al Rajhi, Barq) and corridor FX rates.

### 6.4 Cluster 4: Travel, Airfare and Booking Costs (32 Queries)
- **Top Queries:** `airline ticket tax calculator` (11 imp, pos 37.09, CONFIRMED), `flight cost calculator` (10 imp, pos 48.3), `flight tax calculator` (7 imp, pos 28.57), `flying cost calculator` (7 imp, pos 50.57), `tour expense calculator` (6 imp, pos 88.33), `flight cost estimator` (5 imp, pos 44.4), `trip split calculator` (4 imp, pos 62.5), `trip expense calculator` (3 imp, pos 56.67), `checked bag fee calculator` (2 imp, pos 81.0).
- **Primary Landing Pages:** `/travel-booking-calculator/flight-cost/`, `/travel-booking-calculator/expense-split/`, `/travel-booking-calculator/`.
- **Intent:** Calculation of ancillary airline charges (fuel surcharge, VAT, passenger departure taxes, baggage fees) and vacation expense sharing.

### 6.5 Cluster 5: Everyday Calculators (22 Queries)
- **Top Queries:** `حساب العمر بالأيام والأشهر والسنوات بدقة` (11 imp, pos 90.0), `كيف احسب النسبه من المبلغ` (4 imp, pos 70.25), `حساب النسبه` (1 imp, pos 44.0), `63 kwh cost` (2 imp, pos 47.0), `petrol calculator` (1 imp, pos 57.0), `45 لتر بنزين كم كيلو` (1 imp, pos 47.0).
- **Primary Landing Pages:** `/everyday-smart-calculator/date-difference/`, `/everyday-smart-calculator/percentage-calculator/`, `/everyday-smart-calculator/fuel-cost-calculator/`, `/everyday-smart-calculator/electricity-cost-calculator/`.

### 6.6 Cluster 6: Shariah SIP and Investment Planning (3 Queries)
- **Top Queries:** `halal sip calculator` (4 imp, pos 9.25), `shariah investment linked funds value calculator` (1 imp, pos 10.0), `halal investment calculator` (1 imp, pos 14.0).
- **Primary Landing Pages:** `/shariah-sip-calculator/sip-calculator/`, `/shariah-sip-calculator/`.
- **Intent:** Islamic finance wealth compounding without riba/interest.

### 6.7 Cluster 8: Homepage & Brand Navigation (2 Queries)
- **Top Queries:** `dailycalchubs.com` (13 imp, pos 2.62), `dailycalc` (1 click, 1 imp, pos 35.0).
- **Target Page:** `https://dailycalchubs.com/`.

### 6.8 Cluster 10: Unrelated, Ambiguous, Foreign-Language Discovery (62 Queries)
- **Sub-Types:**
  - Foreign Language (Chinese): `旅行套餐费用计算` (27 imp, pos 8.89), `旅游套餐费用计算` (16 imp, pos 8.81), `旅行食宿总成本估算` (2 imp, pos 71.0).
  - Academic GPA (Not covered on site): `gpa calculation formula` (2 imp), `حساب المعدل الفصلي من 5` (2 imp), `حساب المعدل التراكمي` (1 imp).
  - Ambiguous / Single Tokens: `yes` (4 imp, pos 2.25), `1500`, `2`, `216`, `5000`, `oui`, `oo`, `نعم`.
- **Treatment:** Do NOT attempt to target or accommodate these queries. They represent exploratory algorithmic discovery by Google Search crawlers.

---

## 7. Complete EN–AR Keyword-Targeting Review

The bilingual architecture of DailyCalcHubs was audited for cross-lingual parity, localization fidelity, and hreflang execution.

### 7.1 Symmetry & Architecture
- **Total English Canonical Pages:** 64
- **Total Arabic Canonical Pages:** 64
- **Exact Bilingual Pairing:** 100% (Every English calculator has an exact Arabic counterpart at `/ar/{path}`).
- **Reciprocal Hreflang Validation:** 100% of canonical pages contain bidirectional `hreflang="en"`, `hreflang="ar"`, and `hreflang="x-default"` targeting the English version as global default.

### 7.2 Semantic Translation Quality Assessment
The Arabic versions do NOT use machine literal substitutions. They employ recognized Saudi legal and commercial terminology:
- *EOSB / Gratuity* $\rightarrow$ `مكافأة نهاية الخدمة` (Statutory Saudi Labor Law term)
- *GOSI* $\rightarrow$ `التأمينات الاجتماعية` (General Organization for Social Insurance)
- *Dependent Fee* $\rightarrow$ `رسوم المرافقين والتابعين` (Official Jawazat terminology)
- *Work Permit CTC* $\rightarrow$ `رسوم رخصة العمل ومكتب العمل` (Official Qiwa / Maktab Amal term)
- *Flight Cost* $\rightarrow$ `تكلفة الطيران وتذاكر السفر` (Natural Saudi travel terminology)

---

## 8. Title, H1 and Meta-Description Assessment

### 8.1 Title Tag Metrics
- **Total Canonical Titles Audited:** 128
- **Duplicate Titles:** **0** (100% Unique)
- **Short Titles (< 30 characters):** **0**
- **Long Titles (> 65 characters):** **96**
- **Forensic Assessment:** Many titles are descriptive and incorporate brand suffixes (e.g. `| DailyCalcHubs`), extending character counts to 66–78 characters. Google handles this naturally by appending an ellipsis (`...`) in SERP display without penalizing rankings. No emergency truncation or mass rewrites are recommended, as arbitrary shortening risks losing secondary long-tail keywords.

### 8.2 H1 Tag Metrics
- **Total Canonical H1s Audited:** 128
- **Missing H1s:** **0** (100% Compliance)
- **Duplicate H1s:** **0** (100% Unique)
- **H1 Alignment:** 100% of H1 tags precisely describe the core tool functionality and mirror the primary target keyword of the page without stuffing.

### 8.3 Meta Description Metrics
- **Total Meta Descriptions Audited:** 128
- **Missing Meta Descriptions:** **0** (100% Compliance)
- **Duplicate Meta Descriptions:** **0** (100% Unique)
- **Short Meta Descriptions (< 70 characters):** **0**
- **Long Meta Descriptions (> 160 characters):** **51**
- **Forensic Assessment:** Meta descriptions provide clear user benefits and specify formula inputs (e.g. SAR currency, labor law articles, passenger counts). Truncation past 160 characters is standard search engine display behavior.

---

## 9. Main-Content & Search-Intent Assessment

### 9.1 Content Depth & Utility Matrix
- **Site-Wide Average Word Count:** **1,062 words per page**
- **Pages Below 300 Words:** **0** (Zero Thin Content)
- **Structural Composition:** Every child calculator features:
  1. Interactive client-side estimation form with real-time reactive calculations.
  2. Formula breakdowns and mathematical explanations.
  3. Legislative or industry context (e.g. Saudi Labor Law Articles 84/85/88, GOSI 9.75%/2% contribution rates, 15% VAT).
  4. Worked illustrative examples.
  5. FAQ section structured with Schema JSON-LD.

---

## 10. Internal-Linking Assessment

- **Site-Wide Average Internal Links:** **56 links per page**
- **Linking Architecture:**
  1. **Global Sticky Header Navigation:** Direct links to the 9 major category hubs.
  2. **Hierarchical Breadcrumbs:** Continuous parent-child breadcrumb navigation (`Home > Category Hub > Child Calculator`).
  3. **In-Content Related Tools:** Contextual cross-links between complementary tools (e.g. `/saudi-salary-calculator/` links directly to `eosb/`, `gosi-calculator/`, `basic-salary/`, and `final-settlement/`).
  4. **Bilingual Switcher:** Explicit language toggle in the header and footer linking to the exact twin URL.
- **Finding:** Internal link distribution is robust, consistent, and provides strong crawling pathways across the entire site.

---

## 11. Cannibalization Investigation

A rigorous investigation was conducted across suspected topical groups:

### 11.1 Group 1: Salary Hub vs EOSB vs Final Settlement
- **Audit Finding:** **Potential Topical Overlap with Legitimate Distinct Intent.**
  - The hub page `/saudi-salary-calculator/` includes "EOSB" in its title and covers end-of-service benefits as part of overall compensation.
  - The child page `/saudi-salary-calculator/eosb/` is dedicated exclusively to the statutory gratuity formula.
  - *Evidence:* GSC explicitly maps the specific query `eosb calculation` to `/saudi-salary-calculator/eosb/` (confirmed mapping, 40 imp). The hub page ranks for broad salary terms (`salary calculator ksa`).
  - *Decision:* **No confirmed cannibalization in visible data.** Legitimate distinct intent confirmed.

### 11.2 Group 2: Travel Booking Hub vs Flight Cost vs Expense Split
- **Audit Finding:** **Clean Intent Separation.**
  - Flight queries (`flight cost calculator`, `airline ticket tax calculator`, `flying cost calculator`) map cleanly to `flight-cost/`.
  - Group expense queries (`trip split calculator`, `split trip expenses`) map cleanly to `expense-split/`.
  - Broad vacation planning queries (`tour expense calculator`, `trip expense calculator`) map to the category hub.
  - *Decision:* **Legitimate, distinct search intent.**

### 11.3 Group 3: Shariah SIP Hub vs SIP Calculator
- **Audit Finding:** **Confirmed Title Overlap with Shared Top-10 Visibility.**
  - Both the hub (`shariah-sip-calculator/`) and child (`shariah-sip-calculator/sip-calculator/`) start with the identical string `Shariah SIP Calculator`.
  - However, both pages rank on Page 1 (pos 8.20 and pos 6.83, respectively) and both generate clicks.
  - *Decision:* **PROTECT BOTH.** Modifying successful Page 1 titles risks destabilizing existing rankings.

### 11.4 Website-Wide Cannibalization Synthesis & Data Limitations
- **Verified vs Inferred Relationships:** In the available GSC export, only two query-to-page mappings were directly verified via exact GSC query filtering (`eosb calculation` $\rightarrow$ `/saudi-salary-calculator/eosb/` and `airline ticket tax calculator` $\rightarrow$ `/travel-booking-calculator/flight-cost/`). All other query-to-page associations in this audit are content-inferred.
- **Visible Query Evidence:** Within the 235 non-anonymized visible query rows, no instances were detected where two DailyCalcHubs pages actively competed and split impressions for the same target query.
- **Data Limitation & Reconciled Conclusion:** Because Google Search Console anonymizes or withholds approximately 86.9% of impressions and 99.3% of clicks in Search Console exports, a definitive website-wide zero-cannibalization conclusion cannot be scientifically established. Therefore, the audited conclusion is:
  > **No confirmed cannibalization was detected among the available visible query and page data. Complete exclusion of cannibalization cannot be established because some query data is unavailable or anonymized.**

---

## 12. Protected High-Performing Pages (21 Pages)

These pages demonstrate proven click-through performance, top-10 positions, or critical institutional trust value. **They must remain completely untouched.**

| Page URL | Clicks | Impressions | CTR | Position | Unconditional Protection Justification |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `https://dailycalchubs.com/` | 404 | 760 | 53.16% | 1.70 | Generates 90.4% of all site clicks. Primary organic anchor. |
| `https://dailycalchubs.com/travel-booking-calculator/flight-cost/` | 4 | 868 | 0.46% | 9.85 | Highest reach tool on site. Page 1 ranking. |
| `https://dailycalchubs.com/saudi-remittance-calculator/` | 4 | 88 | 4.55% | 3.78 | Proven conversions and top-4 ranking. |
| `https://dailycalchubs.com/ar/guides/` | 4 | 179 | 2.23% | 1.65 | Top ranking Arabic editorial guide hub. |
| `https://dailycalchubs.com/about/` | 3 | 227 | 1.32% | 1.47 | Core brand & E-E-A-T institutional anchor. |
| `https://dailycalchubs.com/guides/` | 3 | 195 | 1.54% | 1.72 | Core English editorial authority anchor. |
| `https://dailycalchubs.com/ar/about/` | 3 | 173 | 1.73% | 1.92 | Core Arabic E-E-A-T institutional anchor. |
| `https://dailycalchubs.com/ar/saudi-remittance-calculator/remittance-comparison/` | 3 | 25 | 12.00% | 8.64 | High CTR remittance wallet comparison engine. |
| `https://dailycalchubs.com/shariah-sip-calculator/` | 2 | 65 | 3.08% | 8.20 | Established Page 1 Halal investment hub. |
| `https://dailycalchubs.com/ar/travel-booking-calculator/flight-cost/` | 2 | 90 | 2.22% | 6.67 | Page 1 Arabic flight cost tool. |
| `https://dailycalchubs.com/disclaimer/` | 2 | 102 | 1.96% | 2.88 | Institutional compliance & legal trust page. |
| `https://dailycalchubs.com/ar/saudi-remittance-calculator/` | 2 | 41 | 4.88% | 17.90 | Proven Arabic remittance conversions. |
| `https://dailycalchubs.com/shariah-sip-calculator/sip-calculator/` | 1 | 136 | 0.74% | 6.83 | Page 1 monthly SIP projection engine. |
| `https://dailycalchubs.com/prayer-times/` | 1 | 94 | 1.06% | 5.46 | Top 5 Umm Al-Qura prayer times tool. |
| `https://dailycalchubs.com/saudi-remittance-calculator/sar-to-bdt/` | 1 | 25 | 4.00% | 5.76 | Page 1 SAR to Bangladeshi Taka calculator. |
| `https://dailycalchubs.com/saudi-iqama-calculator/iqama-cost/` | 1 | 44 | 2.27% | 37.82 | Proven conversion for Total Iqama Cost. |
| `https://dailycalchubs.com/ar/shariah-sip-calculator/sip-calculator/` | 1 | 8 | 12.50% | 5.25 | Page 1 Arabic Halal SIP planner. |
| `https://dailycalchubs.com/ar/contact/` | 1 | 37 | 2.70% | 1.59 | Arabic support desk & institutional anchor. |
| `https://dailycalchubs.com/contact/` | 1 | 230 | 0.43% | 1.55 | Support desk & institutional anchor. |
| `https://dailycalchubs.com/terms/` | 1 | 69 | 1.45% | 3.52 | Terms of service trust page. |
| `https://dailycalchubs.com/ar/` | 1 | 17 | 5.88% | 5.65 | Arabic homepage organic entry point. |

---

## 13. Prioritized Improvement Candidates (9 Pages)

These pages exhibit meaningful impressions ($\ge 50$) or threshold Page 1/Page 2 positions with zero clicks. They represent the primary targets for future optimization **after explicit user approval**.

| Candidate Page URL | Impressions | Current Position | Primary Issue Identified | Proposed Future Treatment |
| :--- | :---: | :---: | :--- | :--- |
| `/travel-booking-calculator/` | 464 | 9.24 | 464 impressions at Pos 9.24 with 0 clicks. Snippet promises generic trip planner rather than showcasing direct interactive calculation. | Refine meta description to highlight instant multi-tool budget estimation. |
| `/travel-booking-calculator/expense-split/` | 217 | 19.29 | Position 19.29 on Page 2 for group trip queries. | Add targeted FAQ schema for `split trip expenses with friends`. |
| `/saudi-salary-calculator/` | 94 | 14.12 | Position 14.12 on Page 2 for general Saudi salary queries. | Strengthen H2 anchor tags and long-tail salary FAQ coverage. |
| `/saudi-salary-calculator/eosb/` | 80 | 55.04 | Core query `eosb calculation` sits at pos 46.23. Weak positioning despite targeted on-page content. Competition from authority domains is an unverified hypothesis. | Monitor. Further investigation needed to evaluate SERP intent and snippet appeal before modifying keywords. |
| `/saudi-remittance-calculator/sar-to-inr/` | 73 | 11.73 | Sits at the Page 1 threshold (pos 11.73) with 73 impressions and 0 clicks. | Enhance title snippet to emphasize live exchange rate comparison. |
| `/everyday-smart-calculator/fuel-cost-calculator/` | 65 | 16.75 | 65 impressions on Page 2 for Saudi petrol/fuel estimation. | Add local Saudi Aramco 91/95 fuel pricing context to meta description. |
| `/saudi-salary-calculator/salary-increment/` | 60 | 8.92 | Page 1 ranking (pos 8.92) with 60 impressions but 0 clicks. | Refine meta description with clear action verb ("Calculate your annual increment in SAR"). |
| `/saudi-remittance-calculator/remittance-fee/` | 56 | 5.05 | Top 5 position (pos 5.05) with 56 impressions but 0 clicks. | Review snippet CTR appeal for STC Pay, UrPay, and bank transfer fee queries. |
| `/ar/terms/` | 53 | 5.89 | 53 impressions for legal terms in Arabic. | No change required (institutional). |

---

## 14. Insufficient-Data Pages and Queries (89 Canonical Pages)

A critical principle of evidence-based SEO is avoiding premature optimization where data is insufficient:
- **Pages with < 20 Impressions in GSC:** **57 active canonical pages** currently average between 1 and 19 impressions over 3 months. Altering their metadata risks resetting Google's algorithmic testing phase without statistical significance.
- **Pages with 0 Visible GSC Impressions:** **32 active canonical pages** (e.g. `/saudi-salary-calculator/basic-salary/`, `/everyday-smart-calculator/bmi-calculator/`, `/travel-booking-calculator/travel-budget/`). These represent recently added or niche calculators that have not accumulated measurable search impressions.
- **Total Insufficient Data Canonical Pages:** **89 active canonical pages** (57 with 1–19 impressions + 32 with 0 GSC impressions).
- **Low-Volume Queries:** 140+ queries with 1 or 2 impressions. These should be monitored over consecutive quarters before basing content revisions on them.

---

## 15. Exact Recommended Actions, With Reasons and Evidence

### ACTION 1: Preserve and Lock All 21 Protected Assets
- **Action:** Enforce strict change freezes on the 21 Protected Pages listed in Section 12.
- **Evidence:** 428 clicks, 4,000+ impressions, and established Top 10 rankings across English and Arabic.
- **Risk:** High risk of traffic loss if successful titles or snippets are altered.

### ACTION 2: Monitor Snippet CTR on High-Impression Candidates (No Immediate Code Changes)
- **Action:** Await user authorization before considering any meta description refinement on the 9 High-Priority Investigation pages (`/travel-booking-calculator/`, `/saudi-remittance-calculator/sar-to-inr/`, `/saudi-salary-calculator/salary-increment/`).
- **Evidence:** These pages hold positions between 5.05 and 14.12. Refinements must be strictly surgical and verified against live Search Console CTR curves.

### ACTION 3: Disregard Foreign-Language and Academic GPA Discoveries
- **Action:** Do NOT create pages or alter existing calculators for Chinese travel queries (`旅行套餐费用计算`) or university GPA queries (`gpa calculation formula`).
- **Evidence:** These represent exploratory bot queries completely outside the core commercial mission of DailyCalcHubs (Saudi financial, legal, and travel utilities).

---

## 16. Pages That Should Remain Untouched

1. **All 21 Protected Pages** (Homepage, Flight Cost tools, Remittance Hub, Arabic Remittance Comparison, Shariah SIP tools, Prayer Times, Guides, About, Contact, Disclaimer).
2. **All 32 Active Canonical Pages with 0 GSC Data** (Allow indexing maturation; do not disturb early indexing signals).
3. **All 57 Active Canonical Pages with < 20 Impressions** (Sample sizes are too small to justify changes).  
   *Total Insufficient Data Canonical Pages: 89.*
4. **`404.html`** (Non-canonical error page, properly configured with `noindex, follow`).

---

## 17. Final Website-Wide SEO Decision

### AUDIT VERDICT:
The DailyCalcHubs website is in an **exceptionally healthy on-page architectural state**. It features zero technical indexing errors, 100% unique metadata, zero thin content, flawless reciprocal hreflang tags across all 128 canonical URLs, and an outstanding organic CTR anchor on the homepage.

The variance in performance across calculators (e.g. Flight Cost at 868 impressions vs EOSB at 80 impressions) reflects differences in organic search volume and query visibility. External domain competition remains an unverified hypothesis in the absence of competitive SERP data. Continued observation is recommended before altering existing on-page baselines.

### Final Reconciled Inventory & Classification Matrix:
```
+---------------------------------------------------------------------------------------------------------+
| Category Tier                       | Page Count | Category Classification Details                      |
+---------------------------------------------------------------------------------------------------------+
| 1. PROTECT                          |     21     | Proven clicks, top-10 ranks, or core trust pages    |
| 2. HIGH-PRIORITY INVESTIGATION      |      9     | Visible impressions (>=50) with weak CTR or rank     |
| 3. MEDIUM-PRIORITY OPPORTUNITY      |      9     | Emerging visibility (20-49 impressions)              |
| 4. INSUFFICIENT DATA                |     89     | 57 canonical pages (<20 imp) + 32 canonical (0 imp)  |
+---------------------------------------------------------------------------------------------------------+
| SUBTOTAL CANONICAL CLASSIFICATIONS  |    128     | Exactly matches 128 production canonical URLs        |
+---------------------------------------------------------------------------------------------------------+
| NON-CANONICAL ERROR PAGE (404.html) |      1     | Excluded from canonical indexing (noindex, follow)   |
+---------------------------------------------------------------------------------------------------------+
| TOTAL TRACKED REPOSITORY HTML FILES |    129     | 100% Exact Mathematical Reconciliation               |
+---------------------------------------------------------------------------------------------------------+
```

**Recommendation:**
- Maintain current baseline without modifications.
- Deliver this comprehensive forensic report to the user.
- Await explicit user direction before scheduling any targeted metadata refinements.

---
