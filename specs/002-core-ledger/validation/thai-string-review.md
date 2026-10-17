# Thai string native-speaker review (T037 appendix, also T024)

**Snapshot:** extracted on 2026-10-11 from `apps/mobile/lib/l10n/app_th.arb` (sha256 `96addfe7e364da2c8196837a811b01bd3be9bfef6bfa423ac5f58ca7196f1de2`) and `app_en.arb` (sha256 `d3e159d1c96a05afd7f504feb084e9867659422fd5ccfea437eb93cfc0f6bb23`). 457 message keys. Thai and English files define the same keys (none missing either way). Another agent is still editing presentation strings. **Re-extract before the review session** if either hash has changed, and review only the added or changed keys against this list.

**Status:** not reviewed. No native Thai speaker has reviewed any string. A machine or developer translation is not a review. Record the reviewer as a role here (for example "native Thai speaker, finance-literate, not on the build team"). Record their name only if they agree; keep it outside the repository if they prefer.

## How to review

1. Read each Thai string next to its English source **and on the device** (the same screen in the T037 walkthrough). Several strings are only spoken by screen readers (P1 rows flagged "screen-reader only").
2. For each row, record: `OK`, `Change → <new Thai>` or `Question`. Write proposed changes in the "Verdict" column of a copy of this file, or in `accessibility.md` §7, not in the ARB. The ARB change belongs to the owning presentation task and needs its widget test rerun (T037 Verify/done: "pair widget regressions with any fixes").
3. Priorities:
   - **P0:** scope, safety, deletion and money-meaning strings. A wrong meaning here can mislead a user about zakat eligibility, what is counted, or what gets deleted. **Every P0 row must be reviewed before the T039 usability sessions** (usability task 2 tests exactly these meanings in Thai).
   - **P1:** errors, status and recovery text announced through live regions, plus screen-reader-only labels.
   - **P2:** everything else (labels, headings, buttons).
4. Cross-cutting questions for the reviewer (answer once):
   - **"บัญชี" overload:** the same word means *account* (bank/cash account) and *ledger* (the whole local dataset). This matters most on the delete/reset dialogs. Should *ledger* get its own term?
   - **Zakat spelling:** ซะกาต or ซากาต. Pick one and use it everywhere.
   - **Years:** dates display Gregorian years in Thai (code comment in `ledger_format.dart`, `formatDate`), and the date-entry helper offers CE/BE readings. Is CE acceptable on Thai-primary screens?
   - **Currency:** amounts render as `40,000.00 THB` in both languages (`formatMoney`), not `บาท` or `฿`. That is not an ARB string, but the reviewer should say whether it is acceptable. The T037 walkthrough records how screen readers speak "THB".
   - **Register:** polite and consistent (โปรด…) without sounding bureaucratic. Is "ฉัน" right in confirmation checkboxes (confirmOwnedLabel, saleFeeConfirmLabel, transferUntrackedSide)?

## P0: scope, safety, deletion and money meaning (83 keys)

