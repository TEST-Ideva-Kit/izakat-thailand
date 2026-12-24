# JaiZakat internal Android trial

Build: **1.0.0+2 — internal pilot 1**. Android 7.0 (API 24) or later. This candidate is for sample data only; physical-device acceptance is still pending. The maintainer must clear the entry gates before inviting testers.

**ใช้ข้อมูลสมมติเท่านั้น ห้ามกรอกยอดเงินจริงหรือใช้สลิปจริง ผลการวางแผนซะกาตยังไม่ผ่านการรับรอง และไม่ควรใช้ตัดสินภาระซะกาตจริง**

## Install and update

- Get the APK privately from the pilot coordinator, together with its SHA-256 checksum and build number. The coordinator/support contact is not assigned yet; invitations remain on hold until one is named.
- Confirm the file checksum matches the candidate record before installing. Open the APK on your Android phone and, if prompted, temporarily allow installation from that trusted source. Turn that permission off afterward.
- If Android reports an incompatible existing installation or a signature mismatch, stop and contact the coordinator. Do not uninstall, clear app storage or downgrade: those actions can destroy your local records. Older developer builds use a different key.
- Future pilot updates must come from the same coordinator, use the same signing certificate and have a higher build number. Save an encrypted backup outside the app before updating.
- The app works offline. This pilot has no sign-in, subscription purchase or automatic slip discovery. Do not expect these features.

## First session (about 20–30 minutes)

Choose English or ไทย from the language menu. Use made-up names and the following amounts; write down where you need help.

| Task | Sample action | Expected result |
|---|---|---|
| Setup | Start a local ledger. Add **Test Cash** with 1,000 THB and **Test Bank** with 5,000 THB, fully owned | Combined wealth 6,000 THB |
| Income | Add 500 THB income to Test Bank | Bank 5,500; combined 6,500 THB |
| Expense | Spend 100 THB from Test Cash | Cash 900; combined 6,400 THB |
| Transfer | Transfer 200 THB from Test Bank to Test Cash, no fee | Bank 5,300; cash 1,100; combined still 6,400 THB |
| Correction | Edit the earlier expense from 100 to 120 THB; do not add another expense | Cash 1,080; bank 5,300; combined 6,380 THB |
| Reconcile | Confirm each account matches those sample balances | No unexplained difference |
| Relaunch | Close and reopen the app in airplane mode | Same accounts, history and balances |

Use the previous day for opening balances and today for transactions. If ordering is requested, confirm the actual sample sequence. All these accounts should be fully included for this exercise; aggregate wealth and selected amounts can differ when inclusion choices differ.

## Backup and recovery (assisted)

1. Create an encrypted backup after the tasks. Use a new test-only passphrase of at least 12 supported characters and keep it privately. A forgotten passphrase cannot be recovered.
2. Use **Save or share** and save the encrypted file somewhere outside this app. Verify the saved file is available; a backup left only inside the app is not protection against losing the installation.
3. On a separate test phone or isolated test installation, import that backup. Try a wrong passphrase first: it must be rejected without changing the destination records.
4. Use the correct passphrase, read the restore summary and confirm replacement only on that disposable destination. Restore replaces its local dataset. Verify the two accounts, corrected expense, transfer and 6,380 THB combined wealth.
5. Report success or the exact step that failed. If no separate destination is available, record **not attempted**; do not reset the source phone to simulate success.

Do not email the backup or passphrase as feedback. The coordinator rehearses interruption and upgrade recovery separately before widening the pilot.

## Feedback

Participation is optional; stop whenever you wish. The coordinator records feedback only with your consent. No analytics are added. Do not send personal amounts, slips, passphrases, backups or unsanitized screenshots.

Send the coordinator:

> Alias / build number / phone model and Android version / date:
> Task / expected result / what happened:
> Finished alone, with help, or blocked? Approximate time:
> One improvement that would make this easier:

Weekly, answer: **Did you use it? Did you reconcile? How many minutes did maintenance take? What made you stop?** With sample data, this measures usability, not real financial habits.

**ส่งความคิดเห็น:** งานที่ลองทำ / สิ่งที่คาดหวัง / สิ่งที่เกิดขึ้น / ทำเองได้หรือไม่ / เวลาที่ใช้ / สิ่งที่อยากให้ปรับปรุง โดยไม่ส่งข้อมูลการเงินจริง

If a balance is wrong, a transaction duplicates, records disappear, or private content appears unexpectedly, stop that workflow and notify the coordinator immediately. Preserve the installation; do not clear data or reinstall.
