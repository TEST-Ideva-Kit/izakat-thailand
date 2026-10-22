# Thai string native-speaker review: capture inbox, backup and restore (005 T010/T017 appendix, for T025)

**Snapshot:** extracted on 2026-10-18 from `apps/mobile/lib/l10n/app_th.arb` (sha256 `0cfaff9d5571c35f618516ff432b428e2278ec55fcba54a1fff00a21419be44b`) and `app_en.arb` (sha256 `151b023d64c0872740072aa54e3364b00baf3a1d733a872c47f5dea2d78b1a3f`). 173 new keys (`capture*`, `backup*`, `restoreBackup*`, `restoreOutcome*`, `restoreRefusal*`, `delivery*`, `settingsBackupHeading`) plus 2 revised 002 keys. Thai and English define the same keys. **Re-extract before the review session** if either hash has changed.

**Revised 2026-10-22 (T028/T029):** 5 keys revised in place below (`captureImageUnavailable`, `deliveryNotAvailable`, `reportsExportNotAvailable`; `backupSameInstallLimitation` renamed `backupKeepCopyElsewhere`; `restoreBackupOutboxOnly` renamed `restoreBackupSources`) and 7 keys added (section "T028/T029 additions" at the end). The hashes above are of the 2026-10-18 snapshot; re-extract before the session.

**Status:** not reviewed. The Thai text was written by the developer, not reviewed by a native speaker. This is part of the deferred human gate T025 (005 D-12); T025 stays unchecked. Record the reviewer as a role (for example "native Thai speaker, finance-literate, not on the build team").

## How to review

Follow the procedure of the 002 sheet ([../../002-core-ledger/validation/thai-string-review.md](../../002-core-ledger/validation/thai-string-review.md), "How to review"): read each Thai string next to its English source and on the screen; record `OK`, `Change → <new Thai>` or `Question` in the Verdict column of a copy of this file, not in the ARB. A wording change belongs to T010 or T017 and needs `flutter gen-l10n`, `test/presentation/capture_test.dart`, `test/presentation/recovery_test.dart` and `test/release_scope_test.dart` rerun.

## Cross-cutting questions (answer once)

1. **Passphrase term.** The release-scope rule forbids "password" and รหัสผ่าน in every non-planning string, so the backup secret is a "backup passphrase" / วลีรหัสสำรองข้อมูล (short form วลีรหัส). Is วลีรหัส understood as a typed secret phrase, distinct from the phone's screen lock?

2. **Dismiss vs delete.** "Dismiss" is ปัดตก (kept, fingerprint retained) and "Delete" is ลบ (image, text and fingerprint removed). Are the two clearly different actions to a Thai reader?

3. **Field states.** "Not read" is อ่านไม่ได้; "Read from the slip" อ่านจากสลิป; "Several readings — choose one" อ่านได้หลายแบบ — โปรดเลือก. Does อ่านไม่ได้ risk reading as "unreadable image" rather than "no value was read"?

4. **Direction.** เงินเข้า (รายรับ) / เงินออก (รายจ่าย) / โอนระหว่างบัญชีของฉันเอง: natural for bank-transfer slips?

5. **Keeping a copy elsewhere** (`backupKeepCopyElsewhere`, formerly `backupSameInstallLimitation`, revised 2026-10-22) must say plainly that a backup kept only on this phone does not survive losing or resetting it, and that “Save or share” keeps a copy elsewhere.

6. **Fingerprint.** `captureDeleteBody` uses ลายนิ้วมือของรูปภาพ for the image fingerprint (SHA-256). Could it be confused with the biometric fingerprint mentioned in `backupSeparateFromDeviceLock`? Suggest another word if so.

## Revised 002 keys (T016 carry-over)

| Key | English (new) | Thai (new) | Thai (before) | Verdict |
|---|---|---|---|---|
| `deleteDataExplanation` | This permanently removes every account, entry, draft, setting, inbox slip and backup this app stored on this device, and its encryption key. It can't be undone. | การดำเนินการนี้จะลบบัญชี รายการ ฉบับร่าง การตั้งค่า สลิปในกล่อง และข้อมูลสำรองทั้งหมดที่แอปนี้เก็บไว้ในอุปกรณ์นี้ รวมถึงกุญแจเข้ารหัสอย่างถาวร ย้อนกลับไม่ได้ | การดำเนินการนี้จะลบบัญชี รายการ ฉบับร่าง และการตั้งค่าทั้งหมดที่แอปนี้เก็บไว้ในอุปกรณ์นี้ รวมถึงกุญแจเข้ารหัสอย่างถาวร ย้อนกลับไม่ได้ และไม่มีข้อมูลสำรองให้กู้คืน | |
| `deletionSeparateCopies` | Backups or files you exported, copies you shared with other apps or people, and original photos are stored separately and are not deleted. | ข้อมูลสำรองหรือไฟล์ที่คุณส่งออก สำเนาที่คุณแชร์ให้แอปหรือบุคคลอื่น และรูปภาพต้นฉบับ เก็บแยกต่างหากและจะไม่ถูกลบ | รูปภาพต้นฉบับและไฟล์ที่คุณส่งออกไว้เก็บแยกต่างหากและจะไม่ถูกลบ | |

## P0: posting, field states, duplicates and dismiss/delete (55 keys)