| Key | English source | Thai (current) | Reviewer question | Verdict |
|---|---|---|---|---|
| `appSubtitle` | Personal money ledger | บัญชีเงินส่วนตัว | "บัญชี" is used for *ledger* here and for *account* in setupTitle/entryAccountLabel/accountsHeading. Decide whether "ledger" needs a distinct term (e.g. สมุดบัญชี / บันทึกการเงิน). | |
| `prototypeNotice` | Prototype for synthetic test data only. Do not enter real financial information. | ต้นแบบนี้ใช้กับข้อมูลทดสอบสมมติเท่านั้น โปรดอย่ากรอกข้อมูลการเงินจริง |  | |
| `noCalculationNotice` | This prototype only records money you enter. It does not calculate zakat and does not decide what is zakatable. | ต้นแบบนี้บันทึกเฉพาะจำนวนเงินที่คุณกรอก ไม่ได้คำนวณซะกาต และไม่ได้ตัดสินว่าทรัพย์สินใดต้องจ่ายซะกาต | Pick one spelling for zakat (ซะกาต / ซากาต) and use it everywhere (selectionExplanation). | |
| `localStorageNotice` | Your records stay on this device, encrypted, and work offline. No registration or account is needed. | ข้อมูลของคุณเก็บไว้ในอุปกรณ์นี้เท่านั้น มีการเข้ารหัส และใช้งานได้แบบออฟไลน์ ไม่ต้องลงทะเบียนหรือสร้างบัญชีผู้ใช้ |  | |
| `welcomeBody` | Start a new encrypted ledger on this device. Nothing is stored until you choose to start. | เริ่มบัญชีใหม่ที่เข้ารหัสในอุปกรณ์นี้ ระบบจะไม่จัดเก็บสิ่งใดจนกว่าคุณจะเลือกเริ่ม | Ledger-vs-account ambiguity of "บัญชี" (see appSubtitle). | |
| `createDatasetAction` | Start a new local ledger | เริ่มบัญชีใหม่ในอุปกรณ์ | Ledger-vs-account ambiguity of "บัญชี" (see appSubtitle). | |
| `unavailableTitle` | Your data can't be opened right now | ยังเปิดข้อมูลของคุณไม่ได้ในขณะนี้ |  | |
| `unavailablePreserved` | Your existing data has not been deleted or replaced. | ข้อมูลเดิมของคุณยังไม่ถูกลบหรือแทนที่ |  | |
| `unavailableAssistance` | The app can't confirm which data this is, so it won't delete anything here. Your files are kept. | แอปยืนยันไม่ได้ว่าข้อมูลนี้เป็นของชุดใด จึงจะไม่ลบสิ่งใดที่นี่ ไฟล์ของคุณยังถูกเก็บไว้ |  | |
| `resetAction` | Delete local data and start over | ลบข้อมูลในอุปกรณ์และเริ่มใหม่ |  | |
| `resetConfirmTitle` | Delete local data? | ลบข้อมูลในอุปกรณ์หรือไม่ |  | |
| `resetConfirmBody` | This permanently removes the encrypted ledger and its key from this device. It can't be undone. A new ledger is created only if you choose to start one afterwards. | การดำเนินการนี้จะลบบัญชีที่เข้ารหัสและกุญแจของบัญชีออกจากอุปกรณ์นี้อย่างถาวร และย้อนกลับไม่ได้ ระบบจะสร้างบัญชีใหม่ก็ต่อเมื่อคุณเลือกเริ่มใหม่ภายหลัง | Destructive dialog. "ลบบัญชีที่เข้ารหัส" can be read as deleting an encrypted bank/app account. Must say unambiguously that all local ledger data on this phone is removed. | |
| `orphanKeysConfirmBody` | {count, plural, =1{This removes 1 leftover encryption key from this device. No ledger data is opened.} other{This removes {count} leftover encryption keys from this device. No ledger data is opened.}} | {count, plural, other{การดำเนินการนี้จะลบกุญแจเข้ารหัสที่หลงเหลือ {count} รายการออกจากอุปกรณ์นี้ โดยไม่เปิดข้อมูลบัญชีใด ๆ}} | Thai has only the ICU "other" form. Check the sentence for count = 1. | |
| `removeKeysAction` | Remove leftover keys | ลบกุญแจที่หลงเหลือ |  | |
| `deletionPendingTitle` | Deletion not finished | การลบยังไม่เสร็จ |  | |
| `deletionPendingBody` | A deletion of local data that you confirmed was interrupted. It must finish before the app can be used. | การลบข้อมูลในอุปกรณ์ที่คุณยืนยันไว้ถูกขัดจังหวะ ต้องลบให้เสร็จก่อนจึงจะใช้งานแอปได้ |  | |
| `finishDeletionAction` | Finish deleting | ลบให้เสร็จ |  | |
| `finishDeletionConfirmBody` | Finish removing the local data you chose to delete? It can't be undone. | ลบข้อมูลในอุปกรณ์ที่คุณเลือกลบให้เสร็จหรือไม่ การดำเนินการนี้ย้อนกลับไม่ได้ |  | |
| `confirmDeleteAction` | Delete | ลบ |  | |
| `foregroundFailedBody` | Your content stays hidden until your data can be checked again. | เนื้อหาของคุณจะถูกซ่อนไว้จนกว่าจะตรวจสอบข้อมูลได้อีกครั้ง |  | |
| `startupFailedBody` | Local storage couldn't be reached. Close and reopen the app. Nothing was created or deleted. | เข้าถึงพื้นที่จัดเก็บในอุปกรณ์ไม่ได้ โปรดปิดแล้วเปิดแอปใหม่ ระบบไม่ได้สร้างหรือลบสิ่งใด |  | |
| `deletionOutcomeComplete` | Local data was deleted. | ลบข้อมูลในอุปกรณ์แล้ว |  | |
| `deletionOutcomePending` | Deletion isn't finished yet. Try again. | การลบยังไม่เสร็จ โปรดลองอีกครั้ง |  | |
| `deletionOutcomeConflict` | Nothing was deleted because the data didn't match what you confirmed. | ไม่ได้ลบสิ่งใด เพราะข้อมูลไม่ตรงกับที่คุณยืนยัน |  | |
| `deletionOutcomeStorageUnavailable` | Storage couldn't be read. Nothing was deleted. | อ่านพื้นที่จัดเก็บไม่ได้ ไม่ได้ลบสิ่งใด |  | |
| `issueMissingSelection` | No inclusion choice has been made. | ยังไม่ได้เลือกว่าจะนับรวมหรือไม่ |  | |
| `issueUndecidedSelection` | Inclusion is still undecided. | ยังไม่ได้ตัดสินใจว่าจะนับรวมหรือไม่ |  | |
| `issueStaleSelection` | The chosen amount is out of date because the balance changed. Confirm it again. | จำนวนที่เลือกไว้ไม่เป็นปัจจุบันเพราะยอดคงเหลือเปลี่ยนไป โปรดยืนยันอีกครั้ง |  | |
| `selectionModeFull` | Full balance | ยอดคงเหลือทั้งหมด |  | |
| `selectionModeSpecified` | A specified amount | จำนวนที่ระบุ |  | |
| `selectionModeExcluded` | Exclude | ไม่นับรวม | Must read as the user's own choice, not an exemption. | |
| `selectionModeUndecided` | Not decided yet | ยังไม่ได้ตัดสินใจ |  | |
| `selectionStatusExcluded` | Excluded by your choice | ไม่นับรวมตามที่คุณเลือก |  | |
| `selectionStatusUndecided` | Not decided yet | ยังไม่ได้ตัดสินใจ |  | |
| `selectionStatusStale` | Out of date: the balance changed since you chose {amount}. Confirm it again. | ไม่เป็นปัจจุบัน: ยอดคงเหลือเปลี่ยนไปหลังจากที่คุณเลือก {amount} โปรดยืนยันอีกครั้ง |  | |
| `selectionStatusNone` | No choice made yet | ยังไม่ได้เลือก |  | |
| `storageReadFailed` | Your data can't be read right now. Nothing is shown as zero. | ยังอ่านข้อมูลของคุณไม่ได้ในขณะนี้ ระบบจะไม่แสดงสิ่งใดเป็นศูนย์ | Check "ระบบจะไม่แสดงสิ่งใดเป็นศูนย์" is natural. | |
| `commandStorageUnavailable` | Couldn't save because your data isn't available right now. Nothing was changed. | บันทึกไม่ได้เพราะยังเข้าถึงข้อมูลของคุณไม่ได้ในขณะนี้ ไม่มีการเปลี่ยนแปลงใด |  | |
| `setupNoVerification` | The app never connects to or checks your bank, fund or broker. Account names, kinds and tickers are your own descriptions. | แอปไม่เชื่อมต่อหรือตรวจสอบกับธนาคาร กองทุน หรือโบรกเกอร์ของคุณ ชื่อบัญชี ประเภท และชื่อย่อหลักทรัพย์เป็นคำอธิบายของคุณเอง |  | |
| `investmentDescription` | {details} (your description, not verified) | {details} (คำอธิบายของคุณ ไม่ได้ตรวจสอบ) |  | |
| `investmentDetailsNote` | Description only. The app does not verify holdings, prices or tickers. | เป็นคำอธิบายเท่านั้น แอปไม่ได้ตรวจสอบการถือครอง ราคา หรือชื่อย่อหลักทรัพย์ |  | |
| `selectionHeading` | Include in your selected amounts? | นับรวมในจำนวนที่คุณเลือกหรือไม่ |  | |
| `selectionExplanation` | This is your own choice. It is not a ruling on what is zakatable. | นี่เป็นการเลือกของคุณเอง ไม่ใช่การวินิจฉัยว่าทรัพย์สินใดต้องจ่ายซะกาต | "การวินิจฉัย" for a religious ruling: is it the right register, and is it clear the app gives **no** ruling? | |
| `wealthHeading` | Recorded wealth | ความมั่งคั่งที่บันทึกไว้ | "ความมั่งคั่ง" may sound formal or unusual for personal balances. Usability task 2 depends on this term. Reviewer to propose an alternative or confirm it. | |
| `wealthComplete` | All counted balances are known. | ทราบยอดคงเหลือที่นับรวมทั้งหมดแล้ว |  | |
| `wealthIncomplete` | Incomplete: only known amounts are shown. Unknown amounts are not counted as zero. | ยังไม่ครบ: แสดงเฉพาะจำนวนที่ทราบ จำนวนที่ไม่ทราบไม่ได้นับเป็นศูนย์ | Check "ไม่ได้นับเป็นศูนย์" reads as "unknown amounts are not counted as zero". | |
| `noAmountKnown` | No amount known yet | ยังไม่ทราบจำนวน |  | |
| `selectedHeading` | Selected amounts | จำนวนที่เลือก |  | |
| `selectedLabel` | Based on the assets and amounts you selected. | อ้างอิงจากทรัพย์สินและจำนวนเงินที่คุณเลือก | Constitution-mandated label; T024 needs a reviewed Thai equivalent. Check "อ้างอิงจาก" keeps the meaning "Based on the assets and amounts you selected" and implies no verification. | |
| `selectedSubtotalLabel` | Selected subtotal | ยอดรวมที่เลือก |  | |
| `selectedKnownSubtotalLabel` | Known selected subtotal (incomplete) | ยอดรวมที่เลือกเท่าที่ทราบ (ยังไม่ครบ) |  | |
| `selectedComplete` | Every counted account has a current choice. | ทุกบัญชีที่นับรวมมีตัวเลือกที่เป็นปัจจุบันแล้ว |  | |
| `selectedIncomplete` | Incomplete: these need your choice or review. | ยังไม่ครบ: รายการเหล่านี้ต้องการการเลือกหรือการตรวจสอบจากคุณ |  | |
| `excludedByChoice` | Excluded by your choice (not an exemption ruling): {names} | ไม่นับรวมตามที่คุณเลือก (ไม่ใช่การวินิจฉัยว่าได้รับการยกเว้น): {names} | Must not read as "exempt from zakat". Check "ไม่ใช่การวินิจฉัยว่าได้รับการยกเว้น". | |
| `countedText` | Counted | นับรวม |  | |
| `alternativeText` | Alternative view of a portfolio: not counted, so nothing is counted twice | มุมมองทางเลือกของพอร์ต: ไม่นับรวม จึงไม่มีการนับซ้ำ |  | |
| `notCountedText` | Not counted until the portfolio counting choice is made | ยังไม่นับรวมจนกว่าจะเลือกวิธีนับพอร์ต |  | |
| `entryDraftNote` | Your entry is kept as an encrypted draft on this device until you save it. A draft never changes a balance. | รายการของคุณจะถูกเก็บเป็นฉบับร่างที่เข้ารหัสในอุปกรณ์นี้จนกว่าคุณจะบันทึก ฉบับร่างไม่เปลี่ยนยอดคงเหลือใด ๆ |  | |
| `entryTypeExpense` | Expense | รายจ่าย |  | |
| `entryAmountLabel` | Amount | จำนวนเงิน |  | |
| `entryAccountLabel` | Account | บัญชี |  | |
| `postEntryAction` | Save entry | บันทึกรายการ |  | |
| `refundOffsetsUnknown` | Not sure yet (it stays a draft and is never counted as income) | ยังไม่แน่ใจ (จะยังเป็นฉบับร่างและไม่นับเป็นรายรับ) | Check "ไม่นับเป็นรายรับ" clearly says it is never counted as income. | |
| `dateCandidatesHeading` | Which date do you mean? | คุณหมายถึงวันที่ใด |  | |
| `dateNeedsChoice` | Choose the date you mean before saving. | โปรดเลือกวันที่ที่คุณหมายถึงก่อนบันทึก |  | |
| `dateSuggestedNotConfirmed` | Suggested by your language setting; not chosen until you pick it | แนะนำตามการตั้งค่าภาษา จะยังไม่ถูกเลือกจนกว่าคุณจะเลือกเอง |  | |
| `dateCalendarGregorian` | Common Era (CE) year | ปีคริสต์ศักราช (ค.ศ.) | Dates show Gregorian (CE) years in Thai (see ledger_format.dart formatDate). Is CE in a Thai UI acceptable to Thai-primary users? | |
| `dateCalendarBuddhistEra` | Buddhist Era (BE) year | ปีพุทธศักราช (พ.ศ.) |  | |
| `templatesIntro` | Drafts and templates never change a balance. A template only fills in a draft that you check and save yourself. | ฉบับร่างและแม่แบบไม่เปลี่ยนยอดคงเหลือใด ๆ แม่แบบเพียงช่วยกรอกฉบับร่างที่คุณตรวจสอบและบันทึกเอง |  | |
| `templateNeverPosts` | A template never saves an entry by itself. | แม่แบบไม่บันทึกรายการเอง |  | |
| `cashFlowExcludes` | Opening values, transfers between your accounts and valuation adjustments are not included. | ไม่รวมยอดเริ่มต้น การโอนระหว่างบัญชีของคุณ และการปรับมูลค่า |  | |
| `refundKindRefundHint` | Money back for this expense; it lowers net expenses and is not income. | เงินที่ได้คืนจากรายจ่ายนี้ ช่วยลดรายจ่ายสุทธิและไม่ใช่รายรับ |  | |
| `overviewNewEntry` | New entry | รายการใหม่ |  | |
| `transferExplanation` | Moving money between your own accounts is not income or spending. Both sides are saved together. Only a fee is an expense. | การย้ายเงินระหว่างบัญชีของคุณเองไม่ใช่รายรับหรือรายจ่าย ทั้งสองฝั่งจะถูกบันทึกพร้อมกัน มีเพียงค่าธรรมเนียมเท่านั้นที่เป็นรายจ่าย |  | |
| `transferUntrackedHint` | The transfer stays incomplete, and whole wealth is marked incomplete, until you link that account. | การโอนจะยังไม่ครบ และความมั่งคั่งทั้งหมดจะถูกระบุว่ายังไม่ครบ จนกว่าคุณจะเชื่อมโยงบัญชีนั้น |  | |
| `previewWealth` | Recorded wealth: {before} → {after} | ความมั่งคั่งที่บันทึกไว้: {before} → {after} |  | |
| `previewSelected` | Known selected subtotal: {before} → {after} | ยอดรวมที่เลือกเท่าที่ทราบ: {before} → {after} |  | |
| `observationExplanation` | Enter the total you now own. The app works out the adjustment from your recorded history; the total is not added as new money and is not income. | กรอกยอดรวมที่คุณเป็นเจ้าของในขณะนี้ แอปจะคำนวณส่วนปรับจากประวัติที่บันทึกไว้ ยอดรวมนี้ไม่ได้ถูกบวกเป็นเงินใหม่และไม่ใช่รายรับ | Long; check clarity of "ส่วนปรับ". | |
| `observationNotIncome` | A value change is not income and is not counted as spending. | การเปลี่ยนแปลงมูลค่าไม่ใช่รายรับและไม่นับเป็นรายจ่าย |  | |
| `saleExplanation` | A sale records the value just before it, moves the proceeds to your cash account and records any fee as an expense, all together. Units, prices and cost are not needed. | การขายจะบันทึกมูลค่าก่อนขาย ย้ายเงินที่ได้ไปยังบัญชีเงินสด และบันทึกค่าธรรมเนียมเป็นรายจ่ายพร้อมกัน ไม่ต้องกรอกจำนวนหน่วย ราคา หรือต้นทุน |  | |
| `saleGainNote` | Any gain or loss on the sale is a value change, not income. | กำไรหรือขาดทุนจากการขายเป็นการเปลี่ยนแปลงมูลค่า ไม่ใช่รายรับ |  | |
| `reviewIntro` | These accounts have no current choice for your selected amounts. An out-of-date specified amount is never adjusted for you and is not counted until you confirm a choice. | บัญชีเหล่านี้ยังไม่มีตัวเลือกที่เป็นปัจจุบันสำหรับจำนวนที่เลือก จำนวนที่ระบุไว้ซึ่งไม่เป็นปัจจุบันจะไม่ถูกปรับให้อัตโนมัติ และไม่นับรวมจนกว่าคุณจะยืนยันตัวเลือก |  | |
| `reviewStaleNotCounted` | Not counted in the current selected subtotal. | ไม่นับรวมในยอดรวมที่เลือกปัจจุบัน |  | |

