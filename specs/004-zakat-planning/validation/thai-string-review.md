# Thai string native-speaker review: Zakat planning (T015–T021 appendix, for T026)

**Snapshot:** extracted on 2026-10-18 from `apps/mobile/lib/l10n/app_th.arb` (sha256 `dd049c4462586162e7271e80c2a89f2f3be7a54c240939588887091cbd9b4b9a`) and `app_en.arb` (sha256 `49015f8db88fcbc385c1f2c8ab62b42e72802bcd5b084004a888328a34c35e5d`). 290 new `zakatPlanning*` keys plus the revised 002 key `noCalculationNotice`. Thai and English define the same keys. **Re-extract before the review session** if either hash has changed.

**Update (T024 review, 2026-10-18):** the release-scope guard was hardened (see [release-scope-change.md](release-scope-change.md), "T024 independent review"). One Thai string changed: `zakatPlanningPaymentLine` (row in P2 below). Current hashes: `app_th.arb` `2546f7bd71c004147842eecb73d669107d5df11f6027db5a02d641b19f4937c8`, `app_en.arb` `151b023d64c0872740072aa54e3364b00baf3a1d733a872c47f5dea2d78b1a3f` (both also include the 005 capture/recovery keys).

**Update (T024 round 2, 2026-10-18):** five Thai phrases added to the obligation list and Thai-space tolerance (question 2). One Thai string changed: `zakatPlanningHelpRestrictedOrDisputed` (row in P1 below). Current hashes: `app_th.arb` `373ed2bc561c685e31686578f18c07e11ea2367462dcecba1b57620e3dd34077`, `app_en.arb` `03f9590965771fb1bea683b701316d477a22e4a1597a40f7b3dad6fefc70b60f` (both also include the 005 reports keys and the new 002 `fxCurrencyPending` placeholder `…`).

**Status:** not reviewed. The Thai text was written by the developer (not a native speaker review). No native Thai speaker has reviewed any planning string. This is the deferred human gate T026 (D-15, D-16); T026 stays unchecked. Record the reviewer as a role (for example "native Thai speaker, Muslim, finance-literate, not on the build team").

## How to review

Follow the procedure of the 002 sheet ([../../002-core-ledger/validation/thai-string-review.md](../../002-core-ledger/validation/thai-string-review.md), "How to review"): read each Thai string next to its English source and on the screen; record `OK`, `Change → <new Thai>` or `Question` in the Verdict column of a copy of this file, not in the ARB. A wording change belongs to the owning presentation task and needs `flutter gen-l10n`, the widget tests in `test/presentation/zakat_planning_test.dart` and `test/release_scope_test.dart` rerun. **Every P0 row must be reviewed before any usability session (T027).**

## Cross-cutting questions (answer once)

1. **Planning terms.** Thai uses นิศอบ (nisab), ฮาวล์ (hawl) and ครบรอบปี / วันครบรอบปี (anniversary). The release-scope test allows only นิศอบ, นิสาบ, ฮาวล์, ฮัวล์ and ครบรอบ inside the namespace. Are these the terms Thai Muslim readers use? If another spelling is preferred, the release-scope `_planningTerms` and `_forbiddenWording` lists change with it (a reviewed release-scope change, T024).
2. **Obligation-claim list (release-scope rules 1 and 3).** The Thai phrases the test rejects, after removing zero-width characters and collapsing whitespace and dashes, in every planning string except the three labels **and, since the T024 review, in every non-planning string** (including the 005 inbox, backup and restore strings) except two pinned negated disclaimers (`noCalculationNotice`, `selectionExplanation`, below):
   - T015 list: คุณต้องจ่าย, ต้องจ่าย, ต้องชำระ, ค้างจ่าย, ค้างชำระ, จ่ายทันที, ชำระทันที, จ่ายครบ, ชำระครบ, ได้รับการยอมรับ, ได้รับการรับรอง, รับรองแล้ว, ภาระ, หนี้.
   - Added by the T024 review: ควรจ่าย, ควรชำระ, ต้องออก, ออกซะกาต, ครบกำหนด, กำหนดจ่าย, วาญิบ, วาจิบ, ฟัรฎู, ค้าง (any use, which covers ยอดค้าง), ครบถ้วน within 20 characters after จ่าย / ชำระ / ออก (for example จ่ายซะกาตแล้วครบถ้วน), ชำระเรียบร้อย, and จ่าย or ชำระ directly followed by an amount (a digit, ฿ or a `{placeholder}`, optionally after one space).
   - ครบกำหนด was also added to the global forbidden wording (no string used it).
   - Added by the T024 round 2 review: ถึงเวลาจ่าย, ถึงเวลาชำระ, ต้องให้, ต้องบริจาค, ฟัรดู (spelling variant of ฟัรฎู). Since round 2 a space (or no-break space) between two Thai characters is also removed before matching, so ต้อง จ่าย and ควร ชำระ are rejected like ต้องจ่าย and ควรชำระ; this joins Thai phrases across their separating space, which no current string trips.

   Questions for the reviewer: are there other common ways to say "you owe", "must pay", "pay now", "due", "settled", "accepted by", "obligatory" or "certified obligation" that must be added? Is any listed phrase too broad (ค้าง and ต้องออก in particular: no current string uses them, but "ต้องออกจากแอป" or "ค้างอยู่" in a future non-planning string would be rejected and need rewording)? The English list is in `apps/mobile/test/support/scope_wording.dart`.
3. **Labels.** The provisional label says ประมาณการเพื่อการวางแผนแบบชั่วคราว — ไม่ใช่คำวินิจฉัยทางศาสนา และไม่ใช่ภาระที่ได้รับการรับรอง. Does "ภาระที่ได้รับการรับรอง" carry "certified obligation" without sounding like the user owes something? The three label texts are fixed in `test/release_scope_test.dart`; a change updates the test with them.
4. **Zakat spelling** (open from 002): ซะกาต is used throughout. Keep one spelling.
5. **Hijri month names and "ฮ.ศ."** (`zakatPlanningHijriMonth1`–`12`, `zakatPlanningHijriDate`): check the transliterations used by Thai Muslim calendars (for example ชะอ์บาน, ซุลฮิจญะฮ์).
6. **`dueProvisional`** reads ประมาณการชั่วคราว (English "Provisional estimate", D-16). Is it free of any "due" or "must pay" reading?
7. **Payments.** `zakatPlanningPaymentsIntro` must say a payment is the user's own note, not proof of distribution or receipt; `zakatPlanningRemaining` must never read as an amount still owed.