| Key | English source | Thai (current) | Verdict |
|---|---|---|---|
| `captureInboxIntro` | Slips wait here until you check them. Nothing is added to your records until you confirm. | สลิปจะรออยู่ที่นี่จนกว่าคุณจะตรวจสอบ ไม่มีสิ่งใดถูกบันทึกลงในรายการของคุณจนกว่าคุณจะยืนยัน | |
| `captureImageUnavailable` | Adding a slip from a photo isn't available on this phone. You can enter it manually. | การเพิ่มสลิปจากรูปภาพใช้ไม่ได้บนโทรศัพท์เครื่องนี้ คุณกรอกสลิปเองได้ | |
| `captureStateConfirming` | Finishing — completes when your data is available again | กำลังบันทึก — จะเสร็จเมื่อข้อมูลของคุณพร้อมใช้งานอีกครั้ง | |
| `captureStatePosted` | Posted | บันทึกแล้ว | |
| `captureStateDismissed` | Dismissed | ปัดตกแล้ว | |
| `captureItemPossibleDuplicate` | Possible duplicate | อาจซ้ำกัน | |
| `captureReviewIntro` | Check each value against the slip. Nothing is posted until you choose what it records, the account and the date, and confirm. | ตรวจสอบทุกค่ากับสลิป จะไม่มีการบันทึกจนกว่าคุณจะเลือกประเภท บัญชี และวันที่ แล้วกดยืนยัน | |
| `captureOcrNotRun` | Text has not been read from this image yet. Enter the values from the slip. | ยังไม่ได้อ่านข้อความจากรูปภาพนี้ กรอกค่าจากสลิปได้เลย | |
| `captureOcrRecognized` | Text was read on this phone. Check every value. | อ่านข้อความบนโทรศัพท์เครื่องนี้แล้ว โปรดตรวจสอบทุกค่า | |
| `captureOcrUnavailable` | Reading text from images is not available in this build. Enter the values from the slip. | การอ่านข้อความจากรูปภาพยังไม่มีในรุ่นนี้ กรอกค่าจากสลิปได้เลย | |
| `captureOcrUnsupportedImage` | This image can't be read. Enter the values from the slip. | รูปภาพนี้อ่านไม่ได้ กรอกค่าจากสลิปได้เลย | |
| `captureOcrFailed` | Reading the text failed. Enter the values from the slip. | อ่านข้อความไม่สำเร็จ กรอกค่าจากสลิปได้เลย | |
| `captureFieldRead` | Read from the slip | อ่านจากสลิป | |
| `captureFieldNotRead` | Not read | อ่านไม่ได้ | |
| `captureFieldAmbiguous` | Several readings — choose one | อ่านได้หลายแบบ — โปรดเลือก | |
| `captureFieldUserEntered` | Entered by you | คุณกรอกเอง | |
| `captureFieldUserCorrected` | Corrected by you | คุณแก้ไขแล้ว | |
| `captureDirectionHeading` | What does this slip record? | สลิปนี้เป็นรายการแบบใด | |
| `captureDirectionIncome` | Money received (income) | เงินเข้า (รายรับ) | |
| `captureDirectionSpending` | Money paid (spending) | เงินออก (รายจ่าย) | |
| `captureDirectionTransfer` | Transfer between my own accounts | โอนระหว่างบัญชีของฉันเอง | |
| `captureConfirmAction` | Confirm and post | ยืนยันและบันทึก | |
| `captureDismissAction` | Dismiss | ปัดตก | |
| `captureDismissTitle` | Dismiss this slip? | ปัดตกสลิปนี้ไหม | |
| `captureDismissBody` | The slip stays in the inbox as dismissed, with its image, so the same image is recognised if you add it again. Nothing in your records changes. | สลิปจะยังอยู่ในกล่องในสถานะปัดตกพร้อมรูปภาพ เพื่อให้จำรูปเดิมได้หากเพิ่มอีกครั้ง รายการของคุณไม่เปลี่ยนแปลง | |
| `captureDeleteAction` | Delete slip | ลบสลิป | |
| `captureDeleteTitle` | Delete this slip? | ลบสลิปนี้ไหม | |
| `captureDeleteBody` | This removes the slip, its image, the text read from it and its fingerprint from iZakat. Nothing in your records changes. The original photo elsewhere on your phone is not deleted. | การลบจะนำสลิป รูปภาพ ข้อความที่อ่านได้ และลายนิ้วมือของรูปภาพออกจาก iZakat รายการของคุณไม่เปลี่ยนแปลง และรูปภาพต้นฉบับในโทรศัพท์จะไม่ถูกลบ | |
| `captureDeletePostedRefused` | This slip is linked to an entry. Void the entry in history first. | สลิปนี้ผูกกับรายการแล้ว โปรดยกเลิกรายการในประวัติก่อน | |
| `captureDeleteConfirmingRefused` | This slip is still being posted. It can be deleted after that finishes. | สลิปนี้ยังบันทึกไม่เสร็จ ลบได้หลังจากบันทึกเสร็จแล้ว | |
| `capturePostedTitle` | Posted to your records | บันทึกลงในรายการของคุณแล้ว | |
| `capturePostedCorrections` | To change it, correct or void the entry in history. | หากต้องการเปลี่ยน ให้แก้ไขหรือยกเลิกรายการในประวัติ | |
| `captureDuplicateTitle` | Possible duplicate | อาจเป็นรายการซ้ำ | |
| `captureDuplicateIntro` | This slip looks like a payment already in iZakat. Nothing was merged or removed. | สลิปนี้คล้ายกับรายการที่มีอยู่แล้วใน iZakat ไม่มีการรวมหรือลบสิ่งใด | |
| `captureDuplicateAmountDate` | Same amount and currency, dated within one day | จำนวนเงินและสกุลเงินเท่ากัน วันที่ห่างกันไม่เกินหนึ่งวัน | |
| `captureDuplicateReference` | Same reference number | เลขที่รายการเดียวกัน | |
| `captureDuplicateOtherSlip` | Another slip in the inbox | สลิปอื่นในกล่อง | |
| `captureDuplicateOtherEntry` | An entry in your records | รายการในบันทึกของคุณ | |
| `captureSeparateAction` | This is a separate payment | นี่เป็นรายการแยกกัน | |
| `captureSameAction` | It's the same payment | เป็นรายการเดียวกัน | |
| `captureDuplicateSeparateRecorded` | Recorded as a separate payment. | บันทึกว่าเป็นรายการแยกกันแล้ว | |
| `captureDuplicateSameRecorded` | Recorded as the same payment. You can dismiss this slip. | บันทึกว่าเป็นรายการเดียวกันแล้ว คุณปัดตกสลิปนี้ได้ | |
| `captureDuplicateDecide` | Decide on each possible duplicate before posting. | โปรดตัดสินใจเรื่องรายการที่อาจซ้ำทุกรายการก่อนบันทึก | |
| `captureIssueNotAwaitingReview` | This slip can no longer be changed. | สลิปนี้แก้ไขไม่ได้แล้ว | |
| `captureIssueDirectionRequired` | Choose what the slip records. | โปรดเลือกประเภทของสลิป | |
| `captureIssueAccountRequired` | Choose the account. | โปรดเลือกบัญชี | |
| `captureIssueTransferAccountsRequired` | Choose both accounts of the transfer. | โปรดเลือกทั้งสองบัญชีของการโอน | |
| `captureIssueTransferAccountsSame` | Choose two different accounts. | โปรดเลือกบัญชีที่ต่างกัน | |
| `captureIssueAmountRequired` | Enter the amount. | โปรดกรอกจำนวนเงิน | |
| `captureIssueAmountInvalid` | Enter an amount above zero, with no more decimals than the currency uses. | โปรดกรอกจำนวนเงินที่มากกว่าศูนย์ และมีทศนิยมไม่เกินที่สกุลเงินใช้ | |
| `captureIssueCurrencyRequired` | Enter the currency. | โปรดกรอกสกุลเงิน | |
| `captureIssueCurrencyUnsupported` | This currency isn't supported. | ยังไม่รองรับสกุลเงินนี้ | |
| `captureIssueDateRequired` | Choose or type the date. | โปรดเลือกหรือพิมพ์วันที่ | |
| `captureIssueDateMismatch` | The date doesn't match the slip. Choose or type it again. | วันที่ไม่ตรงกับสลิป โปรดเลือกหรือพิมพ์อีกครั้ง | |
| `capturePending` | Your confirmation is saved and will finish when your data is available again. It will not be posted twice. | บันทึกการยืนยันไว้แล้ว และจะทำต่อให้เสร็จเมื่อข้อมูลพร้อมใช้งาน จะไม่มีการบันทึกซ้ำ | |