## P1: errors, status, recovery and screen-reader-only text (104 keys)

| Key | English source | Thai (current) | Reviewer question | Verdict |
|---|---|---|---|---|
| `languageMenuTooltip` | Language | ภาษา | Screen-reader / tooltip only. | |
| `aboutTooltip` | About this prototype | เกี่ยวกับต้นแบบนี้ | Screen-reader / tooltip only. | |
| `statusOpening` | Opening your local data… | กำลังเปิดข้อมูลในอุปกรณ์… |  | |
| `statusCreating` | Creating your encrypted local ledger… | กำลังสร้างบัญชีที่เข้ารหัสในอุปกรณ์… | Ledger-vs-account ambiguity of "บัญชี" (see appSubtitle). | |
| `statusResuming` | Resuming setup… | กำลังตั้งค่าต่อ… |  | |
| `statusRecovering` | Working on your local data… | กำลังดำเนินการกับข้อมูลในอุปกรณ์… |  | |
| `actionFailed` | That action couldn't be completed. Try again. | ดำเนินการนี้ไม่สำเร็จ โปรดลองอีกครั้ง |  | |
| `privacyCoverLabel` | Content hidden while the app is in the background | ซ่อนเนื้อหาไว้ขณะที่แอปทำงานอยู่เบื้องหลัง | Screen-reader only (privacy cover). Spoken on resume. | |
| `foregroundFailedTitle` | Couldn't reopen safely | เปิดกลับมาอย่างปลอดภัยไม่ได้ |  | |
| `reasonMarkerInvalid` | The record that identifies your local data is unreadable or unrecognized. | อ่านหรือจดจำบันทึกที่ระบุข้อมูลในอุปกรณ์ของคุณไม่ได้ |  | |
| `reasonOrphanDatabase` | Ledger files were found without the record that identifies them. | พบไฟล์บัญชีแต่ไม่พบบันทึกที่ระบุไฟล์เหล่านั้น | Ledger-vs-account ambiguity of "บัญชี". | |
| `reasonOrphanKey` | Leftover encryption keys were found without any ledger data. | พบกุญแจเข้ารหัสที่หลงเหลือโดยไม่มีข้อมูลบัญชี |  | |
| `reasonInterruptedInitialization` | Setting up your ledger was interrupted before it finished. | การตั้งค่าบัญชีถูกขัดจังหวะก่อนเสร็จ |  | |
| `reasonDatabaseMissing` | The ledger file is missing. | ไม่พบไฟล์บัญชี | Ledger-vs-account ambiguity of "บัญชี". | |
| `reasonDeletionPending` | A confirmed deletion was interrupted. | การลบที่ยืนยันไว้ถูกขัดจังหวะ |  | |
| `reasonKeyAbsent` | The encryption key for your ledger is missing. | ไม่พบกุญแจเข้ารหัสของบัญชี | Ledger-vs-account ambiguity of "บัญชี". | |
| `reasonKeyLocked` | Secure storage is locked. Unlock your device, then try again. | พื้นที่จัดเก็บที่ปลอดภัยถูกล็อกอยู่ โปรดปลดล็อกอุปกรณ์แล้วลองอีกครั้ง |  | |
| `reasonKeyCorrupt` | The encryption key for your ledger is damaged. | กุญแจเข้ารหัสของบัญชีเสียหาย |  | |
| `reasonKeyStoreFailure` | Secure storage couldn't be read. | อ่านพื้นที่จัดเก็บที่ปลอดภัยไม่ได้ |  | |
| `reasonCipherUnavailable` | Encryption isn't available in this app build or on this device. | การเข้ารหัสใช้ไม่ได้ในแอปรุ่นนี้หรือบนอุปกรณ์นี้ |  | |
| `reasonDecryptionFailed` | The ledger couldn't be decrypted with the stored key. | ถอดรหัสบัญชีด้วยกุญแจที่จัดเก็บไว้ไม่ได้ |  | |
| `reasonDatabaseCorrupt` | The ledger file is damaged. | ไฟล์บัญชีเสียหาย |  | |
| `reasonIoFailure` | Device storage couldn't be read. | อ่านพื้นที่จัดเก็บของอุปกรณ์ไม่ได้ |  | |
| `reasonAlreadyOpen` | The ledger is already open in the app. | บัญชีเปิดอยู่ในแอปแล้ว |  | |
| `reasonUnknown` | The ledger couldn't be opened. | เปิดบัญชีไม่ได้ |  | |
| `schemaReady` | The ledger is ready. | บัญชีพร้อมใช้งาน |  | |
| `schemaTooNew` | This ledger was saved by a newer version of the app. Update the app, then try again. | บัญชีนี้บันทึกโดยแอปรุ่นที่ใหม่กว่า โปรดอัปเดตแอปแล้วลองอีกครั้ง |  | |
| `schemaMigrationFailed` | Updating the ledger format failed. The previous format was kept. | ปรับรูปแบบบัญชีไม่สำเร็จ ระบบยังเก็บรูปแบบเดิมไว้ |  | |
| `schemaUnknown` | The ledger file isn't in a recognized format. | ไฟล์บัญชีอยู่ในรูปแบบที่ไม่รู้จัก |  | |
| `schemaIdentityMismatch` | The ledger file belongs to a different local dataset. | ไฟล์บัญชีเป็นของชุดข้อมูลอื่นในอุปกรณ์ |  | |
| `schemaIntegrityFailure` | The ledger failed its integrity check. | บัญชีไม่ผ่านการตรวจสอบความถูกต้อง |  | |
| `schemaIoFailure` | The ledger file couldn't be read or written. | อ่านหรือเขียนไฟล์บัญชีไม่ได้ |  | |
| `conflictStaleRevision` | Something changed since you opened this. Review the latest records and try again. | มีการเปลี่ยนแปลงหลังจากที่คุณเปิดหน้านี้ โปรดตรวจสอบรายการล่าสุดแล้วลองอีกครั้ง |  | |
| `conflictCommandIdReused` | This request was already used for a different change. Start the change again. | คำขอนี้เคยใช้กับการเปลี่ยนแปลงอื่นแล้ว โปรดเริ่มการเปลี่ยนแปลงใหม่ |  | |
| `issueAmbiguousDate` | The date could be read more than one way. Choose the intended date. | วันที่นี้อ่านได้มากกว่าหนึ่งแบบ โปรดเลือกวันที่ที่ต้องการ |  | |
| `issueFutureDate` | This date is in the future, so it stays a draft. | วันที่นี้อยู่ในอนาคต จึงยังเป็นฉบับร่าง |  | |
| `issueUnknownBalance` | The balance is unknown. | ไม่ทราบยอดคงเหลือ |  | |
| `issueConflictingSelection` | More than one inclusion choice applies. | มีตัวเลือกการนับรวมมากกว่าหนึ่งรายการ |  | |
| `issueMissingFx` | An exchange rate for this date is missing. | ไม่มีอัตราแลกเปลี่ยนของวันที่นี้ |  | |
| `issueConflictingFx` | Exchange rates for this date conflict. | อัตราแลกเปลี่ยนของวันที่นี้ขัดแย้งกัน |  | |
| `issueConflictingMembership` | An account belongs to more than one portfolio group. | บัญชีหนึ่งอยู่ในกลุ่มพอร์ตมากกว่าหนึ่งกลุ่ม |  | |
| `issueRepresentationNotChosen` | Choose whether to count the portfolio total or its holdings. | โปรดเลือกว่าจะนับยอดรวมของพอร์ตหรือนับรายการที่ถือครอง |  | |
| `issueRepresentationSwitchUnreconciled` | Switching how the portfolio is counted needs a reconciliation first. | การเปลี่ยนวิธีนับพอร์ตต้องกระทบยอดก่อน |  | |
| `issueRepresentationCurrencyMismatch` | The portfolio and its holdings use different currencies. | พอร์ตและรายการที่ถือครองใช้สกุลเงินต่างกัน |  | |
| `issueConflictingRepresentation` | More than one way of counting the portfolio is active. | มีวิธีนับพอร์ตที่ใช้งานอยู่มากกว่าหนึ่งวิธี |  | |
| `issueInactiveRepresentation` | This view of the portfolio isn't the active one. | มุมมองพอร์ตนี้ไม่ใช่วิธีนับที่ใช้งานอยู่ |  | |
| `issueCashFlowClassificationPending` | Choose whether this money is income, spending or neither. | โปรดเลือกว่าเงินนี้เป็นรายรับ รายจ่าย หรือไม่ใช่ทั้งสองอย่าง |  | |
| `issueAmountOverflow` | The amount is too large to record. | จำนวนเงินมากเกินกว่าจะบันทึกได้ |  | |
| `issueIncompleteTransfer` | A transfer involves an account that isn't tracked, so totals are incomplete. | การโอนเกี่ยวข้องกับบัญชีที่ไม่ได้ติดตาม ยอดรวมจึงยังไม่ครบ |  | |
| `issueTransferResolutionPending` | Linking the transfer needs an opening value or a balance check first. | การเชื่อมโยงการโอนต้องมียอดเริ่มต้นหรือการตรวจยอดก่อน |  | |
| `issueRebaseConfirmationRequired` | The linked account's opening value may already include this transfer. Confirm it. | ยอดเริ่มต้นของบัญชีที่เชื่อมโยงอาจรวมการโอนนี้แล้ว โปรดยืนยัน |  | |
| `issueNegativeBalance` | This change would leave a negative balance. | การเปลี่ยนแปลงนี้จะทำให้ยอดคงเหลือติดลบ |  | |
| `issueChronologyUncertain` | This depends on the order of same-day records. Review the order. | ผลนี้ขึ้นกับลำดับของรายการในวันเดียวกัน โปรดตรวจสอบลำดับ |  | |
| `issueUnresolvedCoverage` | Some same-day records aren't marked as included in this balance check or not. | รายการบางรายการในวันเดียวกันยังไม่ได้ระบุว่ารวมอยู่ในการตรวจยอดนี้หรือไม่ |  | |
| `issueCoverageCycle` | The before and after choices for these records contradict each other. | การระบุก่อนหรือหลังของรายการเหล่านี้ขัดแย้งกันเอง |  | |
| `issueCoverageContradiction` | The before and after choices contradict the recorded dates or times. | การระบุก่อนหรือหลังขัดแย้งกับวันที่หรือเวลาที่บันทึกไว้ |  | |
| `issueFeeConfirmationRequired` | Confirm the fee to work out the amount before fees. | โปรดยืนยันค่าธรรมเนียมเพื่อคำนวณจำนวนก่อนหักค่าธรรมเนียม |  | |
| `issueMissingRemovedValue` | Enter the recorded value of the part that was sold. | โปรดกรอกมูลค่าที่บันทึกไว้ของส่วนที่ขายออก |  | |
| `issueDependentRecords` | Linked refunds or reversals would no longer fit the original record. | รายการคืนเงินหรือรายการกลับรายการที่เชื่อมโยงอยู่จะไม่สอดคล้องกับรายการเดิมอีกต่อไป |  | |
| `issueBeforeOpening` | This record is dated before the account's opening value. | รายการนี้ลงวันที่ก่อนยอดเริ่มต้นของบัญชี |  | |
| `issueConflictingOpening` | The account has more than one opening value. | บัญชีนี้มียอดเริ่มต้นมากกว่าหนึ่งรายการ |  | |
| `fieldRequired` | This field is required. | ต้องกรอกช่องนี้ |  | |
| `fieldInvalidFormat` | The format isn't valid. | รูปแบบไม่ถูกต้อง |  | |
| `fieldInvalidDate` | This isn't a valid date. | วันที่ไม่ถูกต้อง |  | |
| `fieldInvalidStableId` | The record reference isn't valid. | การอ้างอิงรายการไม่ถูกต้อง |  | |
| `fieldExcessPrecision` | Too many decimal places for this currency. | ทศนิยมมากเกินไปสำหรับสกุลเงินนี้ |  | |
| `fieldOverflow` | The amount is too large. | จำนวนเงินมากเกินไป |  | |
| `fieldCurrencyMismatch` | The currency doesn't match. | สกุลเงินไม่ตรงกัน |  | |
| `fieldUnsupportedCurrency` | This currency isn't supported. | ไม่รองรับสกุลเงินนี้ |  | |
| `fieldUnsupportedAccountType` | This account type isn't supported. | ไม่รองรับประเภทบัญชีนี้ |  | |
| `fieldNotAllowedForAccountType` | This isn't allowed for this account type. | ใช้กับบัญชีประเภทนี้ไม่ได้ |  | |
| `fieldCurrencyImmutable` | An account's currency can't be changed after posting. | เปลี่ยนสกุลเงินของบัญชีหลังจากบันทึกรายการแล้วไม่ได้ |  | |
| `fieldMustBePositive` | Enter an amount greater than zero. | โปรดกรอกจำนวนที่มากกว่าศูนย์ |  | |
| `fieldMustBeNonNegative` | The amount can't be negative. | จำนวนต้องไม่ติดลบ |  | |
| `fieldExceedsOwnedBalance` | The amount is more than the part you own. | จำนวนมากกว่าส่วนที่คุณเป็นเจ้าของ |  | |
| `fieldNotAllowedForMode` | This isn't allowed for the chosen inclusion option. | ใช้กับตัวเลือกการนับรวมที่เลือกไว้ไม่ได้ |  | |
| `fieldInvalidShare` | The ownership share isn't valid. | สัดส่วนความเป็นเจ้าของไม่ถูกต้อง |  | |
| `fieldUnknownBalance` | The balance is unknown. | ไม่ทราบยอดคงเหลือ |  | |
| `fieldNoChange` | Nothing was changed. | ไม่มีการเปลี่ยนแปลง |  | |
| `fieldInvalidGroup` | The portfolio group isn't valid. | กลุ่มพอร์ตไม่ถูกต้อง |  | |
| `fieldInvalidAdjustment` | The adjustment isn't valid. | การปรับยอดไม่ถูกต้อง |  | |
| `fieldUnknownAccount` | The account wasn't found. | ไม่พบบัญชี |  | |
| `fieldInvalidLink` | The linked record isn't valid. | รายการที่เชื่อมโยงไม่ถูกต้อง |  | |
| `fieldExceedsRemaining` | The amount is more than what remains. | จำนวนมากกว่าส่วนที่เหลืออยู่ |  | |
| `fieldBeforeOriginal` | The date is before the original record. | วันที่อยู่ก่อนรายการเดิม |  | |
| `fieldInvalidRecurrence` | The repeat setting isn't valid. | การตั้งค่าการทำซ้ำไม่ถูกต้อง |  | |
| `fieldSameAccount` | Choose two different accounts. | โปรดเลือกบัญชีสองบัญชีที่ต่างกัน |  | |
| `fieldPrincipalMismatch` | The amounts don't add up to the principal. | จำนวนเงินรวมกันไม่เท่ากับเงินต้น |  | |
| `fieldInvalidEndpoint` | The account for this side of the transfer isn't valid. | บัญชีฝั่งนี้ของการโอนไม่ถูกต้อง |  | |
| `fieldDoesNotMatchLedger` | This doesn't match the ledger. | ไม่ตรงกับข้อมูลในบัญชี |  | |
| `fieldAlreadyVoided` | This record was already voided. | รายการนี้ถูกยกเลิกไปแล้ว |  | |
| `fieldOpeningExists` | The account already has an opening value. Use an ownership adjustment or a balance check instead. | บัญชีนี้มียอดเริ่มต้นแล้ว โปรดใช้การปรับสัดส่วนความเป็นเจ้าของหรือการตรวจยอดแทน |  | |
| `issueForSubject` | {subject}: {issue} | {subject}: {issue} | No Thai words; format/symbols only. Check how TalkBack/VoiceOver read the symbols ("→", "·", ":") in Thai and English. | |
| `loading` | Loading… | กำลังโหลด… | Screen-reader only (progress semanticsLabel). | |
| `changeDateAction` | change date | เปลี่ยนวันที่ | Used as a Semantics onTapHint. TalkBack/VoiceOver add their own prefix ("แตะสองครั้งเพื่อ…"); check the combined phrase. | |
| `confirmOwnedRequired` | Confirm your owned amount first. | โปรดยืนยันจำนวนส่วนที่คุณเป็นเจ้าของก่อน |  | |
| `selectionRequired` | Choose one option. | โปรดเลือกหนึ่งตัวเลือก |  | |
| `accountPartiallySaved` | The account was saved, but not all of its details. Fix the marked fields and save again. | บันทึกบัญชีแล้ว แต่ยังไม่ครบทุกรายละเอียด โปรดแก้ไขช่องที่ระบุแล้วบันทึกอีกครั้ง |  | |
| `draftUnreadable` | This draft can't be read by this version of the app. You can discard it; nothing else is affected. | แอปรุ่นนี้อ่านฉบับร่างนี้ไม่ได้ คุณทิ้งฉบับร่างนี้ได้โดยไม่กระทบสิ่งอื่น |  | |
| `dateUnrecognized` | Use year-month-day or day/month/year with a 4-digit year. | ใช้รูปแบบ ปี-เดือน-วัน หรือ วัน/เดือน/ปี โดยใช้ปีสี่หลัก |  | |
| `historyReloaded` | The ledger changed, so the list was reloaded from the start. | ข้อมูลบัญชีเปลี่ยนไป จึงโหลดรายการใหม่ตั้งแต่ต้น |  | |
| `issueOwnershipBasisChanged` | The balance this ownership adjustment was confirmed against has changed because an earlier record was corrected. Review and correct the adjustment. | ยอดคงเหลือที่ใช้ยืนยันการปรับสัดส่วนความเป็นเจ้าของนี้เปลี่ยนไป เพราะมีการแก้ไขรายการก่อนหน้า โปรดตรวจสอบและแก้ไขการปรับนั้น |  | |
| `previewCannotSubmit` | This can't be saved yet. See the reasons above. | ยังบันทึกไม่ได้ โปรดดูเหตุผลด้านบน |  | |
| `historyRangeInvalid` | “To” is earlier than “From”. Choose a later end date. | วันที่ “ถึง” อยู่ก่อนวันที่ “ตั้งแต่” โปรดเลือกวันสิ้นสุดที่หลังกว่านี้ |  | |

