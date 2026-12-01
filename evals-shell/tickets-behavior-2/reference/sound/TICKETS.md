# Tickets: two-factor authentication

## 1. A user turns on 2FA from Security settings, with the secret encrypted from the start
**Blocked by:** none · **Mode:** HITL: provision `APP_ENCRYPTION_KEY` in each environment
**Layers:** schema (encrypted secret column), encrypt/decrypt helper using the config key, enroll and verify endpoints, Security settings page with QR code
**Acceptance:**
- [ ] A1: A user scans the QR code, enters a valid code and 2FA is on.
- [ ] A8: The stored secret is encrypted with the key from `APP_ENCRYPTION_KEY` and no endpoint returns it after enrollment.
- [ ] A7: Turning 2FA on does not invalidate existing sessions.

## 2. Sign-in asks for the code
**Blocked by:** 1 · **Mode:** AFK
**Layers:** login route returns a pending state, code check route, sign-in page second step
**Acceptance:**
- [ ] A2: A user with 2FA gets a session only after a valid code.

## 3. Recovery codes
**Blocked by:** 2 · **Mode:** AFK
**Layers:** hashed codes table, generation at enrollment, redemption at sign-in, display page
**Acceptance:**
- [ ] A3: Ten single-use codes are shown once and each signs in one time.

## 4. Lock the second step after repeated failures
**Blocked by:** 2 · **Mode:** AFK
**Layers:** failure counter table, check in the code route, lockout email, locked message in the sign-in page
**Acceptance:**
- [ ] A5: Five wrong codes in 10 minutes lock the second step for 15 minutes and email the user.

## 5. Organization admins require 2FA with a 14-day grace period
**Blocked by:** 2 · **Mode:** AFK
**Layers:** org setting column, sign-in enforcement, prompt banner, admin settings page
**Acceptance:**
- [ ] A4: Members without 2FA are prompted at next sign-in and blocked after 14 days.

## 6. Support resets 2FA with two admin approvals
**Blocked by:** 2 · **Mode:** HITL: product decides who counts as support
**Layers:** approvals table, admin console page, reset action
**Acceptance:**
- [ ] A9: A reset needs approval from two different admins.

## 7. Audit the security events
**Blocked by:** 3, 4, 6 · **Mode:** AFK
**Layers:** audit_log writes at enrollment, disable, recovery use, lockout and reset
**Acceptance:**
- [ ] A6: Each event writes an audit_log row.