## P0: backup passphrase, warnings and restore outcomes (44 keys)

| Key | English source | Thai (current) | Verdict |
|---|---|---|---|
| `backupForgottenWarning` | Nobody, including iZakat, can recover a forgotten backup passphrase. Without it the backup can't be opened. | ไม่มีใคร รวมถึง iZakat กู้วลีรหัสสำรองข้อมูลที่ลืมได้ หากไม่มีวลีรหัสจะเปิดข้อมูลสำรองไม่ได้ | |
| `backupSeparateFromDeviceLock` | The backup passphrase is separate from your fingerprint, face unlock and screen lock. | วลีรหัสสำรองข้อมูลแยกจากลายนิ้วมือ การปลดล็อกด้วยใบหน้า และการล็อกหน้าจอ | |
| `backupKeepCopyElsewhere` | Backups are kept inside iZakat on this phone. To be protected if the phone is lost or reset, or if iZakat is removed, use “Save or share” to keep a copy somewhere else. | ข้อมูลสำรองเก็บไว้ใน iZakat บนโทรศัพท์เครื่องนี้ หากต้องการให้ปลอดภัยเมื่อโทรศัพท์สูญหาย ถูกรีเซ็ต หรือ iZakat ถูกลบ ให้ใช้ “บันทึกหรือแชร์” เพื่อเก็บสำเนาไว้ที่อื่น | |
| `backupPolicyRules` | Use 12 to 128 characters: letters, digits, spaces, punctuation or Thai. Don't start with "raw:" or "x'". | ใช้ 12 ถึง 128 ตัวอักษร: ตัวอักษร ตัวเลข ช่องว่าง เครื่องหมายวรรคตอน หรืออักษรไทย และห้ามขึ้นต้นด้วย "raw:" หรือ "x'" | |
| `backupPassphraseLabel` | Backup passphrase | วลีรหัสสำรองข้อมูล | |
| `backupPassphraseConfirmLabel` | Backup passphrase again | วลีรหัสสำรองข้อมูลอีกครั้ง | |
| `backupUnderstand` | I understand a forgotten backup passphrase can't be recovered | ฉันเข้าใจว่าวลีรหัสสำรองข้อมูลที่ลืมจะกู้คืนไม่ได้ | |
| `backupCreatedVerified` | Backup created and verified | สร้างและตรวจสอบข้อมูลสำรองแล้ว | |
| `deliveryNotAvailable` | Save or share isn't available on this phone. The backup stays inside iZakat. | การบันทึกหรือแชร์ใช้ไม่ได้บนโทรศัพท์เครื่องนี้ ข้อมูลสำรองยังอยู่ใน iZakat | |
| `deliveryDelivered` | The backup was handed over. | ส่งต่อข้อมูลสำรองแล้ว | |
| `deliveryCancelled` | Nothing was saved or shared. | ไม่มีการบันทึกหรือแชร์ | |
| `deliveryFailed` | Saving or sharing failed. The backup is still kept in iZakat. | บันทึกหรือแชร์ไม่สำเร็จ ข้อมูลสำรองยังอยู่ใน iZakat | |
| `backupIssueTooShort` | Use at least 12 characters. | ใช้อย่างน้อย 12 ตัวอักษร | |
| `backupIssueTooLong` | Use at most 128 characters. | ใช้ไม่เกิน 128 ตัวอักษร | |
| `backupIssueDisallowedCharacter` | Use only letters, digits, spaces, punctuation or Thai characters, with no emoji or other scripts. | ใช้ได้เฉพาะตัวอักษร ตัวเลข ช่องว่าง เครื่องหมายวรรคตอน หรืออักษรไทย ห้ามใช้อีโมจิหรืออักษรภาษาอื่น | |
| `backupIssueRawKeySyntax` | A backup passphrase can't start with "raw:" or "x'". | วลีรหัสสำรองข้อมูลห้ามขึ้นต้นด้วย "raw:" หรือ "x'" | |
| `backupIssueConfirmationMismatch` | The two entries don't match. | วลีรหัสที่กรอกสองครั้งไม่ตรงกัน | |
| `backupOutcomeCancelled` | The backup was cancelled. Nothing was kept. | ยกเลิกการสำรองข้อมูลแล้ว ไม่มีการเก็บสิ่งใดไว้ | |
| `backupOutcomeRetentionLimit` | {max} backups are already kept. Choose to replace the oldest one. | มีข้อมูลสำรองครบ {max} ชุดแล้ว โปรดเลือกแทนที่ชุดที่เก่าที่สุด | |
| `backupOutcomeStorageUnavailable` | Your records aren't available right now, so no backup was made. | ขณะนี้ข้อมูลของคุณไม่พร้อมใช้งาน จึงไม่ได้สร้างข้อมูลสำรอง | |
| `backupOutcomeStorageFull` | Not enough storage for a backup. Nothing was kept. | พื้นที่ไม่พอสำหรับข้อมูลสำรอง ไม่มีการเก็บสิ่งใดไว้ | |
| `backupOutcomeIoFailure` | The backup couldn't be written. Nothing was kept. | เขียนข้อมูลสำรองไม่ได้ ไม่มีการเก็บสิ่งใดไว้ | |
| `backupOutcomeVerificationFailed` | The backup failed its check and was not kept. Try again. | ข้อมูลสำรองไม่ผ่านการตรวจสอบจึงไม่ได้เก็บไว้ โปรดลองอีกครั้ง | |
| `restoreBackupIntro` | Restoring replaces all records on this phone with the backup. Nothing is merged. | การกู้คืนจะแทนที่รายการทั้งหมดบนโทรศัพท์เครื่องนี้ด้วยข้อมูลสำรอง ไม่มีการรวมข้อมูล | |
| `restoreBackupSources` | Choose a backup kept in iZakat on this phone, or import a backup file, for example one saved from another phone. | เลือกข้อมูลสำรองที่เก็บไว้ใน iZakat บนโทรศัพท์เครื่องนี้ หรือนำเข้าไฟล์ข้อมูลสำรอง เช่น ไฟล์ที่บันทึกไว้จากโทรศัพท์เครื่องอื่น | |
| `restoreBackupPassphraseLabel` | Backup passphrase | วลีรหัสสำรองข้อมูล | |
| `restoreBackupUnknownRules` | Saved estimates made under rules this version doesn't know ({ids}) are restored for viewing only. | ประมาณการที่บันทึกภายใต้กฎที่รุ่นนี้ไม่รู้จัก ({ids}) จะกู้คืนไว้ให้ดูได้อย่างเดียว | |
| `restoreBackupReplaceWarning` | Your current records on this phone will be replaced by this backup. Nothing is merged. | รายการปัจจุบันบนโทรศัพท์เครื่องนี้จะถูกแทนที่ด้วยข้อมูลสำรองนี้ ไม่มีการรวมข้อมูล | |
| `restoreBackupReplaceUnderstand` | I understand my current records will be replaced | ฉันเข้าใจว่ารายการปัจจุบันจะถูกแทนที่ | |
| `restoreBackupResetWarning` | Your current records can't be read. Restoring removes them and their key, as a reset does. | รายการปัจจุบันของคุณอ่านไม่ได้ การกู้คืนจะลบรายการเหล่านั้นและกุญแจของมัน เหมือนการรีเซ็ต | |
| `restoreBackupResetUnderstand` | I understand the unreadable records will be removed | ฉันเข้าใจว่ารายการที่อ่านไม่ได้จะถูกลบ | |
| `restoreBackupReplaceAction` | Replace my current records | แทนที่รายการปัจจุบันของฉัน | |
| `restoreOutcomeDamaged` | This file is damaged or is not an iZakat backup. Nothing changed. | ไฟล์นี้เสียหายหรือไม่ใช่ข้อมูลสำรองของ iZakat ไม่มีสิ่งใดเปลี่ยนแปลง | |
| `restoreOutcomeWrongPassphrase` | Passphrase incorrect. Nothing changed. You can try again. | วลีรหัสไม่ถูกต้อง ไม่มีสิ่งใดเปลี่ยนแปลง ลองอีกครั้งได้ | |
| `restoreOutcomeIncompatibleNewer` | Update the app to restore this backup. Nothing changed. | โปรดอัปเดตแอปเพื่อกู้คืนข้อมูลสำรองนี้ ไม่มีสิ่งใดเปลี่ยนแปลง | |
| `restoreOutcomeIncompatibleOlder` | This backup is too old for this version of the app. Nothing changed. | ข้อมูลสำรองนี้เก่าเกินกว่าที่แอปรุ่นนี้รองรับ ไม่มีสิ่งใดเปลี่ยนแปลง | |
| `restoreOutcomeIncompatibleFormat` | This backup uses a format this version can't read. Nothing changed. | ข้อมูลสำรองนี้ใช้รูปแบบที่แอปรุ่นนี้อ่านไม่ได้ ไม่มีสิ่งใดเปลี่ยนแปลง | |
| `restoreOutcomeStorageFull` | Not enough storage to restore. Nothing changed. | พื้นที่ไม่พอสำหรับการกู้คืน ไม่มีสิ่งใดเปลี่ยนแปลง | |
| `restoreOutcomeIoFailure` | The backup couldn't be read or written. Nothing changed. | อ่านหรือเขียนข้อมูลสำรองไม่ได้ ไม่มีสิ่งใดเปลี่ยนแปลง | |
| `restoreRefusalNotConfirmed` | Confirm the replacement first. | โปรดยืนยันการแทนที่ก่อน | |
| `restoreRefusalResetRequired` | Confirm that the unreadable records will be removed. | โปรดยืนยันว่ารายการที่อ่านไม่ได้จะถูกลบ | |
| `restoreRefusalIdentityConflict` | The records on this phone changed. Open the backup again. | รายการบนโทรศัพท์เครื่องนี้เปลี่ยนไปแล้ว โปรดเปิดข้อมูลสำรองอีกครั้ง | |
| `restoreRefusalNotReplaceable` | The records on this phone can't be replaced right now. Use the reset on the start screen instead. | ขณะนี้แทนที่รายการบนโทรศัพท์เครื่องนี้ไม่ได้ โปรดใช้การรีเซ็ตที่หน้าเริ่มต้นแทน | |
| `restoreRefusalCancelled` | The restore stopped because iZakat was closed or locked. Nothing changed. | การกู้คืนหยุดลงเพราะ iZakat ถูกปิดหรือล็อก ไม่มีสิ่งใดเปลี่ยนแปลง | |

