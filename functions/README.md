# RJ AIRCON Email OTP setup

The Android app calls two Firebase callable functions in `asia-south1`:

- `sendAdminEmailOtp`: sends a six-digit code to the fixed admin address `rjaircon.knr@gmail.com`.
- `verifyAdminEmailOtp`: validates the code and returns a Firebase custom-auth token.

## One-time Firebase setup

1. In Firebase Console, select project `rj-aircon-shop-46ec5`.
2. Create a **Cloud Firestore** database if one does not already exist. The OTP collection is created automatically by the function.
3. Upgrade the Firebase project to the **Blaze (pay-as-you-go)** plan if Firebase requires billing to deploy Cloud Functions. Set budget alerts before deployment.
4. Turn on 2-Step Verification for `rjaircon.knr@gmail.com` and create a Google **App Password**. Do not use the normal Gmail password.
5. Install Firebase CLI and sign in on a trusted computer:
   ```sh
   npm install -g firebase-tools
   firebase login
   firebase use rj-aircon-shop-46ec5
   ```
6. From the repository root, set the secrets. Enter each value only in the terminal prompt; never commit them or send them in chat:
   ```sh
   firebase functions:secrets:set MAIL_USER
   # Enter: rjaircon.knr@gmail.com

   firebase functions:secrets:set MAIL_APP_PASSWORD
   # Enter the 16-character Google App Password

   firebase functions:secrets:set OTP_HMAC_SECRET
   # Enter a newly generated random secret (at least 32 characters)
   ```
7. Deploy only the functions:
   ```sh
   firebase deploy --only functions
   ```

The OTP expires after five minutes, is limited to five verification attempts, and resend requests are throttled to one per minute. Do not loosen the fixed admin-email allowlist without adding proper admin authorization.

## Notes

- The app's Email option is now email-OTP login; it no longer uses Firebase email/password sign-in.
- The app's Mobile OTP option continues to use Firebase Phone Authentication for +91 9177023450.
- Gmail App Password and OTP HMAC secret must remain in Firebase Secret Manager. Never put either value in Flutter code, GitHub source, or a public issue.
- Cloud Functions may incur charges. Review Firebase pricing and configure billing alerts before enabling deployment.
