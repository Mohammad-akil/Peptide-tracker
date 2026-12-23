# App Review notes for the next update

Paste the block below into App Store Connect → App Review Information → Notes.

```
NEW IN THIS VERSION
1. Dose Day card and next-dose countdown on Today, for medicines taken weekly or every few days. They use only the schedule and doses the user entered.
2. Side effects check-in: Settings > Health > Side effects > Check in for today. It records what the user reports. It doesn't diagnose or suggest a cause, and choosing Severe shows a prompt to contact a doctor or emergency services.
3. Questions for your doctor: Settings > Reports & data > Report. A checklist the user writes, printed in their PDF report.
4. Daily goals for water, protein and fibre: Settings > Health > Daily goals (turn on "Show on Today" to see the card). Protein and fibre start at the FDA Daily Values, with the source linked on that screen. Users can edit every goal.
5. Apple Health (optional, off by default): Settings > Health > Apple Health. Reads weight and steps, writes only weights the user types in the app. The app works fully if permission is declined. Health data stays on the device, is never used for advertising, and is never sent to us or any third party.
6. Progress photos: Settings > Health > Progress photos. Chosen with the system photo picker, stored only on the device, excluded from backups, and removed by Delete all data.
7. Setup: after the user enters their medicine, dose and schedule, setup now asks for the next dose and doses on hand, and adds that medicine for them. It only uses what they typed and never suggests a dose. A second new step offers daily goals and Apple Health; both can be skipped.

MEDICAL
Doseday is an organiser, not a medical device. It never calculates or recommends a dose. Sources are linked next to the information they support and in Settings > About, with a reminder to check with a doctor.

ACCESS
No account is needed. The app needs a subscription after setup; please use a sandbox account.
```

## Before you submit

- [ ] Publish the updated privacy policy on the website first.
- [ ] Xcode → Peptide-Tracker target → Signing & Capabilities: HealthKit is listed, with no errors.
- [ ] Add Apple Health to the App Store description, e.g. "Optional Apple Health sync: reads your weight and steps, and saves weights you log."
- [ ] Check the App Privacy answers in App Store Connect against RevenueCat's guidance (purchase history and an anonymous ID go to RevenueCat).
- [ ] Archive with the Release configuration and confirm the "Estimated level" card isn't there. It is debug-only on purpose.
- [ ] Test on a real iPhone: allow and decline Apple Health, add and delete a photo, Delete all data.
- [ ] New screenshots show only features in this build.