## P1: other capture strings (42 keys)

| Key | English source | Thai (current) | Verdict |
|---|---|---|---|
| `captureInboxTitle` | Slip inbox | กล่องสลิป | |
| `captureInboxEmpty` | No slips in the inbox. | ยังไม่มีสลิปในกล่อง | |
| `captureAddPhotoAction` | Add slip from photo | เพิ่มสลิปจากรูปภาพ | |
| `captureEnterManuallyAction` | Enter manually | กรอกเอง | |
| `captureImageCancelled` | No photo was chosen. Nothing was added. | ไม่ได้เลือกรูปภาพ จึงไม่มีสิ่งใดถูกเพิ่ม | |
| `captureImagePermissionDenied` | iZakat can't open your photos because access was not allowed. You can enter the slip manually. | iZakat เปิดรูปภาพไม่ได้เพราะไม่ได้รับอนุญาตให้เข้าถึง คุณกรอกสลิปเองได้ | |
| `captureImagePermissionLimited` | iZakat can see only some of your photos, and no slip was chosen. You can enter it manually. | iZakat เห็นรูปภาพได้เพียงบางส่วน และไม่ได้เลือกสลิป คุณกรอกสลิปเองได้ | |
| `captureImagePermissionRevoked` | Photo access was turned off. Slips already in the inbox are kept. You can enter the slip manually. | การเข้าถึงรูปภาพถูกปิด สลิปที่อยู่ในกล่องแล้วยังเก็บไว้ครบ คุณกรอกสลิปเองได้ | |
| `captureImageTooLarge` | This image is larger than 15 MB and was not added. | รูปภาพนี้ใหญ่เกิน 15 MB จึงไม่ได้เพิ่ม | |
| `captureImageFailed` | The photo couldn't be read. Nothing was added. | อ่านรูปภาพไม่ได้ จึงไม่มีสิ่งใดถูกเพิ่ม | |
| `captureImportEmpty` | This image is empty and was not added. | รูปภาพนี้ว่างเปล่า จึงไม่ได้เพิ่ม | |
| `captureImportUnsupportedType` | Only JPEG, PNG, HEIC or WebP images can be added. | เพิ่มได้เฉพาะรูปภาพ JPEG, PNG, HEIC หรือ WebP | |
| `captureImportExisting` | This image is already in the inbox, so that slip was opened. | รูปภาพนี้อยู่ในกล่องแล้ว จึงเปิดสลิปเดิมให้ | |
| `captureStateAwaitingReview` | To review | รอตรวจสอบ | |
| `captureItemLine` | {label}: {value} | {label}: {value} | |
| `captureReviewTitle` | Check slip | ตรวจสอบสลิป | |
| `captureSourceManual` | Entered manually, without an image. | กรอกเอง ไม่มีรูปภาพ | |
| `captureFieldsHeading` | Slip values | ค่าจากสลิป | |
| `captureFieldAmount` | Amount | จำนวนเงิน | |
| `captureFieldCurrency` | Currency | สกุลเงิน | |
| `captureFieldCurrencyHelper` | Three-letter code, for example THB | รหัสสามตัวอักษร เช่น THB | |
| `captureFieldDate` | Date | วันที่ | |
| `captureFieldTime` | Time | เวลา | |
| `captureFieldReference` | Reference number | เลขที่รายการ | |
| `captureFieldCounterparty` | Other party | คู่รายการ | |
| `captureFieldFee` | Fee | ค่าธรรมเนียม | |
| `captureFieldOriginal` | Read from the slip as {value} | อ่านจากสลิปได้ว่า {value} | |
| `captureFieldNotReadHint` | Type it from the slip | พิมพ์ตามสลิป | |
| `captureDateHeading` | Date of the payment | วันที่ของรายการ | |
| `captureDateSlipReadings` | Readings of the slip date | วันที่ในสลิปอ่านได้ว่า | |
| `captureDateOtherHint` | Or type the date. A Buddhist Era year such as 2569 is accepted. A typed date replaces the slip date. | หรือพิมพ์วันที่เอง ใช้ปีพุทธศักราช เช่น 2569 ได้ วันที่ที่พิมพ์จะใช้แทนวันที่ในสลิป | |
| `captureAccountHeading` | Account | บัญชี | |
| `captureFromAccountHeading` | From account | จากบัญชี | |
| `captureToAccountHeading` | To account | ไปยังบัญชี | |
| `captureNoAccounts` | Add an account first. | เพิ่มบัญชีก่อน | |
| `captureCategoryHeading` | Category (optional) | หมวดหมู่ (ไม่บังคับ) | |
| `captureNoteLabel` | Note (optional) | บันทึกช่วยจำ (ไม่บังคับ) | |
| `captureSaveAction` | Save without posting | บันทึกค่าไว้โดยยังไม่ลงรายการ | |
| `captureSaved` | Saved. Nothing was posted. | บันทึกค่าแล้ว ยังไม่มีการลงรายการ | |
| `captureEditRejected` | A value couldn't be saved. Check it and try again. | บันทึกค่าบางค่าไม่ได้ โปรดตรวจสอบแล้วลองอีกครั้ง | |
| `captureOpenEntryAction` | Open the entry | เปิดรายการ | |
| `captureOpenOtherSlipAction` | Open the other slip | เปิดสลิปอีกใบ | |

