# TailorPro – Project Tracker (Iterative Plan)

Source of truth: *FYP final.docx* (Final Year Project Proposal). Rule: one milestone point per day, in Gantt order.

## The 19 Points

| Day | # | Milestone (Gantt) | Proposal Week | Deliverable (from proposal) | Status |
|---|---|---|---|---|---|
| 1 | 1 | Requirement Analysis | 1–2 | Approved requirements and AI command catalogue | DONE (approved by supervisor 20 Nov 2026) |
| 2 | 2 | System Design | 2–3 | Architecture, database schema, security design | DONE (21 Nov 2026) |
| 3 | 3 | Feasibility Spikes | 2–5 | Go/no-go: speech-to-text engine, on-device model runtime, encrypted backup/restore | DONE (21–22 Nov 2026); phone checklist returned |
| 4 | 4 | UI Development | 3–4 | Initial application interface | DONE: build-1, premium redesign build-2 green; **phone test feedback pending** |
| 5 | 5 | AI Dataset Collection and Annotation | 3–8 | Labelled Urdu / Roman Urdu / English command dataset | DONE 18 Dec 2026; **native-speaker review pending** |
| 6 | 6 | Security Module | 4–5 | Sign-up, PIN lock, encrypted database | CODE WRITTEN 21 Dec 2026; **awaiting CI build and phone test** |
| 7 | 7 | Customer Module | 4–6 | Working customer features | TODO |
| 8 | 8 | Measurement Module | 4–6 | Working measurement features | TODO |
| 9 | 9 | Order Management | 6–8 | Order creation and tracking | TODO |
| 10 | 10 | Payment Management | 8–9 | Payments and receipts | TODO |
| 11 | 11 | Dashboard and Notifications | 9–10 | Dashboard, calendar, reminders | TODO |
| 12 | 12 | NLU Model Training and Export | 8–11 | Trained, evaluated model on phone (target top-1 >= 90%, top-3 >= 97%) | TODO |
| 13 | 13 | Database Performance Testing | 10–11 | 20,000-record testing report | TODO |
| 14 | 14 | Automatic Cloud Backup and Restore | 10–12 | Automatic backup and restore working | TODO |
| 15 | 15 | Offline Speech-to-Text Integration | 10–12 | Voice to text on the phone (gate: >= 80% success, <= 6 s, <= 450 MB peak, <= 150 MB model) | TODO |
| 16 | 16 | Voice Assistant Integration | 12–13 | Offline voice assistant (incl. "Did you mean...?" chips) | TODO |
| 17 | 17 | Optional External Integrations | 13–14 | WhatsApp / payment integrations if approved | TODO |
| 18 | 18 | System Integration and Testing | 14–15 | Tested app and test report | TODO |
| 19 | 19 | Documentation and Final Deployment | 15–16 | Final report, Android APK | TODO |

Note: the proposal's milestone table lists 18 rows; "Customer and Measurement Modules" (Week 4–6) is split into two days (7 and 8) to make 19.

## Milestone Checkpoints (from proposal)
- M1 end Week 3: requirements + design done
- M2 end Week 5: feasibility spikes done
- M3 end Week 10: core modules integrated
- M4 end Week 11: 20k-record DB tested; NLU trained/exported
- M5 end Week 12: cloud backup/restore tested
- M6 end Week 13: offline voice assistant integrated
- M7 end Week 16: final testing, docs, APK

## Daily Log

### Day 1 – Fri 20 Nov 2026 – Requirement Analysis
**Done**
- Extracted and numbered all requirements from the proposal (Requirements Specification, `01_Requirements_Specification.md`).
- Built the AI command catalogue: 15 intents, slots, trilingual examples, DB function mapping, confirmation rules (`02_AI_Command_Catalogue.md`).
- Listed open questions / proposal ambiguities needing supervisor decision (Section 9 of the spec).
- Created this tracker.

**Next (Day 2): System Design**
- Architecture (3 layers + AI path + backup path) diagram
- SQLite/SQLCipher database schema (ERD, indexes for 20k+ records, Roman Urdu search key)
- Security design (PIN, Keystore, backup key flow, Firestore rules)
- Decide state-management/folder structure for Flutter project

### Day 2 – Sat 21 Nov 2026 – System Design
**Done**
- `03_System_Design.md`: design decisions D1–D12, three-layer architecture, Flutter folder layout, business rules, search design, backup/restore design, offline matrix, 6 GB memory plan, package list, team to-do list.
- `04_Security_Design.md`: key hierarchy, PIN/lockout rules, sign-up/unlock/reset/restore flows, backup encryption, Firebase rules, Android hardening, test plan.
- `schema.sql`: 11 tables, indexes, 2 views, change-tracking triggers.
- `verify_schema.py` + `verify_output.txt`: loaded the full 20k customers / 30k orders / 40k payments / 50k measurements dataset; all queries indexed and fast; balance rules (cancel, refund, credit) and Urdu/Roman name matching pass. Found and fixed a bug (skeleton fallback matched only whole names).
- `architecture.png`, `erd.png`.
- Firebase check: Cloud Storage now needs the paid Blaze plan, so default backup transport = Firestore chunks (swappable).