## Changed 002 key

| Key | English source | Thai (current) | Reviewer question | Verdict |
|---|---|---|---|---|
| `noCalculationNotice` | Ledger screens only record what you enter. Zakat planning is provisional and does not decide what is zakatable. | หน้าบัญชีเงินบันทึกเฉพาะสิ่งที่คุณกรอก การวางแผนซะกาตเป็นเพียงการประมาณการชั่วคราว และไม่ได้ตัดสินว่าทรัพย์สินใดต้องจ่ายซะกาต | Revised by 004 T015 so it stays true now that planning exists. "ต้องจ่ายซะกาต" here is a negated scope statement ("does not decide what is zakatable"). Since the T024 review the obligation list applies outside the namespace too; this Thai text and the 002 `selectionExplanation` (นี่เป็นการเลือกของคุณเอง ไม่ใช่การวินิจฉัยว่าทรัพย์สินใดต้องจ่ายซะกาต) are the only exemptions, pinned to their exact text in `test/release_scope_test.dart`. Does "ต้องจ่ายซะกาต" read as negated in both? A reworded text that avoids ต้องจ่าย (for example "…ว่าทรัพย์สินใดเข้าข่ายซะกาต") would remove the exemption. | | |

## P0: scope, labels, status and money meaning (44 keys)

| Key | English source | Thai (current) | Verdict |
|---|---|---|---|
| `zakatPlanningEntryTitle` | Zakat planning | วางแผนซะกาต | |
| `zakatPlanningEntrySubtitle` | Provisional estimates from the amounts you select | ประมาณการชั่วคราวจากจำนวนเงินที่คุณเลือก | |
| `zakatPlanningBannerTitle` | Provisional · Unapproved policy | ชั่วคราว · นโยบายที่ยังไม่อนุมัติ | |
| `zakatPlanningSelectedScopeLabel` | Based on the assets and amounts you selected. | อิงจากทรัพย์สินและจำนวนเงินที่คุณเลือก | |
| `zakatPlanningProvisionalLabel` | Provisional planning estimate — not a ruling and not a certified obligation. | ประมาณการเพื่อการวางแผนแบบชั่วคราว — ไม่ใช่คำวินิจฉัยทางศาสนา และไม่ใช่ภาระที่ได้รับการรับรอง | |
| `zakatPlanningUnapprovedPolicyLabel` | Policy {policyId}: not approved by a qualified Shafi'i reviewer. | นโยบาย {policyId}: ยังไม่ได้รับการอนุมัติจากผู้ทรงคุณวุฒิในมัซฮับชาฟิอี | |
| `zakatPlanningDisabledExplanation` | Zakat planning is turned off in this build because its policy has not been approved by a qualified Shafi'i reviewer. Your ledger works as usual. | การวางแผนซะกาตปิดอยู่ในรุ่นนี้ เพราะนโยบายยังไม่ได้รับการอนุมัติจากผู้ทรงคุณวุฒิในมัซฮับชาฟิอี บัญชีเงินของคุณยังใช้งานได้ตามปกติ | |
| `zakatPlanningTaskAnniversaryReached` | Anniversary reached—review values | ครบรอบปีแล้ว—ตรวจทานมูลค่า | |
| `zakatPlanningStatusBelowNisab` | Below nisab | ต่ำกว่านิศอบ | |
| `zakatPlanningStatusHawlRunning` | Hawl running | อยู่ระหว่างนับฮาวล์ | |
| `zakatPlanningStatusAnniversaryReached` | Anniversary reached | ครบรอบปีแล้ว | |
| `zakatPlanningStatusNeedsReview` | Needs review | ต้องตรวจทาน | |
| `zakatPlanningResultProvisional` | Provisional estimate | ประมาณการชั่วคราว | |
| `zakatPlanningResultNone` | No estimate yet | ยังไม่มีประมาณการ | |
| `zakatPlanningAmountIllustrative` | Illustrative — needs review | ตัวอย่างประกอบ — ต้องตรวจทาน | |
| `zakatPlanningAmountNone` | No amount | ไม่มีจำนวนเงิน | |
| `zakatPlanningEvidenceSupportedByRecords` | Supported by records | มีบันทึกรองรับ | |
| `zakatPlanningEvidenceUserAttested` | User-attested | ผู้ใช้ยืนยันเอง | |
| `zakatPlanningEvidenceEstimated` | Estimated | ประมาณเอา | |
| `zakatPlanningEvidenceIncomplete` | Incomplete | ข้อมูลไม่ครบ | |
| `zakatPlanningEventInterruption` | Hawl interrupted | ฮาวล์ขาดช่วง | |
| `zakatPlanningEventReachedAnniversary` | Anniversary reached | ถึงวันครบรอบปีแล้ว | |
| `zakatPlanningEventStart` | Hawl start | เริ่มนับฮาวล์ | |
| `zakatPlanningEventProjectedAnniversary` | Projected anniversary (provisional) | วันครบรอบปีที่คาดไว้ (ชั่วคราว) | |
| `zakatPlanningHijriDate` | {day} {month} {year} AH | {day} {month} {year} ฮ.ศ. | |
| `zakatPlanningThreshold` | Nisab threshold: {amount} | เกณฑ์นิศอบ: {amount} | |
| `zakatPlanningUnobservedPrices` | Price movements between the gold prices you entered were not assessed. | ไม่ได้ประเมินความเคลื่อนไหวของราคาระหว่างราคาทองที่คุณกรอก | |
| `zakatPlanningUnitFineGram` | Gram of fine gold (99.99%) | กรัมของทองคำบริสุทธิ์ (99.99%) | |
| `zakatPlanningUnitThaiBar` | Baht-weight of 96.5% gold bar (15.244 g) | บาททองคำแท่ง 96.5% (15.244 กรัม) | |
| `zakatPlanningOrnamentWarning` | Use a bar price. Don't enter an ornament (jewellery) price as a bar price. | โปรดใช้ราคาทองคำแท่ง อย่ากรอกราคาทองรูปพรรณเป็นราคาทองคำแท่ง | |
| `zakatPlanningThresholdPreview` | Nisab threshold on {date}: {amount} (85 g of fine gold) | เกณฑ์นิศอบวันที่ {date}: {amount} (ทองคำบริสุทธิ์ 85 กรัม) | |
| `zakatPlanningStartQuestion` | Do you know when the amount you selected first reached nisab? | คุณทราบหรือไม่ว่าจำนวนเงินที่คุณเลือกถึงนิศอบครั้งแรกเมื่อใด | |
| `zakatPlanningWithdrawKeeps` | Earlier versions stay in the history. Interruptions found in your records are never removed. | ฉบับก่อนหน้ายังอยู่ในประวัติ และการขาดช่วงที่พบในบันทึกจะไม่ถูกลบ | |
| `zakatPlanningFormulaBaseTimesRate` | {base} × {rate} = {amount} | {base} × {rate} = {amount} | |
| `zakatPlanningPolicyLine` | Policy {policyId} (unapproved) | นโยบาย {policyId} (ยังไม่อนุมัติ) | |
| `zakatPlanningPreviewBody` | It is saved exactly as shown. Later records never change it. | จะบันทึกตามที่แสดงทุกประการ บันทึกที่เพิ่มภายหลังจะไม่เปลี่ยนประมาณการนี้ | |
| `zakatPlanningAllocated` | Payments you allocated: {amount} | การจ่ายที่คุณจัดสรร: {amount} | |
| `zakatPlanningRemaining` | Remaining after your allocations: {amount} (provisional) | คงเหลือหลังการจัดสรรของคุณ: {amount} (ชั่วคราว) | |
| `zakatPlanningAllocatedMore` | You allocated {amount} more than the estimate (provisional) | คุณจัดสรรมากกว่าประมาณการ {amount} (ชั่วคราว) | |
| `zakatPlanningPaymentsIntro` | Record what you paid. A payment is your own note; it is not proof that zakat was distributed or received. | บันทึกสิ่งที่คุณจ่าย การจ่ายเป็นบันทึกของคุณเอง ไม่ใช่หลักฐานว่ามีการแจกจ่ายหรือมีผู้รับซะกาตแล้ว | |
| `zakatPlanningNotReflected` | Not reflected in your balances | ไม่ได้สะท้อนในยอดคงเหลือของคุณ | |
| `zakatPlanningReflected` | Recorded as spending in your ledger | บันทึกเป็นรายจ่ายในบัญชีเงินแล้ว | |
| `zakatPlanningAdvanceNote` | This payment is dated before the anniversary. It stays unallocated unless you confirm, and the allocation then needs review. | การจ่ายนี้ลงวันที่ก่อนวันครบรอบปี จะไม่ถูกจัดสรรจนกว่าคุณจะยืนยัน และการจัดสรรนั้นต้องตรวจทาน | |
| `zakatPlanningForeignCurrency` | No saved estimate is in {currency}, and no conversion rule is approved, so this payment can't be allocated. | ไม่มีประมาณการที่บันทึกไว้ในสกุล {currency} และยังไม่มีกฎการแปลงสกุลเงินที่อนุมัติ จึงจัดสรรการจ่ายนี้ไม่ได้ | |