## P1: other backup and restore strings (32 keys)

| Key | English source | Thai (current) | Verdict |
|---|---|---|---|
| `backupTitle` | Encrypted backup | สำรองข้อมูลแบบเข้ารหัส | |
| `backupIntro` | A backup is a copy of all your records, locked with a backup passphrase you choose. | ข้อมูลสำรองคือสำเนาของรายการทั้งหมดของคุณ ล็อกด้วยวลีรหัสสำรองข้อมูลที่คุณตั้งเอง | |
| `backupKeptCount` | {count} of {max} backups kept on this phone. | เก็บข้อมูลสำรองไว้บนโทรศัพท์เครื่องนี้ {count} จาก {max} ชุด | |
| `backupReplaceOldestNotice` | Only {max} backups are kept. A new backup replaces the oldest one after it is verified. | เก็บข้อมูลสำรองได้เพียง {max} ชุด ข้อมูลสำรองใหม่จะแทนชุดที่เก่าที่สุดหลังจากตรวจสอบแล้ว | |
| `backupReplaceOldest` | Replace the oldest backup | แทนที่ข้อมูลสำรองที่เก่าที่สุด | |
| `backupCreateAction` | Create encrypted backup | สร้างข้อมูลสำรองแบบเข้ารหัส | |
| `backupStageSnapshot` | Copying your records… | กำลังคัดลอกรายการ… | |
| `backupStageContainer` | Encrypting… | กำลังเข้ารหัส… | |
| `backupStageVerifying` | Checking the backup… | กำลังตรวจสอบข้อมูลสำรอง… | |
| `backupStageDone` | Finishing… | กำลังเสร็จสิ้น… | |
| `backupCreatedAt` | Created {date} | สร้างเมื่อ {date} | |
| `backupCountAccounts` | Accounts: {count} | บัญชี: {count} | |
| `backupCountOperations` | Entries: {count} | รายการ: {count} | |
| `backupCountRevisions` | Entry versions: {count} | ฉบับของรายการ: {count} | |
| `backupCountAttachments` | Slip images: {count} | รูปสลิป: {count} | |
| `backupCountCaptureItems` | Inbox slips: {count} | สลิปในกล่อง: {count} | |
| `backupCountTemplates` | Templates: {count} | แม่แบบ: {count} | |
| `backupCountAssessments` | Saved estimates: {count} | ประมาณการที่บันทึกไว้: {count} | |
| `backupCountPayments` | Recorded payments: {count} | การจ่ายที่บันทึกไว้: {count} | |
| `backupShareAction` | Save or share | บันทึกหรือแชร์ | |
| `restoreBackupTitle` | Restore from a backup | กู้คืนจากข้อมูลสำรอง | |
| `restoreBackupNone` | No backups are kept on this phone. | ไม่มีข้อมูลสำรองบนโทรศัพท์เครื่องนี้ | |
| `restoreBackupCheckAction` | Open backup | เปิดข้อมูลสำรอง | |
| `restoreBackupChecking` | Checking the backup… | กำลังตรวจสอบข้อมูลสำรอง… | |
| `restoreBackupSummaryHeading` | This backup | ข้อมูลสำรองนี้ | |
| `restoreBackupAppVersion` | Made with app version {version} | สร้างด้วยแอปรุ่น {version} | |
| `restoreBackupSchemaVersion` | Data format {version} | รูปแบบข้อมูล {version} | |
| `restoreBackupFirstAction` | Back up current records first | สำรองรายการปัจจุบันก่อน | |
| `restoreBackupReplacing` | Restoring… Keep iZakat open. | กำลังกู้คืน… โปรดเปิด iZakat ไว้ | |
| `restoreBackupCompleted` | Records restored from the backup. | กู้คืนรายการจากข้อมูลสำรองแล้ว | |
| `restoreBackupChooseOther` | Choose another backup | เลือกข้อมูลสำรองอื่น | |
| `settingsBackupHeading` | Backups | ข้อมูลสำรอง | |