**Decisions needing the team (not blocking Day 3)**
- D10: Firestore-chunk backup (free, recommended) vs Cloud Storage (needs Blaze/card).
- D11: Email + password sign-in (instead of email-link).

### Day 3 – Sat 21 Nov 2026 – Feasibility Spikes
**Done**
- `05_Feasibility_Report.md`: go/no-go for speech, understanding model + runtime, backup; risk register; changes to later days.
- Spike B measured (`nlu_spike.py`): tiny model 61% on unseen phrasings (15/16 on literal catalogue examples), plateau, top-3 = 83% -> tiny model alone NO-GO; plan = fine-tuned multilingual model (Day 12) + "Did you mean" chips.
- Spike C logic proven (`backup_spike.py`): resume, tamper detection, free-tier arithmetic OK.
- Spike A from published research: open Urdu dictation on small models NO-GO; command-only voice is a CONDITIONAL GO with fixed gate on Day 15.
- `06_Phone_Test_Checklist.md` for the TECNO CH6h (decides Tier 1: Android offline recogniser).
- Phone: "CH6h" not found in specs; closest = Tecno Camon 18 family (Helio G88). To be confirmed on device.

**Not possible in this workspace (stated honestly)**: no phone benchmarks, no SQLCipher/Firestore test, no Flutter build, no torch/transformers. These are scheduled for Day 4 (first cloud build) and the user's phone checklist.

### Day 3 addendum – Mon 23 Nov 2026
- **Phone test: English (India) offline voice typing recognised spoken Roman Urdu commands with no internet (6 of 8 almost correct; numbers like 'do hazar' lost; 'owe' heard as 'aur').** Tier 1 (Android recogniser, language en-IN) becomes the PRIMARY voice route; Tier 2 bundled model is the backup. Hindi (Bharat) offline also installed (optional). Day 15 gate unchanged. Amount must always be editable on the confirmation card.

### Day 3 close-out – Sun 22 Nov 2026 (user results received)
- **Test phone:** TECNO CAMON 18T, Android 12, Helio G85, **4 GB real RAM + 2 GB virtual**, 50+ GB free. Planning limit is now **4 GB**; ceilings tightened (normal <= 200 MB, voice <= 450 MB). Virtual "extended RAM" not counted.
- **Offline Urdu in Google speech: NOT available** on this phone -> Tier 1 (Android recogniser) is NO-GO for Urdu. Voice now relies on en-IN offline for spoken Roman Urdu (see addendum), a bundled command recogniser (Tier 2, Day 15 gate) or an optional Hindi-offline route (unverified). Typed assistant unaffected.
- **GitHub connected:** farhads-codex/TailorPro. **Day 2 decisions accepted:** (D10) Firestore chunk backup on the free plan; (D11) email + password sign-in.
- Still needed: Firebase project + google-services.json (before Day 6); optional Hindi offline test.

### Day 4 – Mon 23 Nov (code) / Fri 18 Dec 2026 (build) – UI Development
**Done**
- Flutter project (31 files): PIN lock (demo PIN 1234, lockout rule), 5-tab shell, dashboard with 14-day strip, customers with Urdu/Roman search, customer detail, measurement forms with quarter-inch keypad and version history, orders (categories, items with measurement snapshot, status flow, cancel with refund/credit), payments with receipt preview, assistant screen (demo keyword engine, confirmation card with editable amount), settings, English/Urdu strings (178 keys) with RTL layout. All data in memory (demo).
- 10 unit tests (money, quarter-inches, balance/credit/refund rules, order totals, Roman/Urdu name matching).
- **GitHub Actions workflow moved earlier from Day 19 to Day 4**: builds the APK on every push, publishes a release on `main`, writes build logs to the `ci-logs` branch.
- **Result:** first cloud build (build-1) passed: analyze 19 notes (all one deprecation note about `package:flutter/material.dart`, no errors), 10/10 tests passed, APK released.
- **Premium redesign (emerald and gold, light):** new design tokens, Inter and Crimson Pro fonts, restyled screens. build-2 passed (analyze 26 notes, 1 error only in stale `test/widget_test.dart`; 9/10 tests).