## P1: reasons, help, errors and live-region text (61 keys)

| Key | English source | Thai (current) | Verdict |
|---|---|---|---|
| `zakatPlanningUnavailable` | Zakat planning is unavailable right now (code: {code}). Your ledger keeps working. | ขณะนี้ใช้การวางแผนซะกาตไม่ได้ (รหัส: {code}) บัญชีเงินของคุณยังใช้งานได้ตามปกติ | |
| `zakatPlanningUpdating` | Updating with your latest records… | กำลังปรับปรุงตามบันทึกล่าสุดของคุณ… | |
| `zakatPlanningReasonsHeading` | What needs review | สิ่งที่ต้องตรวจทาน | |
| `zakatPlanningWhatHelps` | What would help: {help} | สิ่งที่ช่วยได้: {help} | |
| `zakatPlanningReasonStartUnknown` | Start unknown | ไม่ทราบวันเริ่มต้น | |
| `zakatPlanningHelpStartUnknown` | Your first record already meets nisab, so your records don't show when it started. Tell us when the amount you selected first reached nisab, or record earlier history. | บันทึกแรกของคุณถึงนิศอบอยู่แล้ว บันทึกจึงไม่แสดงว่าเริ่มเมื่อใด โปรดระบุว่าจำนวนเงินที่คุณเลือกถึงนิศอบครั้งแรกเมื่อใด หรือบันทึกประวัติก่อนหน้า | |
| `zakatPlanningReasonMissingBenchmark` | No gold price within 30 days | ไม่มีราคาทองภายใน 30 วัน | |
| `zakatPlanningHelpMissingBenchmark` | Enter a dated gold price from the 30 days before this date. | โปรดกรอกราคาทองที่ระบุวันที่ ภายใน 30 วันก่อนวันที่นี้ | |
| `zakatPlanningReasonMissingFxRate` | Exchange rate missing | ไม่มีอัตราแลกเปลี่ยน | |
| `zakatPlanningHelpMissingFxRate` | Enter an exchange rate dated the same day for the foreign-currency amount. | โปรดกรอกอัตราแลกเปลี่ยนของวันเดียวกันสำหรับจำนวนเงินสกุลต่างประเทศ | |
| `zakatPlanningReasonUndecidedSelection` | Selection not decided | ยังไม่ได้เลือก | |
| `zakatPlanningHelpUndecidedSelection` | Decide whether this account counts, from the scope history. | โปรดเลือกว่าจะนับบัญชีนี้หรือไม่ จากหน้าประวัติขอบเขต | |
| `zakatPlanningReasonStaleSelection` | Specified amount may be out of date | จำนวนที่ระบุอาจไม่เป็นปัจจุบัน | |
| `zakatPlanningHelpStaleSelection` | The balance changed after you specified an amount. Confirm the amount again. | ยอดคงเหลือเปลี่ยนหลังจากที่คุณระบุจำนวน โปรดยืนยันจำนวนอีกครั้ง | |
| `zakatPlanningReasonScopeChangeOnly` | Changed only by your selection | เปลี่ยนเพราะการเลือกของคุณเท่านั้น | |
| `zakatPlanningHelpScopeChangeOnly` | The comparison changed only because you changed what counts. Check that this matches your money. | ผลเปรียบเทียบเปลี่ยนเพียงเพราะคุณเปลี่ยนสิ่งที่นับรวม โปรดตรวจว่าตรงกับเงินของคุณจริง | |
| `zakatPlanningReasonIncompleteTransfer` | Transfer not completed | การโอนยังไม่ครบ | |
| `zakatPlanningHelpIncompleteTransfer` | A transfer has an untracked side. Link it, or say where the money went. | การโอนมีฝั่งที่ไม่ได้ติดตาม โปรดเชื่อมโยง หรือระบุว่าเงินไปที่ใด | |
| `zakatPlanningReasonDeclaredInvestment` | Includes declared investments | รวมการลงทุนที่แจ้งไว้ | |
| `zakatPlanningHelpDeclaredInvestment` | Investment values are your own estimates. Record a dated valuation to check them. | มูลค่าการลงทุนเป็นค่าที่คุณประเมินเอง โปรดบันทึกมูลค่าที่ระบุวันที่เพื่อตรวจสอบ | |
| `zakatPlanningReasonBenchmarkOnlyCrossing` | Changed only by the gold price | เปลี่ยนเพราะราคาทองเท่านั้น | |
| `zakatPlanningHelpBenchmarkOnlyCrossing` | Only the gold price moved the comparison. Check the prices entered around this date. | มีเพียงราคาทองที่ทำให้ผลเปรียบเทียบเปลี่ยน โปรดตรวจราคาที่กรอกไว้ในช่วงวันที่นี้ | |
| `zakatPlanningReasonFxOnlyCrossing` | Changed only by the exchange rate | เปลี่ยนเพราะอัตราแลกเปลี่ยนเท่านั้น | |
| `zakatPlanningHelpFxOnlyCrossing` | Only an exchange rate moved the comparison. Check the rates entered around this date. | มีเพียงอัตราแลกเปลี่ยนที่ทำให้ผลเปรียบเทียบเปลี่ยน โปรดตรวจอัตราที่กรอกไว้ในช่วงวันที่นี้ | |
| `zakatPlanningReasonAdjustmentTiming` | Valuation timing | จังหวะเวลาของการประเมินมูลค่า | |
| `zakatPlanningHelpAdjustmentTiming` | A valuation changed the base. Record when the value actually changed. | การประเมินมูลค่าทำให้ฐานเปลี่ยน โปรดบันทึกว่ามูลค่าเปลี่ยนจริงเมื่อใด | |
| `zakatPlanningReasonRestrictedOrDisputed` | Restricted or disputed money | เงินที่ถูกจำกัดหรือมีข้อพิพาท | |
| `zakatPlanningHelpRestrictedOrDisputed` | Some money is restricted or disputed. A reviewer needs to decide how it counts. | เงินบางส่วนถูกจำกัดหรือมีข้อพิพาท ผู้ตรวจทานต้องพิจารณาว่าควรนับอย่างไร (T024 round 2: was …ต้องให้ผู้ตรวจทานพิจารณา…; ต้องให้ is now on the obligation list because it also reads "must give"; the subject now comes first, "the reviewer must decide", with the same meaning) | |
| `zakatPlanningReasonChronologyUnknown` | Order within the day unknown | ไม่ทราบลำดับภายในวัน | |
| `zakatPlanningHelpChronologyUnknown` | Several entries share a date and their order could change the result. Add the time of each entry. | มีหลายรายการในวันเดียวกันและลำดับอาจเปลี่ยนผล โปรดเพิ่มเวลาของแต่ละรายการ | |
| `zakatPlanningReasonAssertionConflict` | Your start date conflicts with your records | วันเริ่มต้นที่คุณระบุขัดกับบันทึกของคุณ | |
| `zakatPlanningHelpAssertionConflict` | Your records show a point below nisab after the date you gave. Check both, then revise or withdraw your start date. | บันทึกแสดงจุดที่ต่ำกว่านิศอบหลังวันที่คุณระบุ โปรดตรวจทั้งสองอย่าง แล้วแก้ไขหรือถอนวันเริ่มต้น | |
| `zakatPlanningReasonUnsupportedTransition` | A record can't be used here | มีรายการที่ใช้ในที่นี้ไม่ได้ | |
| `zakatPlanningHelpUnsupportedTransition` | This kind of record has no reviewed planning rule yet. Check the record's history. | รายการประเภทนี้ยังไม่มีกฎการวางแผนที่ผ่านการตรวจ โปรดตรวจประวัติของรายการ | |
| `zakatPlanningReasonNegativeBalance` | Negative balance | ยอดคงเหลือติดลบ | |
| `zakatPlanningHelpNegativeBalance` | A selected balance is below zero and is not deducted. Check the account's records. | ยอดที่เลือกต่ำกว่าศูนย์และจะไม่ถูกนำมาหัก โปรดตรวจบันทึกของบัญชี | |
| `zakatPlanningReasonAnniversaryBeforeRecords` | Anniversary before your first record | ครบรอบปีก่อนบันทึกแรก | |
| `zakatPlanningHelpAnniversaryBeforeRecords` | The anniversary of your start date falls before your records begin, so it can't be checked. Record earlier history. | วันครบรอบปีของวันเริ่มต้นอยู่ก่อนบันทึกแรกของคุณ จึงตรวจสอบไม่ได้ โปรดบันทึกประวัติก่อนหน้า | |
| `zakatPlanningReasonConflictingFxRates` | Conflicting exchange rates | อัตราแลกเปลี่ยนขัดกัน | |
| `zakatPlanningHelpConflictingFxRates` | More than one rate is recorded for this day. Keep one. | มีอัตราแลกเปลี่ยนมากกว่าหนึ่งอัตราในวันนี้ โปรดเก็บไว้เพียงอัตราเดียว | |
| `zakatPlanningIssueRepresentationUnresolved` | Portfolio view not chosen | ยังไม่ได้เลือกมุมมองพอร์ต | |
| `zakatPlanningHelpRepresentationUnresolved` | Choose whether a portfolio counts as its total or its holdings, and reconcile a switch. | โปรดเลือกว่าพอร์ตนับเป็นยอดรวมหรือรายการถือครอง และกระทบยอดเมื่อสลับ | |
| `zakatPlanningIssueLedgerReviewOpen` | Ledger item to review | มีรายการในบัญชีเงินที่ต้องตรวจทาน | |
| `zakatPlanningHelpLedgerReviewOpen` | A counted account has an open review item, such as an unknown balance. Resolve it in the ledger. | บัญชีที่นับรวมมีรายการที่ต้องตรวจทาน เช่น ไม่ทราบยอดคงเหลือ โปรดแก้ไขในบัญชีเงิน | |
| `zakatPlanningIssueDateOutOfRange` | Date outside the supported calendar range | วันที่อยู่นอกช่วงปฏิทินที่รองรับ | |
| `zakatPlanningHelpDateOutOfRange` | Use dates from 1900 to 2199. | โปรดใช้วันที่ระหว่างปี 1900 ถึง 2199 | |
| `zakatPlanningIssueUnmappedOperation` | A record has no planning rule | มีรายการที่ยังไม่มีกฎการวางแผน | |
| `zakatPlanningHelpUnmappedOperation` | This kind of record can't be expressed in the planning input. Check the record's history. | รายการประเภทนี้แสดงในข้อมูลสำหรับวางแผนไม่ได้ โปรดตรวจประวัติของรายการ | |
| `zakatPlanningIssueAnniversaryValueUnconfirmed` | Investment value not confirmed for this date | ยังไม่ได้ยืนยันมูลค่าการลงทุนของวันที่นี้ | |
| `zakatPlanningHelpAnniversaryValueUnconfirmed` | Record a value for this date, or confirm that the recorded value stands. | โปรดบันทึกมูลค่าของวันที่นี้ หรือยืนยันว่ามูลค่าที่บันทึกไว้ยังใช้ได้ | |
| `zakatPlanningIssuePolicyUnknownToBuild` | Policy version not known to this build | แอปรุ่นนี้ไม่รู้จักนโยบายฉบับนี้ | |
| `zakatPlanningHelpPolicyUnknownToBuild` | This estimate is shown as it was saved and is not evaluated again. | ประมาณการนี้แสดงตามที่บันทึกไว้และจะไม่ถูกประเมินใหม่ | |
| `zakatPlanningReasonLabel` | Reason | เหตุผล | |
| `zakatPlanningReasonRequired` | Give a reason. | โปรดระบุเหตุผล | |
| `zakatPlanningPriceFutureDate` | The price date can't be in the future. | วันที่ของราคาต้องไม่อยู่ในอนาคต | |
| `zakatPlanningPriceDateInvalid` | Use a date that has no other price in use. | โปรดใช้วันที่ที่ยังไม่มีราคาอื่นใช้อยู่ | |
| `zakatPlanningUnitRequired` | Choose the unit of the price. | โปรดเลือกหน่วยของราคา | |
| `zakatPlanningHijriInvalid` | Not a Hijri date in the supported range. | ไม่ใช่วันที่ฮิจเราะห์ในช่วงที่รองรับ | |
| `zakatPlanningStaleReload` | Your records changed after this review, so nothing was saved. Reload the review and check it again. | บันทึกของคุณเปลี่ยนหลังการตรวจทานนี้ จึงยังไม่ได้บันทึกสิ่งใด โปรดโหลดการตรวจทานใหม่และตรวจอีกครั้ง | |
| `zakatPlanningLinkedVoided` | Linked spending was voided | รายจ่ายที่เชื่อมไว้ถูกยกเลิกแล้ว | |
| `zakatPlanningAdvanceRequired` | Confirm the allocation of a payment dated before the anniversary. | โปรดยืนยันการจัดสรรการจ่ายที่ลงวันที่ก่อนวันครบรอบปี | |