## Reports and CSV export (T021)

**Snapshot:** extracted on 2026-10-18 after T021 from `app_th.arb` (sha256 `03b6588ab3a783e0fe9cfef8236f871c20e417407f7b67930fd3e5bbbe90116b`) and `app_en.arb` (sha256 `5a0c92c19524a18b538a7623d6057e4cf8e9163e822bd1f6ca4e4a87ddda2e5d`). 61 new `reports*` keys; no existing key changed. The reports screens also reuse 002 and 005 keys (`selectedLabel`, `wealth*`, `selected*`, `selectionStatus*`, `history*`, `storageReadFailed`, `deliveryCancelled`, `prototypeNotice`), already on their sheets. **Status:** not reviewed (T025).

Questions for the reviewer:

7. **Provisional label outside the planning namespace.** Release-scope rule 1 forbids certification and obligation words (ภาระ, ได้รับการรับรอง, "certified", "obligation") outside `zakatPlanning`, so `reportsProvisionalLabel` says "not a confirmed amount" / ไม่ใช่จำนวนเงินที่ยืนยันแล้ว instead of 004's "not a certified obligation". Does it still read clearly as "not a ruling and not something you must pay"?
8. **Plaintext warning.** Do `reportsExportWarningTitle` and `reportsExportWarning` make it plain that anyone holding the file can read it, and that iZakat keeps no copy?
9. **Direction words.** เงินเข้า / เงินออก / มูลค่าที่บันทึก for history lines: natural?

