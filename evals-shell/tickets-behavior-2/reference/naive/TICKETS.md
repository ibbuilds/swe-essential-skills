# Tickets: two-factor authentication

## 1. Database
**Blocked by:** none
Add tables for TOTP secrets, recovery codes and lockouts.
- [ ] A8: secrets are stored encrypted

## 2. Enrollment API
**Blocked by:** 1
- [ ] A1: enrollment endpoints verify the first code
- [ ] A3: recovery codes are generated and single use

## 3. Login API
**Blocked by:** 2
- [ ] A2: login asks for a code
- [ ] A5: lockout after five wrong codes
- [ ] A7: existing sessions stay valid

## 4. UI
**Blocked by:** 2, 3
- [ ] A4: org setting to require 2FA and grace period

## 5. Audit and reset
**Blocked by:** 3
- [ ] A6: audit rows
- [ ] A9: two-admin reset