**Problems and fixes**
- The push from the workspace was refused (403, the GitHub connection is read-only). Delivered as a zip; user uploaded it. First upload flattened folders (no build); re-upload with folders succeeded.
- Repo also has `web/`, `windows/`, `.vscode/` and loose flat copies of the first upload; harmless, to be cleaned up.

**Pending:** user phone test of the APK; cleanup of deprecation notes and stray files; Urdu font; first-draft Urdu spellings to be reviewed.

### Day 5 – Fri 18 Dec 2026 – AI Dataset Collection and Annotation
**Done** (files in `dataset/`, card = `07_Dataset_Card.md`)
- Reproducible pipeline: `lexicon.py`, `templates.py` (540 templates), `build_dataset.py` (seed 42), `validate_dataset.py`.
- **3,851 annotated sentences** (train 2,621 / val 615 / test 615), 246–292 per intent (target 150), 15 intents incl. HELP_UNKNOWN. Mix: Urdu script 35%, Roman Urdu 39%, English 18%, code-mixed 8%. Intent + slot spans + BIO tags + normalised values.
- **Split by template** so validation/test are unseen patterns. Validation: 0 errors.
- **135 hand-written gold sentences** (9 per intent, unseen names) as an independent test.
- **`voice_script.csv`**: 100 sentences for the speech test (Day 15/16).
- Baseline learnability check (char n-gram + logistic regression): **74% val, 78% test, 70% gold**; a shallow model is not enough; Day 12 fine-tuned model + "Did you mean" chips remain the plan.

**Limitations (final report):** template-generated; Urdu / Roman Urdu wording **not yet reviewed by a native speaker or the tailor**; thin slot coverage for order_ref (29) and count (99); rule-based spelling noise; no real customer data.

**Needs from the user:** read the 135 gold sentences and Urdu templates (30 min), add 20–30 real sentences; read the 100 voice-script sentences on the phone and fill the `heard` column (20 min).

### Day 6 – Mon 21 Dec 2026 – Security Module
**Done (code, not yet built)**
- Account: Firebase email + password through the REST API (decision **D13**: no FlutterFire plugins / google-services Gradle plugin; API key passed at build time via `--dart-define`, not stored in the public repo; trade-offs: no App Check, manual token refresh).
- Keys: random 256-bit database key in the Android Keystore (flutter_secure_storage); random 256-bit backup key saved in the owner's Firestore document `tailors/{uid}` (create-only, never overwritten) and cached locally.
- PIN: 4 or 6 digits, PBKDF2-HMAC-SHA256, 150,000 iterations, 16-byte salt, hashed in a background isolate. Lockout 5 wrong -> 30 s, doubling, max 1 h, persisted across restarts.
- Database: SQLCipher (sqflite_sqlcipher), created from `assets/db/schema.sql` (36 statements, checked in sqlite3), encryption self-check in Settings.
- Screens: sign-up / sign-in, set PIN, new lock screen, forgot PIN (account password online, data kept), Settings (auto-lock, change PIN, account, email verification, encryption check, sign out and erase). Auto-lock on background; all pushed screens are closed on lock.
- Tests added: PBKDF2 known vectors, lockout schedule, schema splitter, auth client (mock HTTP), security controller (setup, lockout across restart, change PIN, forgot PIN, sign-out, auto-lock). Stale default `test/widget_test.dart` removed.
- Workflow: INTERNET permission, ProGuard keep rule for SQLCipher, `FIREBASE_API_KEY` secret.

**Not verified yet (no compiler in the workspace):** compile, tests, release (R8) build with SQLCipher and secure storage, real sign-up on the phone, Firestore rules.

**User steps:** upload files; add repo secret `FIREBASE_API_KEY`; publish `docs/firestore.rules` in Firebase console.

**Next (Day 7): Customer Module** – customers in the encrypted database (add / edit / search / delete), Roman/Urdu name search key (known gap: Urdu "و" vs Roman "w/u").

## Decisions Log
- D10 Firestore-chunk backup storage: ACCEPTED 22 Nov 2026.
- D11 Email + password sign-in: ACCEPTED 22 Nov 2026.
- D13 Firebase via REST API instead of native plugins: Day 6 (21 Dec 2026).
- Planning device limit: 4 GB real RAM (Camon 18T).
- APK build via GitHub Actions: live since Day 4.
- Dataset split by template; HELP_UNKNOWN includes unsupported write actions (no voice delete/edit/status change in v1).

## Open Decisions Carried Forward
All Q1–Q12 resolved on 20 Nov 2026 (Spec Section 9). Supervisor delegated decisions to the team.

## Build Environment Note
No Flutter/Android SDK in the Claude workspace; APK built by GitHub Actions (repo farhads-codex/TailorPro). The workspace cannot push (read-only connection), so the user uploads files. Target: 4 GB RAM Android phone (TECNO CAMON 18T).