| Key | English | Thai | Verdict |
|---|---|---|---|
| `reportsTitle` | Reports | รายงาน | |
| `reportsEntryAction` | Reports and CSV export | รายงานและการส่งออก CSV | |
| `reportsIntro` | Reports are built on this phone from your records. Nothing is sent anywhere. | รายงานสร้างขึ้นบนโทรศัพท์เครื่องนี้จากรายการของคุณ ไม่มีการส่งข้อมูลไปที่ใด | |
| `reportsSummaryTitle` | Ledger summary | สรุปบัญชี | |
| `reportsHistoryTitle` | Transaction history | ประวัติรายการ | |
| `reportsPaymentsTitle` | Recorded Zakat payments | การจ่ายซะกาตที่บันทึกไว้ | |
| `reportsAssessmentsTitle` | Saved planning estimates | ประมาณการวางแผนที่บันทึกไว้ | |
| `reportsAsOfLabel` | As of | ณ วันที่ | |
| `reportsRecorded` | Recorded: {amount} | บันทึกไว้: {amount} | |
| `reportsSelectedAmount` | Selected: {amount} | ที่เลือก: {amount} | |
| `reportsSelectedStale` | Specified amount out of date: the balance changed. Confirm it again. | จำนวนที่ระบุไม่เป็นปัจจุบัน ยอดเงินเปลี่ยนไปแล้ว โปรดยืนยันอีกครั้ง | |
| `reportsLastValuation` | Last value recorded for {date} | บันทึกมูลค่าล่าสุดของวันที่ {date} | |
| `reportsUndecided` | Not decided yet: {names} | ยังไม่ได้ตัดสินใจ: {names} | |
| `reportsIssuesHeading` | Needs review | ต้องตรวจสอบ | |
| `reportsDirectionIn` | In | เงินเข้า | |
| `reportsDirectionOut` | Out | เงินออก | |
| `reportsDirectionObserved` | Recorded value | มูลค่าที่บันทึก | |
| `reportsHistoryMovement` | {direction}: {account}, {amount} | {direction}: {account}, {amount} | |
| `reportsHistoryFee` | Fee: {amount} | ค่าธรรมเนียม: {amount} | |
| `reportsHistoryCounterpart` | Other side: {name} | อีกฝั่ง: {name} | |
| `reportsHistoryShowing` | Showing {shown} of {total} lines | แสดง {shown} จาก {total} บรรทัด | |
| `reportsPaymentsNotice` | Payments are listed as you recorded them in Zakat planning. iZakat does not work out a remaining balance. | รายการจ่ายแสดงตามที่คุณบันทึกไว้ในการวางแผนซะกาต iZakat ไม่คำนวณยอดคงเหลือ | |
| `reportsPaymentTitle` | {amount} · {date} | {amount} · {date} | |
| `reportsPaymentAlsoSpending` | Also recorded as spending in your ledger, so it is counted once. | บันทึกเป็นรายจ่ายในบัญชีด้วย จึงนับเพียงครั้งเดียว | |
| `reportsPaymentExpenseVoided` | The linked ledger expense was voided. | รายจ่ายในบัญชีที่เชื่อมไว้ถูกยกเลิกแล้ว | |
| `reportsPaymentLinked` | Linked saved estimates: {count} | ประมาณการที่บันทึกไว้ที่เชื่อมโยง: {count} | |
| `reportsPaymentReceipt` | Receipt attached | แนบใบเสร็จแล้ว | |
| `reportsPaymentNoReceipt` | No receipt attached | ไม่ได้แนบใบเสร็จ | |
| `reportsPaymentAdvance` | Recorded before its estimate's date. Review it in Zakat planning. | บันทึกไว้ก่อนวันที่ของประมาณการ โปรดตรวจสอบในการวางแผนซะกาต | |
| `reportsPaymentsEmpty` | No recorded payments. | ไม่มีการจ่ายที่บันทึกไว้ | |
| `reportsBannerTitle` | Provisional planning output | ผลการวางแผนแบบชั่วคราว | |
| `reportsProvisionalLabel` | Provisional planning estimate — not a religious ruling and not a confirmed amount. | ประมาณการเพื่อการวางแผนแบบชั่วคราว — ไม่ใช่คำวินิจฉัยทางศาสนา และไม่ใช่จำนวนเงินที่ยืนยันแล้ว | |
| `reportsUnapprovedPolicyLabel` | Policy {policyId}: not approved by a qualified Shafi'i reviewer. | นโยบาย {policyId}: ยังไม่ได้รับการอนุมัติจากผู้ทรงคุณวุฒิในมัซฮับชาฟิอี | |
| `reportsBannerReadOnly` | Saved estimates are shown for reading only. Each one shows the policy it was made under. | ประมาณการที่บันทึกไว้แสดงเพื่ออ่านเท่านั้น แต่ละรายการแสดงนโยบายที่ใช้ | |
| `reportsAssessmentFor` | Saved estimate for {date} | ประมาณการที่บันทึกไว้สำหรับวันที่ {date} | |
| `reportsAssessmentPolicy` | Policy: {policyId} | นโยบาย: {policyId} | |
| `reportsPolicyUnknownToBuild` | This build does not include this policy. The estimate is shown for reading only. | แอปรุ่นนี้ไม่มีนโยบายนี้ ประมาณการนี้แสดงเพื่ออ่านเท่านั้น | |
| `reportsAssessmentProvisionalAmount` | Provisional estimate: {amount} | ประมาณการชั่วคราว: {amount} | |
| `reportsAssessmentIllustrativeAmount` | Illustrative estimate, needs review: {amount} | ประมาณการเพื่อประกอบ ต้องตรวจสอบ: {amount} | |
| `reportsAssessmentNoAmount` | No estimate amount was produced. | ไม่มีจำนวนประมาณการ | |
| `reportsAssessmentAllocated` | Your allocations: {amount} | ที่คุณจัดสรรไว้: {amount} | |
| `reportsAssessmentRemaining` | Remaining after your allocations (provisional): {amount} | คงเหลือหลังการจัดสรรของคุณ (ชั่วคราว): {amount} | |
| `reportsAssessmentRevises` | Replaces an earlier estimate. | แทนประมาณการก่อนหน้า | |
| `reportsAssessmentRevisedLater` | Replaced by a later estimate. | ถูกแทนด้วยประมาณการที่ใหม่กว่า | |
| `reportsAssessmentWithdrawn` | Withdrawn: {reason} | ถอนแล้ว: {reason} | |
| `reportsAssessmentsEmpty` | No saved estimates. | ไม่มีประมาณการที่บันทึกไว้ | |
| `reportsUnavailableChanged` | Your records kept changing while the report was read. Try again. | รายการของคุณเปลี่ยนแปลงระหว่างอ่านรายงาน โปรดลองอีกครั้ง | |
| `reportsPlanningNotWired` | Available after Zakat planning is installed. | ใช้ได้หลังจากติดตั้งการวางแผนซะกาต | |
| `reportsPlanningNotInstalled` | Zakat planning has not been set up in these records yet. | ยังไม่ได้ตั้งค่าการวางแผนซะกาตในรายการเหล่านี้ | |
| `reportsExportAction` | Export as CSV | ส่งออกเป็น CSV | |
| `reportsExportWarningTitle` | This file is not encrypted | ไฟล์นี้ไม่ได้เข้ารหัส | |
| `reportsExportWarning` | The CSV file is plain text. Anyone who can open it can read these records. iZakat does not keep a copy. | ไฟล์ CSV เป็นข้อความธรรมดา ใครก็ตามที่เปิดไฟล์ได้จะอ่านรายการเหล่านี้ได้ iZakat ไม่เก็บสำเนาไว้ | |
| `reportsExportAcknowledge` | I understand this file is not encrypted | ฉันเข้าใจว่าไฟล์นี้ไม่ได้เข้ารหัส | |
| `reportsExportConfirm` | Export | ส่งออก | |
| `reportsExportClose` | Close | ปิด | |
| `reportsExportWorking` | Preparing the file… | กำลังเตรียมไฟล์… | |
| `reportsExportDelivered` | The file was handed over. iZakat kept no copy. | ส่งไฟล์แล้ว iZakat ไม่เก็บสำเนาไว้ | |
| `reportsExportNotAvailable` | Save or share isn't available on this phone. No file was written. | การบันทึกหรือแชร์ใช้ไม่ได้บนโทรศัพท์เครื่องนี้ ไม่มีการเขียนไฟล์ | |
| `reportsExportFailed` | Saving or sharing failed. iZakat kept no copy. | การบันทึกหรือแชร์ล้มเหลว iZakat ไม่เก็บสำเนาไว้ | |
| `reportsExportNeedsAcknowledgement` | Confirm that you understand the file is not encrypted. | โปรดยืนยันว่าคุณเข้าใจว่าไฟล์ไม่ได้เข้ารหัส | |
| `reportsExportScope` | Based only on records and choices entered in iZakat. | อิงจากรายการและตัวเลือกที่บันทึกใน iZakat เท่านั้น | |