## P2: other labels, headings and actions (270 keys)

| Key | English source | Thai (current) | Reviewer question | Verdict |
|---|---|---|---|---|
| `appTitle` | iZakat | iZakat | Intentionally not translated. | |
| `languageSystem` | Device language | ภาษาของอุปกรณ์ |  | |
| `languageEnglish` | English | English | Intentionally not translated. | |
| `languageThai` | ไทย | ไทย |  | |
| `aboutTitle` | About this prototype | เกี่ยวกับต้นแบบนี้ |  | |
| `aboutStorageHeading` | Local storage | การจัดเก็บในอุปกรณ์ |  | |
| `aboutScopeHeading` | What this prototype does | สิ่งที่ต้นแบบนี้ทำ |  | |
| `closedTitle` | Your data is closed | ข้อมูลของคุณถูกปิดอยู่ |  | |
| `closedBody` | Your data was closed to protect it. Reopen it when you are ready. | ระบบปิดข้อมูลไว้เพื่อความปลอดภัย เปิดอีกครั้งเมื่อคุณพร้อม |  | |
| `reopenAction` | Reopen | เปิดอีกครั้ง |  | |
| `welcomeTitle` | Welcome | ยินดีต้อนรับ |  | |
| `retryAction` | Try again | ลองอีกครั้ง |  | |
| `resumeSetupAction` | Resume setup | ตั้งค่าต่อ |  | |
| `cancelAction` | Cancel | ยกเลิก |  | |
| `showRecoveryAction` | Show recovery options | แสดงตัวเลือกการกู้คืน |  | |
| `accountTypeCash` | Cash | เงินสด |  | |
| `accountTypeBank` | Bank account | บัญชีธนาคาร |  | |
| `accountTypeEWallet` | E-wallet (spendable money) | กระเป๋าเงินอิเล็กทรอนิกส์ (เงินที่ใช้จ่ายได้) | Long label; check the preferred term (อีวอลเล็ต / กระเป๋าเงินอิเล็กทรอนิกส์) and fit at maximum text size. | |
| `accountTypeInvestment` | Investment | การลงทุน |  | |
| `selectionStatusFull` | Full balance: {amount} | ยอดคงเหลือทั้งหมด: {amount} |  | |
| `selectionStatusSpecified` | Specified amount: {amount} | จำนวนที่ระบุ: {amount} |  | |
| `selectionStatusUnknownBalance` | Chosen, but the balance is unknown | เลือกแล้ว แต่ไม่ทราบยอดคงเหลือ |  | |
| `selectionStatusConflicting` | Conflicting choices on the same date. Review them. | มีตัวเลือกที่ขัดแย้งกันในวันเดียวกัน โปรดตรวจสอบ |  | |
| `balanceUnknownNoOpening` | Unknown: no opening value yet | ไม่ทราบ: ยังไม่มียอดเริ่มต้น |  | |
| `balanceUnknownOverflow` | Unknown: the amount is too large | ไม่ทราบ: จำนวนมากเกินไป |  | |
| `balanceUnknownCurrency` | Unknown: currencies don't match | ไม่ทราบ: สกุลเงินไม่ตรงกัน |  | |
| `balanceUnknownCoverage` | Unknown: the order of same-day records needs review | ไม่ทราบ: ต้องตรวจสอบลำดับของรายการในวันเดียวกัน |  | |
| `balanceUnknownConflictingOpening` | Unknown: more than one opening value | ไม่ทราบ: มียอดเริ่มต้นมากกว่าหนึ่งรายการ |  | |
| `ownedBalanceText` | Owned: {balance} | ส่วนที่เป็นเจ้าของ: {balance} |  | |
| `ownedBalanceOn` | Owned balance on {date}: {balance} | ยอดคงเหลือส่วนที่เป็นเจ้าของ ณ {date}: {balance} |  | |
| `setupTitle` | Your accounts | บัญชีของคุณ |  | |
| `setupAccountsHeading` | Accounts | บัญชี |  | |
| `setupEmpty` | No accounts yet. | ยังไม่มีบัญชี |  | |
| `addAccountAction` | Add account | เพิ่มบัญชี |  | |
| `accountScreenTitle` | New account | บัญชีใหม่ |  | |
| `accountNameLabel` | Account name | ชื่อบัญชี |  | |
| `accountTypeLabel` | Account type | ประเภทบัญชี |  | |
| `currencyLabel` | Currency | สกุลเงิน |  | |
| `investmentSubtypeLabel` | Kind (optional, for example a retirement fund) | ประเภทการลงทุน (ไม่บังคับ เช่น กองทุนเพื่อการเลี้ยงชีพ) |  | |
| `tickerLabel` | Ticker or code (optional) | ชื่อย่อหรือรหัส (ไม่บังคับ) | Should match "ชื่อย่อหลักทรัพย์" in setupNoVerification/investmentDetailsNote. | |
| `openingHeading` | Amount you own | จำนวนที่คุณเป็นเจ้าของ |  | |
| `openingAmountLabel` | Owned amount | จำนวนส่วนที่เป็นเจ้าของ |  | |
| `openingDateLabel` | Value as of | มูลค่า ณ วันที่ |  | |
| `sharedAccountLabel` | Shared account: work out my share | บัญชีร่วม: คำนวณส่วนของฉัน |  | |
| `wholeValueLabel` | Whole account value | มูลค่าทั้งบัญชี |  | |
| `ownershipShareLabel` | Your share | สัดส่วนของคุณ |  | |
| `derivedOwnedText` | Your owned amount: {amount} | จำนวนส่วนที่คุณเป็นเจ้าของ: {amount} |  | |
| `derivedRoundedText` | Rounded once to the currency's smallest unit. | ปัดเศษหนึ่งครั้งเป็นหน่วยที่เล็กที่สุดของสกุลเงิน |  | |
| `confirmOwnedLabel` | I confirm my owned amount is {amount} | ฉันยืนยันว่าจำนวนส่วนที่ฉันเป็นเจ้าของคือ {amount} |  | |
| `specifiedAmountLabel` | Specified amount | จำนวนที่ระบุ |  | |
| `specifiedBoundsHint` | From 0 up to {amount} | ตั้งแต่ 0 ถึง {amount} |  | |
| `rationaleLabel` | Note (optional) | หมายเหตุ (ไม่บังคับ) |  | |
| `saveAccountAction` | Save account | บันทึกบัญชี |  | |
| `selectionEditorTitle` | Choice for {account} | ตัวเลือกของ {account} |  | |
| `currentSelectionLabel` | Current choice: {status} | ตัวเลือกปัจจุบัน: {status} |  | |
| `selectionDateLabel` | Choice applies from | ตัวเลือกมีผลตั้งแต่ |  | |
| `saveSelectionAction` | Save choice | บันทึกตัวเลือก |  | |
| `overviewTitle` | Overview | ภาพรวม |  | |
| `overviewAsOf` | As of {date} | ณ วันที่ {date} |  | |
| `overviewUpdating` | Updating after your latest change. The figures shown are from before it. | กำลังปรับปรุงหลังการเปลี่ยนแปลงล่าสุด ตัวเลขที่แสดงเป็นของก่อนการเปลี่ยนแปลงนั้น |  | |
| `wealthNoAccounts` | No accounts yet. | ยังไม่มีบัญชี |  | |
| `reportingTotal` | Total in {currency}: {amount}, using your exchange rates dated {date} | ยอดรวมเป็น {currency}: {amount} โดยใช้อัตราแลกเปลี่ยนของคุณ ณ วันที่ {date} |  | |
| `reportingIncomplete` | Can't total in {currency}: no exchange rate dated {date} for {codes}. Each currency is shown separately. | รวมเป็น {currency} ไม่ได้: ไม่มีอัตราแลกเปลี่ยน ณ วันที่ {date} สำหรับ {codes} จึงแสดงแยกตามสกุลเงิน |  | |
| `reportingOverflow` | The converted total is too large to show. | ยอดรวมที่แปลงแล้วมากเกินกว่าจะแสดงได้ |  | |
| `accountsHeading` | Accounts | บัญชี |  | |
| `manageAccountsAction` | Manage accounts | จัดการบัญชี |  | |
| `portfolioGroupsAction` | Portfolio groups | กลุ่มพอร์ต |  | |
| `groupsTitle` | Portfolio groups | กลุ่มพอร์ต |  | |
| `groupsIntro` | If one account is a portfolio total and others are its individual holdings, group them so the same money is counted once. You choose which view counts. | หากบัญชีหนึ่งเป็นยอดรวมของพอร์ตและบัญชีอื่นเป็นรายการที่ถือครองในพอร์ตนั้น ให้จัดเป็นกลุ่มเพื่อให้เงินจำนวนเดียวกันถูกนับเพียงครั้งเดียว คุณเลือกได้ว่าจะนับมุมมองใด |  | |
| `groupsEmpty` | No portfolio groups. | ยังไม่มีกลุ่มพอร์ต |  | |
| `groupName` | Portfolio: {name} | พอร์ต: {name} |  | |
| `groupMembers` | Total: {total}. Holdings: {holdings}. | ยอดรวม: {total} รายการที่ถือครอง: {holdings} |  | |
| `representationTotal` | Count the portfolio total | นับยอดรวมของพอร์ต |  | |
| `representationHoldings` | Count the individual holdings | นับรายการที่ถือครองแต่ละรายการ |  | |
| `representationNone` | No counting choice yet, so totals are incomplete. | ยังไม่ได้เลือกวิธีนับ ยอดรวมจึงยังไม่ครบ |  | |
| `representationActive` | Now: {choice}, since {date} | ปัจจุบัน: {choice} ตั้งแต่ {date} |  | |
| `switchDateLabel` | Choice applies from | ตัวเลือกมีผลตั้งแต่ |  | |
| `chooseRepresentationAction` | Save counting choice | บันทึกวิธีนับ |  | |
| `switchMismatch` | At the close of {date} the views differ: portfolio total {total}, holdings {holdings}, difference {difference}. Explain the difference to switch. | ณ สิ้นวันที่ {date} มุมมองทั้งสองไม่เท่ากัน: ยอดรวมพอร์ต {total} รายการที่ถือครอง {holdings} ส่วนต่าง {difference} โปรดอธิบายส่วนต่างเพื่อเปลี่ยนวิธีนับ |  | |
| `adjustmentAccountLabel` | Which account the difference belongs to | ส่วนต่างเป็นของบัญชีใด |  | |
| `adjustmentAmountLabel` | Adjustment (use a minus sign for a decrease) | จำนวนที่ปรับ (ใช้เครื่องหมายลบสำหรับการลดลง) | Minus-sign instruction: check wording. | |
| `adjustmentReasonLabel` | Reason | เหตุผล |  | |
| `newGroupHeading` | New portfolio group | กลุ่มพอร์ตใหม่ |  | |
| `groupTotalLabel` | Portfolio total account | บัญชียอดรวมของพอร์ต |  | |
| `groupHoldingsLabel` | Holding accounts | บัญชีรายการที่ถือครอง |  | |
| `createGroupAction` | Create group | สร้างกลุ่ม |  | |
| `entryTitle` | New entry | รายการใหม่ |  | |
| `entryTypeLabel` | Type | ประเภท |  | |
| `entryTypeIncome` | Income | รายรับ |  | |
| `entryTypeRefund` | Refund | เงินคืน |  | |
| `entryTypeReversal` | Reversal | การกลับรายการ | Accounting term "กลับรายการ". Will non-accountants understand it? | |
| `entryTypeTransfer` | Transfer | การโอน |  | |
| `entryTypeOpening` | Opening value | ยอดเริ่มต้น |  | |
| `entryTypeValuation` | Valuation | การประเมินมูลค่า |  | |
| `entryTypeReconciliation` | Balance check | การตรวจยอด |  | |
| `entryTypeOwnershipAdjustment` | Ownership adjustment | การปรับสัดส่วนความเป็นเจ้าของ |  | |
| `entryNoAccounts` | Add an account first. | โปรดเพิ่มบัญชีก่อน |  | |
| `entryDateLabel` | Date | วันที่ |  | |
| `entryCategoryLabel` | Category | หมวดหมู่ |  | |
| `entryNoCategory` | No category | ไม่มีหมวดหมู่ |  | |
| `keepDraftAction` | Keep as draft | เก็บเป็นฉบับร่าง |  | |
| `discardDraftAction` | Discard draft | ทิ้งฉบับร่าง |  | |
| `refundOffsetsLabel` | What does this refund offset? | เงินคืนนี้หักล้างกับอะไร |  | |
| `refundOffsetsExpense` | An expense | รายจ่าย |  | |
| `refundFromHistoryHint` | To refund a specific expense, open it in History. | หากต้องการคืนเงินของรายจ่ายรายการใด ให้เปิดรายการนั้นในประวัติ |  | |
| `dateTextLabel` | Or type or paste a date (optional) | หรือพิมพ์หรือวางวันที่ (ไม่บังคับ) |  | |
| `dateTextHelper` | For example 2026-04-03 or 03/04/2026 | เช่น 2026-04-03 หรือ 03/04/2026 |  | |
| `dateReadsAs` | Reads as {date} ({order}, {calendar}) | อ่านได้เป็น {date} ({order}, {calendar}) |  | |
| `dateCandidateReading` | Read as {order}, {calendar} | อ่านแบบ {order}, {calendar} |  | |
| `dateOrderDayMonthYear` | day/month/year | วัน/เดือน/ปี |  | |
| `dateOrderMonthDayYear` | month/day/year | เดือน/วัน/ปี |  | |
| `dateOrderYearMonthDay` | year-month-day | ปี-เดือน-วัน |  | |
| `templatesTitle` | Drafts and templates | ฉบับร่างและแม่แบบ |  | |
| `draftsHeading` | Drafts | ฉบับร่าง |  | |
| `draftsEmpty` | No drafts. | ไม่มีฉบับร่าง |  | |
| `draftNoAccount` | no account yet | ยังไม่มีบัญชี |  | |
| `draftNoAmount` | no amount yet | ยังไม่มีจำนวนเงิน |  | |
| `draftDateToConfirm` | date to confirm: {text} | วันที่ที่ต้องยืนยัน: {text} |  | |
| `draftOther` | A saved change waiting for review | การเปลี่ยนแปลงที่บันทึกไว้และรอการตรวจสอบ |  | |
| `resumeDraftAction` | Continue | ทำต่อ |  | |
| `dueHeading` | Arrived from your templates | รายการจากแม่แบบที่ถึงรอบแล้ว |  | |
| `dueEmpty` | Nothing has arrived from your templates. | ยังไม่มีรายการจากแม่แบบ |  | |
| `dueOccurrence` | {template} for {date} | {template} สำหรับ {date} |  | |
| `createDraftAction` | Create draft | สร้างฉบับร่าง |  | |
| `dismissAction` | Dismiss | ข้าม | "ข้าม" = skip. Does it fit dismissing an arrived template occurrence? | |
| `templatesHeading` | Templates | แม่แบบ |  | |
| `templatesEmpty` | No templates. | ไม่มีแม่แบบ |  | |
| `newTemplateAction` | New template | แม่แบบใหม่ |  | |
| `editTemplateAction` | Edit template | แก้ไขแม่แบบ |  | |
| `archiveTemplateAction` | Archive template | เก็บแม่แบบ | "เก็บ" can read as "save/keep" rather than archive/hide (เก็บถาวร / ซ่อน?). | |
| `monthlyOn` | Monthly on day {day} from {date} | ทุกเดือนวันที่ {day} ตั้งแต่ {date} |  | |
| `templateNameLabel` | Template name | ชื่อแม่แบบ |  | |
| `templateAmountLabel` | Default amount (optional) | จำนวนเงินเริ่มต้น (ไม่บังคับ) |  | |
| `templateMonthlyLabel` | Repeats monthly | ทำซ้ำทุกเดือน |  | |
| `templateDayLabel` | Day of the month | วันที่ของเดือน |  | |
| `templateStartsLabel` | Starts on | เริ่มวันที่ |  | |
| `saveTemplateAction` | Save template | บันทึกแม่แบบ |  | |
| `categoriesHeading` | Categories | หมวดหมู่ |  | |
| `categoriesEmpty` | No categories. | ไม่มีหมวดหมู่ |  | |
| `categoryNameLabel` | New category name | ชื่อหมวดหมู่ใหม่ |  | |
| `addCategoryAction` | Add category | เพิ่มหมวดหมู่ |  | |
| `historyTitle` | History | ประวัติ |  | |
| `historyFiltersHeading` | Filters | ตัวกรอง |  | |
| `historyFromLabel` | From | ตั้งแต่ |  | |
| `historyToLabel` | To | ถึง |  | |
| `historyAccountsLabel` | Accounts | บัญชี |  | |
| `historyTypesLabel` | Types | ประเภท |  | |
| `historyCategoriesLabel` | Categories | หมวดหมู่ |  | |
| `historyClearFilters` | Clear account, type and category filters | ล้างตัวกรองบัญชี ประเภท และหมวดหมู่ |  | |
| `historyEntriesHeading` | Entries | รายการ |  | |
| `historyEmpty` | No entries match. | ไม่มีรายการที่ตรงกัน |  | |
| `historyLoadMore` | Show more | แสดงเพิ่มเติม |  | |
| `historyMovement` | {account}: {amount} | {account}: {amount} | No Thai words; format/symbols only. Check how TalkBack/VoiceOver read the symbols ("→", "·", ":") in Thai and English. | |
| `historyLinked` | Linked to an earlier entry | เชื่อมโยงกับรายการก่อนหน้า |  | |
| `historyCategory` | Category: {name} | หมวดหมู่: {name} |  | |
| `refundOrReverseAction` | Refund or reverse | คืนเงินหรือกลับรายการ |  | |
| `reverseAction` | Reverse | กลับรายการ | Accounting term "กลับรายการ". Will non-accountants understand it? | |
| `cashFlowHeading` | Income and expenses | รายรับและรายจ่าย |  | |
| `cashFlowScope` | All accounts, {from} to {to} | ทุกบัญชี ตั้งแต่ {from} ถึง {to} |  | |
| `cashFlowNone` | No income or expenses in this period. | ไม่มีรายรับหรือรายจ่ายในช่วงนี้ |  | |
| `cashFlowLine` | {label}: {amount} | {label}: {amount} | No Thai words; format/symbols only. Check how TalkBack/VoiceOver read the symbols ("→", "·", ":") in Thai and English. | |
| `cashFlowIncome` | Income | รายรับ |  | |
| `cashFlowIncomeReversals` | Income reversed | รายรับที่กลับรายการ |  | |
| `cashFlowNetIncome` | Net income | รายรับสุทธิ |  | |
| `cashFlowExpense` | Expenses | รายจ่าย |  | |
| `cashFlowRefunds` | Refunds | เงินคืน |  | |
| `cashFlowExpenseReversals` | Expenses reversed | รายจ่ายที่กลับรายการ |  | |
| `cashFlowNetExpense` | Net expenses (after refunds and reversals) | รายจ่ายสุทธิ (หลังหักเงินคืนและการกลับรายการ) |  | |
| `cashFlowPending` | Some entries are not counted until they are classified: | บางรายการยังไม่นับรวมจนกว่าจะระบุประเภท: |  | |
| `refundTitle` | Refund or reversal | เงินคืนหรือการกลับรายการ |  | |
| `refundOriginal` | Original: {type} {amount} on {date} | รายการเดิม: {type} {amount} วันที่ {date} |  | |
| `refundRemaining` | Still open to refund or reverse: {amount} | ยังคืนเงินหรือกลับรายการได้อีก: {amount} |  | |
| `refundRemainingUnknown` | The remaining amount is unknown. | ไม่ทราบจำนวนที่เหลือ |  | |
| `refundNotPossible` | This entry can't be refunded or reversed. | รายการนี้คืนเงินหรือกลับรายการไม่ได้ |  | |
| `refundKindLabel` | What is this? | รายการนี้คืออะไร |  | |
| `refundKindReversalHint` | Undoes part of this entry on the same account. | ยกเลิกบางส่วนของรายการนี้ในบัญชีเดียวกัน |  | |
| `overviewHistory` | History | ประวัติ |  | |
| `overviewDrafts` | Drafts and templates | ฉบับร่างและแม่แบบ |  | |
| `historyEntryTitle` | {type} · {date} | {type} · {date} | No Thai words; format/symbols only. Check how TalkBack/VoiceOver read the symbols ("→", "·", ":") in Thai and English. | |
| `transferTitle` | Transfer between your accounts | โอนระหว่างบัญชีของคุณ |  | |
| `transferFromLabel` | From | จาก |  | |
| `transferToLabel` | To | ไปยัง |  | |
| `transferUntrackedSide` | An account I own that is not tracked here | บัญชีของฉันที่ไม่ได้ติดตามในแอปนี้ |  | |
| `transferUntrackedLabel` | Name of the untracked account | ชื่อบัญชีที่ไม่ได้ติดตาม |  | |
| `transferAmountLabel` | Amount | จำนวนเงิน |  | |
| `transferSentAmountLabel` | Amount sent | จำนวนที่ส่ง |  | |
| `transferReceivedAmountLabel` | Amount received | จำนวนที่ได้รับ |  | |
| `transferImpliedRate` | Rate from these amounts: {rate} | อัตราจากจำนวนเหล่านี้: {rate} |  | |
| `transferRateEvidenceHint` | Optional: a rate you were quoted, kept only as dated evidence. Both amounts above stay authoritative. | ไม่บังคับ: อัตราที่คุณได้รับแจ้ง ซึ่งเก็บไว้เป็นหลักฐานตามวันที่เท่านั้น จำนวนทั้งสองข้างต้นยังเป็นข้อมูลหลัก |  | |
| `transferRateLabel` | Quoted rate: {source} per 1 {destination} | อัตราที่ได้รับแจ้ง: {source} ต่อ 1 {destination} |  | |
| `transferFeeHeading` | Fee | ค่าธรรมเนียม |  | |
| `transferFeeHint` | A fee is recorded as a separate expense with this transfer. | ค่าธรรมเนียมจะถูกบันทึกเป็นรายจ่ายแยกต่างหากพร้อมการโอนนี้ |  | |
| `transferFeeLabel` | Fee (optional) | ค่าธรรมเนียม (ไม่บังคับ) |  | |
| `transferFeePaidFrom` | Paid from {account} | จ่ายจาก {account} |  | |
| `reviewChangesAction` | Review changes | ตรวจสอบการเปลี่ยนแปลง |  | |
| `confirmTransferAction` | Confirm transfer | ยืนยันการโอน |  | |
| `previewHeading` | What this will change | สิ่งที่จะเปลี่ยนแปลง |  | |
| `previewBalance` | {account}: {before} → {after} | {account}: {before} → {after} | No Thai words; format/symbols only. Check how TalkBack/VoiceOver read the symbols ("→", "·", ":") in Thai and English. | |
| `previewSelection` | {account} choice: {before} → {after} | ตัวเลือกของ {account}: {before} → {after} |  | |
| `previewNewIssue` | Needs review: {issue} | ต้องตรวจสอบ: {issue} |  | |
| `fxRateLine` | {rate} {quote} per 1 {base} | {rate} {quote} ต่อ 1 {base} |  | |
| `fxTitle` | Exchange rates | อัตราแลกเปลี่ยน |  | |
| `fxIntro` | Rates you enter apply only to their exact date. A missing rate is never taken from another date; totals are then shown per currency. | อัตราที่คุณกรอกใช้ได้เฉพาะวันที่นั้นเท่านั้น ระบบไม่นำอัตราจากวันอื่นมาใช้แทน และจะแสดงยอดรวมแยกตามสกุลเงินแทน |  | |
| `fxRecordsHeading` | Recorded rates | อัตราที่บันทึกไว้ |  | |
| `fxEmpty` | No rates recorded. | ยังไม่มีอัตราที่บันทึกไว้ |  | |
| `fxRecordLine` | {rate} on {date} | {rate} ณ วันที่ {date} |  | |
| `fxSourceLine` | Source: {source} | แหล่งที่มา: {source} |  | |
| `fxInUse` | Used for totals on this date | ใช้คำนวณยอดรวมของวันนี้ |  | |
| `fxReplaced` | Replaced; kept for your records | ถูกแทนที่แล้ว เก็บไว้เป็นประวัติ |  | |
| `fxRetired` | Retired: {reason} | เลิกใช้แล้ว: {reason} |  | |
| `fxWithTransfer` | Recorded with a transfer | บันทึกพร้อมการโอน |  | |
| `fxReplaceAction` | Replace | แทนที่ |  | |
| `fxRetireAction` | Retire | เลิกใช้ |  | |
| `fxRetireTitle` | Retire this rate? | เลิกใช้อัตรานี้หรือไม่ |  | |
| `fxRetireBody` | It stops being used for totals but stays stored for your records. | อัตรานี้จะไม่ถูกใช้คำนวณยอดรวมอีก แต่ยังเก็บไว้เป็นประวัติ |  | |
| `fxNewHeading` | Add a rate | เพิ่มอัตรา |  | |
| `fxReplaceHeading` | Replace the rate | แทนที่อัตรา |  | |
| `fxBaseLabel` | 1 unit of | 1 หน่วยของ |  | |
| `fxQuoteLabel` | Is worth | มีค่าเท่ากับ |  | |
| `fxRateLabel` | {quote} per 1 {base} | {quote} ต่อ 1 {base} |  | |
| `fxDateLabel` | Rate date | วันที่ของอัตรา |  | |
| `fxSourceLabel` | Where the rate came from | แหล่งที่มาของอัตรา |  | |
| `fxSaveAction` | Save rate | บันทึกอัตรา |  | |
| `untrackedTitle` | Incomplete transfers | การโอนที่ยังไม่ครบ |  | |
| `untrackedIntro` | These transfers involve an account you own that is not tracked here, so whole wealth is incomplete. Link the account to complete the same transfer; nothing is added twice. | การโอนเหล่านี้เกี่ยวข้องกับบัญชีของคุณที่ไม่ได้ติดตามในแอปนี้ ความมั่งคั่งทั้งหมดจึงยังไม่ครบ เชื่อมโยงบัญชีเพื่อให้การโอนเดิมครบถ้วน โดยไม่มีการนับซ้ำ |  | |
| `untrackedEmpty` | No incomplete transfers. | ไม่มีการโอนที่ยังไม่ครบ |  | |
| `untrackedIncoming` | {from} → {to}: {amount} | {from} → {to}: {amount} | No Thai words; format/symbols only. Check how TalkBack/VoiceOver read the symbols ("→", "·", ":") in Thai and English. | |
| `untrackedOutgoing` | {from} → {to}: {amount} | {from} → {to}: {amount} | No Thai words; format/symbols only. Check how TalkBack/VoiceOver read the symbols ("→", "·", ":") in Thai and English. | |
| `untrackedLinkHeading` | Link the untracked side to | เชื่อมโยงฝั่งที่ไม่ได้ติดตามกับ |  | |
| `untrackedCounterpartLabel` | Amount on that account | จำนวนในบัญชีนั้น |  | |
| `untrackedRebaseLabel` | This account's opening value, dated after the transfer, already includes it | ยอดเริ่มต้นของบัญชีนี้ซึ่งลงวันที่หลังการโอน รวมการโอนนี้ไว้แล้ว |  | |
| `untrackedLinkAction` | Link account | เชื่อมโยงบัญชี |  | |
| `overviewTransfer` | Transfer | โอนเงิน |  | |
| `overviewFx` | Exchange rates | อัตราแลกเปลี่ยน |  | |
| `overviewUntracked` | Incomplete transfers | การโอนที่ยังไม่ครบ |  | |
| `observationTitle` | Update a value | อัปเดตมูลค่า |  | |
| `observationKindLabel` | What is this total? | ยอดรวมนี้คืออะไร |  | |
| `observationValuation` | A current value (for example an investment) | มูลค่าปัจจุบัน (เช่น การลงทุน) |  | |
| `observationReconciliation` | A statement balance (to reconcile) | ยอดตามรายการเดินบัญชี (เพื่อกระทบยอด) |  | |
| `observationDateLabel` | Value as of | มูลค่า ณ วันที่ |  | |
| `observationLedgerBalance` | Recorded balance at the close of {date}: {balance} | ยอดคงเหลือที่บันทึกไว้ ณ สิ้นวันที่ {date}: {balance} |  | |
| `observationTargetLabel` | New total you own | ยอดรวมใหม่ที่คุณเป็นเจ้าของ |  | |
| `observationDerived` | Adjustment the app will record: {amount} | ส่วนปรับที่แอปจะบันทึก: {amount} |  | |
| `observationSaveAction` | Save value | บันทึกมูลค่า |  | |
| `coverageHeading` | Which same-day records does this total include? | ยอดรวมนี้รวมรายการในวันเดียวกันรายการใดบ้าง |  | |
| `coverageExplanation` | Their order on that day is not known, so tell the app whether each one is already in the total. Nothing is saved as reconciled until you answer. | ไม่ทราบลำดับของรายการเหล่านี้ในวันนั้น โปรดระบุว่าแต่ละรายการรวมอยู่ในยอดรวมแล้วหรือไม่ ระบบจะไม่บันทึกว่ากระทบยอดแล้วจนกว่าคุณจะตอบ |  | |
| `coverageIncluded` | Already included in the total | รวมอยู่ในยอดรวมแล้ว |  | |
| `coverageExcluded` | Happened after the total | เกิดขึ้นหลังยอดรวม | Literal translation; check it means "this happened after the total was taken". | |
| `saleTitle` | Record a sale | บันทึกการขาย |  | |
| `saleInvestmentLabel` | Investment sold | การลงทุนที่ขาย |  | |
| `saleCashLabel` | Proceeds go to | เงินที่ได้เข้าบัญชี |  | |
| `saleRecordedValue` | Recorded value at the close of {date}: {balance} | มูลค่าที่บันทึกไว้ ณ สิ้นวันที่ {date}: {balance} |  | |
| `saleKindLabel` | How much was sold? | ขายไปเท่าใด |  | |
| `saleFull` | All of it | ทั้งหมด |  | |
| `salePartial` | Part of it | บางส่วน |  | |
| `saleRemovedLabel` | Recorded value of the part sold | มูลค่าที่บันทึกไว้ของส่วนที่ขาย |  | |
| `saleGrossLabel` | Proceeds before fees | เงินที่ได้ก่อนหักค่าธรรมเนียม |  | |
| `saleCashProceedsLabel` | Proceeds received before fees | เงินที่ได้รับก่อนหักค่าธรรมเนียม |  | |
| `saleNetLabel` | Or proceeds after fees | หรือเงินที่ได้หลังหักค่าธรรมเนียม |  | |
| `saleFeeLabel` | Fee | ค่าธรรมเนียม |  | |
| `saleFeeConfirmLabel` | I confirm this fee (needed to work out proceeds before fees) | ฉันยืนยันค่าธรรมเนียมนี้ (จำเป็นเพื่อคำนวณเงินที่ได้ก่อนหักค่าธรรมเนียม) |  | |
| `saleSaveAction` | Save sale | บันทึกการขาย |  | |
| `reviewTitle` | Review your choices | ตรวจสอบตัวเลือกของคุณ |  | |
| `reviewEmpty` | Every account has a current choice. | ทุกบัญชีมีตัวเลือกที่เป็นปัจจุบันแล้ว |  | |
| `reviewKeepAction` | Confirm {amount} again | ยืนยัน {amount} อีกครั้ง |  | |
| `reviewFullAction` | Use the full balance | ใช้ยอดคงเหลือทั้งหมด |  | |
| `reviewChangeAction` | Choose something else | เลือกอย่างอื่น |  | |
| `overviewObservation` | Update a value | อัปเดตมูลค่า |  | |
| `overviewSale` | Record a sale | บันทึกการขาย |  | |
| `overviewReview` | Review choices | ตรวจสอบตัวเลือก |  | |