## P2: labels, headings, buttons and month names (185 keys)

| Key | English source | Thai (current) | Verdict |
|---|---|---|---|
| `zakatPlanningTitle` | Zakat planning | วางแผนซะกาต | |
| `zakatPlanningAsOf` | As of {date} | ณ วันที่ {date} | |
| `zakatPlanningHomeIntro` | Plan with the history you recorded. Every figure here is a provisional planning estimate. | วางแผนจากประวัติที่คุณบันทึกไว้ ตัวเลขทุกตัวในส่วนนี้เป็นประมาณการเพื่อการวางแผนแบบชั่วคราว | |
| `zakatPlanningTasksHeading` | To do | สิ่งที่ต้องทำ | |
| `zakatPlanningTrackingIndicator` | Tracking: {status} | การติดตาม: {status} | |
| `zakatPlanningEvidenceIndicator` | Evidence: {evidence} | หลักฐาน: {evidence} | |
| `zakatPlanningResultIndicator` | Result: {result} | ผลการประเมิน: {result} | |
| `zakatPlanningEvidenceNone` | Not available | ไม่มีข้อมูล | |
| `zakatPlanningClassification` | Comparison: {classification} | ผลเปรียบเทียบ: {classification} | |
| `zakatPlanningClassificationBelow` | Below the threshold | ต่ำกว่าเกณฑ์ | |
| `zakatPlanningClassificationMeets` | Meets the threshold | ถึงเกณฑ์ | |
| `zakatPlanningClassificationUnknown` | Can't be compared | เปรียบเทียบไม่ได้ | |
| `zakatPlanningClassificationAmbiguous` | Unclear within the day | ไม่ชัดเจนภายในวัน | |
| `zakatPlanningEventReview` | Point to review | จุดที่ต้องตรวจทาน | |
| `zakatPlanningHijriMonth1` | Muharram | มุฮัรรอม | |
| `zakatPlanningHijriMonth2` | Safar | ซอฟัร | |
| `zakatPlanningHijriMonth3` | Rabi al-Awwal | รอบีอุลเอาวัล | |
| `zakatPlanningHijriMonth4` | Rabi al-Thani | รอบีอุษษานี | |
| `zakatPlanningHijriMonth5` | Jumada al-Awwal | ญุมาดัลอูลา | |
| `zakatPlanningHijriMonth6` | Jumada al-Thani | ญุมาดัษษานี | |
| `zakatPlanningHijriMonth7` | Rajab | รอญับ | |
| `zakatPlanningHijriMonth8` | Shaban | ชะอ์บาน | |
| `zakatPlanningHijriMonth9` | Ramadan | รอมฎอน | |
| `zakatPlanningHijriMonth10` | Shawwal | เชาวาล | |
| `zakatPlanningHijriMonth11` | Dhu al-Qadah | ซุลเกาะอ์ดะฮ์ | |
| `zakatPlanningHijriMonth12` | Dhu al-Hijjah | ซุลฮิจญะฮ์ | |
| `zakatPlanningDualDate` | {gregorian} · {hijri} | {gregorian} · {hijri} | |
| `zakatPlanningConvention` | Hijri calendar: {conventionId} | ปฏิทินฮิจเราะห์: {conventionId} | |
| `zakatPlanningTimelineTitle` | Timeline and comparisons | ไทม์ไลน์และการเปรียบเทียบ | |
| `zakatPlanningEventsHeading` | Hawl timeline | ไทม์ไลน์ฮาวล์ | |
| `zakatPlanningNoEvents` | No hawl start in your records yet. | ยังไม่มีการเริ่มนับฮาวล์ในบันทึกของคุณ | |
| `zakatPlanningPointsHeading` | Comparisons with nisab | การเปรียบเทียบกับนิศอบ | |
| `zakatPlanningNoPoints` | No comparison points yet. | ยังไม่มีจุดเปรียบเทียบ | |
| `zakatPlanningSelectedBase` | Selected base: {amount} | ฐานที่เลือก: {amount} | |
| `zakatPlanningKnownSubtotal` | Known subtotal only: {amount} | ทราบเพียงยอดย่อย: {amount} | |
| `zakatPlanningUnconverted` | Not converted: {amounts} | ยังไม่ได้แปลงสกุลเงิน: {amounts} | |
| `zakatPlanningBaseUnknown` | Selected base unknown | ไม่ทราบฐานที่เลือก | |
| `zakatPlanningThresholdMissing` | No nisab threshold: enter a dated gold price | ไม่มีเกณฑ์นิศอบ: โปรดกรอกราคาทองที่ระบุวันที่ | |
| `zakatPlanningBenchmarkUsed` | Gold price of {date}, {days} days old | ราคาทองวันที่ {date} อายุ {days} วัน | |
| `zakatPlanningEnterFxAction` | Enter an exchange rate | กรอกอัตราแลกเปลี่ยน | |
| `zakatPlanningAccountsHeading` | Accounts not fully counted | บัญชีที่ไม่ได้นับเต็มจำนวน | |
| `zakatPlanningAccountExcluded` | {name}: excluded | {name}: ไม่นับรวม | |
| `zakatPlanningAccountUndecided` | {name}: not decided | {name}: ยังไม่ได้เลือก | |
| `zakatPlanningAccountStale` | {name}: specified amount may be out of date | {name}: จำนวนที่ระบุอาจไม่เป็นปัจจุบัน | |
| `zakatPlanningAccountsAllCounted` | Every account counts as you selected. | ทุกบัญชีนับตามที่คุณเลือก | |
| `zakatPlanningSavedOn` | Saved for {date}: {amount} | บันทึกไว้สำหรับวันที่ {date}: {amount} | |
| `zakatPlanningPricesTitle` | Gold prices | ราคาทอง | |
| `zakatPlanningScopeTitle` | Scope history | ประวัติขอบเขต | |
| `zakatPlanningStartDateTitle` | Start date | วันเริ่มต้น | |
| `zakatPlanningEstimatesTitle` | Saved estimates | ประมาณการที่บันทึกไว้ | |
| `zakatPlanningPaymentsTitle` | Payments | การจ่าย | |
| `zakatPlanningReviewTitle` | Anniversary review | ตรวจทานวันครบรอบปี | |
| `zakatPlanningPricesIntro` | Enter the gold price you looked up, with its date and source. Prices are never fetched or filled in for you. | กรอกราคาทองที่คุณตรวจดู พร้อมวันที่และแหล่งที่มา แอปไม่ดึงหรือเติมราคาให้ | |
| `zakatPlanningPriceNewHeading` | New gold price | ราคาทองใหม่ | |
| `zakatPlanningPriceReplaceHeading` | Replace the price of {date} | แทนที่ราคาของวันที่ {date} | |
| `zakatPlanningPriceUnitHeading` | Price quoted per | ราคาต่อหน่วย | |
| `zakatPlanningUnitShortFineGram` | gram of fine gold | กรัมทองคำบริสุทธิ์ | |
| `zakatPlanningUnitShortThaiBar` | baht-weight of 96.5% bar | บาททองคำแท่ง 96.5% | |
| `zakatPlanningPriceLabel` | Price | ราคา | |
| `zakatPlanningPriceSourceLabel` | Source (where you saw this price) | แหล่งที่มา (ที่ที่คุณเห็นราคานี้) | |
| `zakatPlanningSavePriceAction` | Save price | บันทึกราคา | |
| `zakatPlanningReplaceAction` | Replace | แทนที่ | |
| `zakatPlanningRetireAction` | Retire | เลิกใช้ | |
| `zakatPlanningRetireTitle` | Retire this price? | เลิกใช้ราคานี้หรือไม่ | |
| `zakatPlanningRetireBody` | It stays in the history and no longer counts. | ราคานี้ยังอยู่ในประวัติ แต่จะไม่ถูกนำมาใช้อีก | |
| `zakatPlanningCancelAction` | Cancel | ยกเลิก | |
| `zakatPlanningPriceHistoryHeading` | Price history | ประวัติราคา | |
| `zakatPlanningPriceLine` | {date}: {price} per {unit} | {date}: {price} ต่อ{unit} | |
| `zakatPlanningPriceSource` | Source: {source} | แหล่งที่มา: {source} | |
| `zakatPlanningInUse` | In use | ใช้อยู่ | |
| `zakatPlanningReplaced` | Replaced: {reason} | ถูกแทนที่: {reason} | |
| `zakatPlanningRetired` | Retired: {reason} | เลิกใช้: {reason} | |
| `zakatPlanningNoPrices` | No gold price entered yet. | ยังไม่ได้กรอกราคาทอง | |
| `zakatPlanningSaved` | Saved. | บันทึกแล้ว | |
| `zakatPlanningScopeIntro` | Dated choices of what counts. Change them in the ledger's selection editor; planning keeps no copy. | ตัวเลือกที่ระบุวันที่ว่านับอะไรบ้าง แก้ไขได้ที่หน้าการเลือกของบัญชีเงิน การวางแผนไม่เก็บสำเนาไว้ | |
| `zakatPlanningScopeLine` | From {date}: {mode} | ตั้งแต่ {date}: {mode} | |
| `zakatPlanningScopeSpecified` | From {date}: specified {amount} | ตั้งแต่ {date}: ระบุ {amount} | |
| `zakatPlanningScopeRationale` | Why: {rationale} | เหตุผล: {rationale} | |
| `zakatPlanningScopeCurrent` | Applies today | ใช้อยู่วันนี้ | |
| `zakatPlanningScopeNone` | No selection yet | ยังไม่มีการเลือก | |
| `zakatPlanningFreshnessFresh` | Specified amount is up to date | จำนวนที่ระบุเป็นปัจจุบัน | |
| `zakatPlanningFreshnessStale` | Specified amount may be out of date | จำนวนที่ระบุอาจไม่เป็นปัจจุบัน | |
| `zakatPlanningEditSelectionAction` | Change selection | เปลี่ยนการเลือก | |
| `zakatPlanningNoAccounts` | No accounts yet. | ยังไม่มีบัญชี | |
| `zakatPlanningRecordsStartHeading` | Start found in your records | วันเริ่มต้นที่พบในบันทึก | |
| `zakatPlanningInferredStart` | From your records | จากบันทึกของคุณ | |
| `zakatPlanningInferredNone` | Your records don't show a start. | บันทึกของคุณไม่แสดงวันเริ่มต้น | |
| `zakatPlanningYourStartHeading` | Your start date | วันเริ่มต้นที่คุณระบุ | |
| `zakatPlanningAssertionNone` | You haven't given a start date. | คุณยังไม่ได้ระบุวันเริ่มต้น | |
| `zakatPlanningAssertionExact` | Known date: {date} | วันที่ทราบ: {date} | |
| `zakatPlanningAssertionRange` | Between {from} and {to} | ระหว่าง {from} ถึง {to} | |
| `zakatPlanningAssertionSource` | How you know: {source} | ที่มา: {source} | |
| `zakatPlanningAssertionReason` | Reason: {reason} | เหตุผล: {reason} | |
| `zakatPlanningAssertionSuperseded` | Revised later | แก้ไขภายหลัง | |
| `zakatPlanningSourceRecorded` | Records I have | บันทึกที่ฉันมี | |
| `zakatPlanningSourceRecollection` | My recollection | ความทรงจำของฉัน | |
| `zakatPlanningSourceEstimate` | An estimate | การประมาณ | |
| `zakatPlanningWindow` | Projected anniversary window (provisional): {from} to {to} | ช่วงวันครบรอบปีที่คาดไว้ (ชั่วคราว): {from} ถึง {to} | |
| `zakatPlanningConflictRecord` | Conflicting record: below nisab on | บันทึกที่ขัดกัน: ต่ำกว่านิศอบในวันที่ | |
| `zakatPlanningKindHeading` | What do you know? | คุณทราบอะไร | |
| `zakatPlanningKindExact` | A known date | วันที่แน่นอน | |
| `zakatPlanningKindRange` | A date range | ช่วงวันที่ | |
| `zakatPlanningSourceHeading` | How do you know it? | คุณทราบได้อย่างไร | |
| `zakatPlanningCalendarHeading` | Calendar | ปฏิทิน | |
| `zakatPlanningCalendarGregorian` | Gregorian | สากล | |
| `zakatPlanningCalendarHijri` | Hijri | ฮิจเราะห์ | |
| `zakatPlanningRangeFromLabel` | Earliest date | วันที่เร็วที่สุด | |
| `zakatPlanningRangeToLabel` | Latest date | วันที่ช้าที่สุด | |
| `zakatPlanningHijriLabel` | Hijri date (year-month-day) | วันที่ฮิจเราะห์ (ปี-เดือน-วัน) | |
| `zakatPlanningHijriHelper` | For example 1447-05-29 | ตัวอย่าง 1447-05-29 | |
| `zakatPlanningHijriReadsAs` | Reads as {hijri} = {gregorian} | อ่านว่า {hijri} = {gregorian} | |
| `zakatPlanningSaveStartAction` | Save start date | บันทึกวันเริ่มต้น | |
| `zakatPlanningReviseStartAction` | Save as a revision | บันทึกเป็นฉบับแก้ไข | |
| `zakatPlanningWithdrawStartAction` | Withdraw start date | ถอนวันเริ่มต้น | |
| `zakatPlanningWithdrawStartTitle` | Withdraw your start date? | ถอนวันเริ่มต้นของคุณหรือไม่ | |
| `zakatPlanningHistoryHeading` | History | ประวัติ | |
| `zakatPlanningWithdrawn` | Withdrawn: {reason} | ถอนแล้ว: {reason} | |
| `zakatPlanningReviewIntro` | Values on the anniversary date, not today's. | มูลค่า ณ วันครบรอบปี ไม่ใช่มูลค่าวันนี้ | |
| `zakatPlanningAnniversaryOf` | Anniversary | วันครบรอบปี | |
| `zakatPlanningItemOwned` | Owned on {date}: {balance} | ที่มีอยู่ ณ วันที่ {date}: {balance} | |
| `zakatPlanningItemSelection` | Selection: {mode} | การเลือก: {mode} | |
| `zakatPlanningItemContribution` | Counts: {amount} | นับเป็น: {amount} | |
| `zakatPlanningItemNotCounted` | Not counted: {status} | ไม่นับ: {status} | |
| `zakatPlanningContributionIncluded` | Counted | นับรวม | |
| `zakatPlanningContributionExcluded` | Excluded | ไม่นับรวม | |
| `zakatPlanningContributionUndecided` | Not decided | ยังไม่ได้เลือก | |
| `zakatPlanningContributionStale` | Specified amount may be out of date | จำนวนที่ระบุอาจไม่เป็นปัจจุบัน | |
| `zakatPlanningContributionUnknown` | Balance unknown | ไม่ทราบยอดคงเหลือ | |
| `zakatPlanningContributionMissingFx` | Exchange rate missing | ไม่มีอัตราแลกเปลี่ยน | |
| `zakatPlanningItemRate` | Converted at {rate} | แปลงที่อัตรา {rate} | |
| `zakatPlanningItemLastValuation` | Last valuation: {date} | ประเมินมูลค่าล่าสุด: {date} | |
| `zakatPlanningItemNoValuation` | No valuation recorded | ยังไม่มีการประเมินมูลค่า | |
| `zakatPlanningItemObserved` | Valued on this date in your records. | มีการประเมินมูลค่าในวันที่นี้ในบันทึกของคุณ | |
| `zakatPlanningItemConfirmed` | You confirmed the recorded value for this date (user-attested). | คุณยืนยันว่ามูลค่าที่บันทึกไว้ใช้กับวันที่นี้ (ผู้ใช้ยืนยันเอง) | |
| `zakatPlanningRecordValueAction` | Record a value for this date | บันทึกมูลค่าของวันที่นี้ | |
| `zakatPlanningUseRecordedAction` | Use the recorded value | ใช้มูลค่าที่บันทึกไว้ | |
| `zakatPlanningRounded` | Rounded to the currency's smallest unit. | ปัดเศษเป็นหน่วยย่อยที่สุดของสกุลเงิน | |
| `zakatPlanningPreviewAction` | Review the estimate to save | ดูประมาณการก่อนบันทึก | |
| `zakatPlanningPreviewHeading` | Estimate to save | ประมาณการที่จะบันทึก | |
| `zakatPlanningDigest` | Inputs fingerprint: {digest} | ลายนิ้วมือของข้อมูลนำเข้า: {digest} | |
| `zakatPlanningSaveEstimateAction` | Save this estimate | บันทึกประมาณการนี้ | |
| `zakatPlanningReloadAction` | Reload | โหลดใหม่ | |
| `zakatPlanningEstimateSaved` | Estimate saved. | บันทึกประมาณการแล้ว | |
| `zakatPlanningEstimateFor` | Estimate for {date} | ประมาณการของวันที่ {date} | |
| `zakatPlanningEstimateAmount` | {kind}: {amount} | {kind}: {amount} | |
| `zakatPlanningRevisedAvailable` | A revised estimate is available | มีประมาณการฉบับปรับปรุง | |
| `zakatPlanningCauseLedgerCorrection` | A ledger record changed | รายการในบัญชีเงินเปลี่ยน | |
| `zakatPlanningCauseSelectionChange` | Your selection changed | การเลือกของคุณเปลี่ยน | |
| `zakatPlanningCauseBenchmarkChange` | A gold price changed | ราคาทองเปลี่ยน | |
| `zakatPlanningCauseFxChange` | An exchange rate changed | อัตราแลกเปลี่ยนเปลี่ยน | |
| `zakatPlanningCauseAssertionChange` | Your start date changed | วันเริ่มต้นของคุณเปลี่ยน | |
| `zakatPlanningCausePolicyVersion` | The policy version changed | ฉบับนโยบายเปลี่ยน | |
| `zakatPlanningRevisedAmount` | Revised: {amount} | ฉบับปรับปรุง: {amount} | |
| `zakatPlanningSaveRevisionAction` | Save the revision | บันทึกฉบับปรับปรุง | |
| `zakatPlanningRevises` | Revises an earlier estimate | ปรับปรุงจากประมาณการก่อนหน้า | |
| `zakatPlanningRevisedLater` | Revised later; this original stays visible | มีฉบับปรับปรุงภายหลัง ฉบับเดิมยังแสดงอยู่ | |
| `zakatPlanningWithdrawEstimateAction` | Withdraw | ถอน | |
| `zakatPlanningWithdrawEstimateTitle` | Withdraw this estimate? | ถอนประมาณการนี้หรือไม่ | |
| `zakatPlanningWithdrawEstimateBody` | It stays visible with your reason. | ประมาณการนี้ยังแสดงอยู่พร้อมเหตุผลของคุณ | |
| `zakatPlanningNoEstimates` | No saved estimates yet. | ยังไม่มีประมาณการที่บันทึกไว้ | |
| `zakatPlanningPaymentNewHeading` | New payment | การจ่ายใหม่ | |
| `zakatPlanningPaymentAmountLabel` | Amount | จำนวนเงิน | |
| `zakatPlanningPaymentCurrencyLabel` | Currency | สกุลเงิน | |
| `zakatPlanningPaymentDateLabel` | Payment date | วันที่จ่าย | |
| `zakatPlanningPaymentNoteLabel` | Note (optional) | หมายเหตุ (ไม่บังคับ) | |
| `zakatPlanningLinkHeading` | Spending in your ledger | รายจ่ายในบัญชีเงิน | |
| `zakatPlanningLinkNone` | Don't link to spending | ไม่เชื่อมกับรายจ่าย | |
| `zakatPlanningLinkExisting` | Link to spending I already recorded | เชื่อมกับรายจ่ายที่บันทึกไว้แล้ว | |
| `zakatPlanningLinkCreate` | Also record this as spending | บันทึกเป็นรายจ่ายด้วย | |
| `zakatPlanningLinkExpenseLabel` | Recorded spending | รายจ่ายที่บันทึกไว้ | |
| `zakatPlanningLinkAccountLabel` | Spend from account | จ่ายจากบัญชี | |
| `zakatPlanningNoExpenses` | No recorded spending in this currency. | ไม่มีรายจ่ายที่บันทึกไว้ในสกุลเงินนี้ | |
| `zakatPlanningDatedAmount` | {date}: {amount} | {date}: {amount} | |
| `zakatPlanningSavePaymentAction` | Save payment | บันทึกการจ่าย | |
| `zakatPlanningVoided` | Voided: {reason} | ยกเลิกแล้ว: {reason} | |
| `zakatPlanningPaymentLine` | Paid {amount} on {date} | จ่ายแล้ว {amount} วันที่ {date} (T024 review: was จ่าย {amount} วันที่ {date}, which can read as the imperative "pay {amount}"; the past-tense แล้ว makes it a record of the user's own payment) | |
| `zakatPlanningNoPayments` | No payments recorded yet. | ยังไม่มีการจ่ายที่บันทึกไว้ | |
| `zakatPlanningAllocateAction` | Allocate to a saved estimate | จัดสรรให้ประมาณการที่บันทึกไว้ | |
| `zakatPlanningAllocateHeading` | Allocate {amount} | จัดสรร {amount} | |
| `zakatPlanningAllocationAmountLabel` | Amount to allocate | จำนวนที่จัดสรร | |
| `zakatPlanningAdvanceConfirm` | Allocate it anyway (needs review) | จัดสรรอยู่ดี (ต้องตรวจทาน) | |
| `zakatPlanningNoEstimateToAllocate` | No saved estimate with an amount to allocate to. | ไม่มีประมาณการที่บันทึกไว้ซึ่งมีจำนวนเงินให้จัดสรร | |
| `zakatPlanningSaveAllocationAction` | Save allocation | บันทึกการจัดสรร | |
| `zakatPlanningAllocationLine` | Allocated {amount} to the estimate for {date} | จัดสรร {amount} ให้ประมาณการของวันที่ {date} | |
| `zakatPlanningAllocationAdvance` | Advance payment: needs review | จ่ายล่วงหน้า: ต้องตรวจทาน | |