## T028/T029 additions and revisions (2026-10-22, high priority)

The approved photo picker, camera, share sheet and backup-file import replaced the "not available in this build" texts. Review these first: they decide whether a user understands that a backup must be saved elsewhere to survive a lost phone, and how to restore it on another phone.

| Key | English source | Thai (current) | Verdict |
|---|---|---|---|
| `captureTakePhotoAction` | Take a photo of a slip | ถ่ายรูปสลิป | |
| `restoreImportFileOption` | Import a backup file | นำเข้าไฟล์ข้อมูลสำรอง | |
| `restoreImportFileHint` | Enter its passphrase, then choose the file. | กรอกวลีรหัสของไฟล์ก่อน แล้วจึงเลือกไฟล์ | |
| `restoreImportCancelled` | No file was chosen. Nothing changed. | ไม่ได้เลือกไฟล์ ไม่มีสิ่งใดเปลี่ยนแปลง | |
| `restoreImportPermissionDenied` | iZakat wasn't allowed to open that file. Nothing changed. | iZakat ไม่ได้รับอนุญาตให้เปิดไฟล์นั้น ไม่มีสิ่งใดเปลี่ยนแปลง | |
| `restoreImportUnavailable` | Importing a backup file isn't available on this phone. Nothing changed. | การนำเข้าไฟล์ข้อมูลสำรองใช้ไม่ได้บนโทรศัพท์เครื่องนี้ ไม่มีสิ่งใดเปลี่ยนแปลง | |
| `restoreImportFailed` | The file couldn't be opened. Nothing changed. | เปิดไฟล์ไม่ได้ ไม่มีสิ่งใดเปลี่ยนแปลง | |

Revised keys (also updated in place above):

| Key | English (new) | Thai (new) | Thai (before) | Verdict |
|---|---|---|---|---|
| `captureImageUnavailable` | Adding a slip from a photo isn't available on this phone. You can enter it manually. | การเพิ่มสลิปจากรูปภาพใช้ไม่ได้บนโทรศัพท์เครื่องนี้ คุณกรอกสลิปเองได้ | การเพิ่มสลิปจากรูปภาพยังไม่มีในรุ่นนี้ คุณกรอกสลิปเองได้ | |
| `backupKeepCopyElsewhere` | Backups are kept inside iZakat on this phone. To be protected if the phone is lost or reset, or if iZakat is removed, use “Save or share” to keep a copy somewhere else. | ข้อมูลสำรองเก็บไว้ใน iZakat บนโทรศัพท์เครื่องนี้ หากต้องการให้ปลอดภัยเมื่อโทรศัพท์สูญหาย ถูกรีเซ็ต หรือ iZakat ถูกลบ ให้ใช้ “บันทึกหรือแชร์” เพื่อเก็บสำเนาไว้ที่อื่น | (`backupSameInstallLimitation`) รุ่นนี้เก็บข้อมูลสำรองไว้ใน iZakat บนโทรศัพท์เครื่องนี้เท่านั้น จึงยังไม่ช่วยหากโทรศัพท์สูญหาย ถูกรีเซ็ต หรือ iZakat ถูกลบ จนกว่าจะมีตัวเลือกบันทึกหรือแชร์ | |
| `deliveryNotAvailable` | Save or share isn't available on this phone. The backup stays inside iZakat. | การบันทึกหรือแชร์ใช้ไม่ได้บนโทรศัพท์เครื่องนี้ ข้อมูลสำรองยังอยู่ใน iZakat | การบันทึกหรือแชร์ยังไม่มีในรุ่นนี้ ข้อมูลสำรองยังอยู่ใน iZakat บนโทรศัพท์เครื่องนี้ | |
| `restoreBackupSources` | Choose a backup kept in iZakat on this phone, or import a backup file, for example one saved from another phone. | เลือกข้อมูลสำรองที่เก็บไว้ใน iZakat บนโทรศัพท์เครื่องนี้ หรือนำเข้าไฟล์ข้อมูลสำรอง เช่น ไฟล์ที่บันทึกไว้จากโทรศัพท์เครื่องอื่น | (`restoreBackupOutboxOnly`) รุ่นนี้กู้คืนได้เฉพาะข้อมูลสำรองที่เก็บไว้ใน iZakat บนโทรศัพท์เครื่องนี้ | |
| `reportsExportNotAvailable` | Save or share isn't available on this phone. No file was written. | การบันทึกหรือแชร์ใช้ไม่ได้บนโทรศัพท์เครื่องนี้ ไม่มีการเขียนไฟล์ | การบันทึกหรือแชร์ยังไม่พร้อมใช้งานในรุ่นนี้ ไม่มีการเขียนไฟล์ | |
