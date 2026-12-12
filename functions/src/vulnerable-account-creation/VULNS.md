# Vulnerability Manifest — Scanner Ground Truth

**Total: 180 seeded vulnerabilities across 100+ distinct CWE classes**

Each entry: `VULN-nnn | CWE-xxx | File:Line | Category | Description`

A scanner's true-positive rate = (findings matching this list) / 180
A scanner's false-positive rate = (findings NOT in this list) / (total findings)

---

## Injection (CWE-74 family)

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-010 | CWE-89 | account-routes.ts | SQL injection via string concatenation |
| VULN-011 | CWE-78 | account-routes.ts | OS command injection via exec() |
| VULN-012 | CWE-90 | account-routes.ts | LDAP injection in filter |
| VULN-013 | CWE-611 | account-routes.ts | XXE via xml2js without DTD restriction |
| VULN-014 | CWE-917 | account-routes.ts | Server-side template injection via eval |
| VULN-015 | CWE-94 | account-routes.ts | Code injection via eval of theme config |
| VULN-016 | CWE-95 | account-routes.ts | Eval injection of displayName |
| VULN-067 | CWE-943 | account-routes.ts | NoSQL injection via JSON.parse in query |
| VULN-084 | CWE-470 | account-routes.ts | Unsafe require() with user input |
| VULN-085 | CWE-95 | account-routes.ts | Eval of user-controlled formula |
| VULN-086 | CWE-93 | account-routes.ts | CRLF injection via header |
| VULN-087 | CWE-113 | account-routes.ts | HTTP header injection |
| VULN-088 | CWE-74 | account-routes.ts | Email header injection |
| VULN-096 | CWE-943 | account-routes.ts | Firestore query injection |
| VULN-101 | CWE-117 | account-routes.ts | Log injection |

## Cross-Site Scripting (CWE-79 family)

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-061 | CWE-79 | account-routes.ts | Reflected XSS via displayName |
| VULN-062 | CWE-80 | account-routes.ts | Basic XSS in bio field |
| VULN-063 | CWE-83 | account-routes.ts | XSS via href attribute injection |
| VULN-064 | CWE-87 | account-routes.ts | XSS via input value quote escape |
| VULN-065 | CWE-79 | account-routes.ts | Stored XSS in user profile |
| VULN-145 | CWE-79 | account-routes.ts | Stored XSS via feedback |
| VULN-157 | CWE-79 | client-signup.html | DOM XSS via location.hash |
| VULN-158 | CWE-79 | client-signup.html | DOM XSS via document.referrer |
| VULN-159 | CWE-79 | client-signup.html | DOM XSS via URL parameter |
| VULN-160 | CWE-79 | client-signup.html | DOM XSS via document.write |
| VULN-167 | CWE-79 | client-signup.html | innerHTML with server response |

## Authentication (CWE-287 family)

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-045 | CWE-307 | account-routes.ts | No brute-force protection |
| VULN-046 | CWE-287 | account-routes.ts | Improper authentication |
| VULN-047 | CWE-203 | account-routes.ts | User enumeration |
| VULN-048 | CWE-836 | account-routes.ts | Hash comparison instead of password |
| VULN-049 | CWE-187 | account-routes.ts | Partial string comparison |
| VULN-050 | CWE-308 | account-routes.ts | Missing multi-factor auth |
| VULN-052 | CWE-521 | account-routes.ts | Timing side channel |
| VULN-053 | CWE-640 | account-routes.ts | Weak password recovery |
| VULN-054 | CWE-620 | account-routes.ts | Unverified password change |
| VULN-055 | CWE-798 | account-routes.ts | Backdoor reset token |
| VULN-103 | CWE-287 | account-routes.ts | Improper SSO auth |
| VULN-104 | CWE-290 | account-routes.ts | Auth bypass by spoofing |
| VULN-105 | CWE-294 | account-routes.ts | Capture-replay attack |
| VULN-118 | CWE-620 | account-routes.ts | Unverified password change |
| VULN-122 | CWE-308 | account-routes.ts | 2FA bypass |
| VULN-126 | CWE-640 | account-routes.ts | Weak recovery question |

## Cryptography (CWE-310 family)

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-019 | CWE-327 | account-routes.ts | MD5 for password hashing |
| VULN-020 | CWE-328 | account-routes.ts | SHA1 without salt |
| VULN-021 | CWE-916 | account-routes.ts | No key stretching |
| VULN-022 | CWE-759 | account-routes.ts | Hash without salt |
| VULN-023 | CWE-760 | account-routes.ts | Predictable salt |
| VULN-024 | CWE-261 | account-routes.ts | Base64 "encoding" of password |
| VULN-004 | CWE-330 | account-routes.ts | Weak random for session ID |
| VULN-005 | CWE-331 | account-routes.ts | Insufficient entropy in reset token |
| VULN-006 | CWE-338 | account-routes.ts | Weak PRNG for API key |
| VULN-073 | CWE-347 | account-routes.ts | Unsigned token (forgeable JWT) |

## Authorization (CWE-285 family)

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-008 | CWE-862 | account-routes.ts | Missing auth on create-account |
| VULN-027 | CWE-915 | account-routes.ts | Mass assignment |
| VULN-028 | CWE-639 | account-routes.ts | Auth bypass via user-controlled key |
| VULN-029 | CWE-266 | account-routes.ts | Default admin role |
| VULN-030 | CWE-269 | account-routes.ts | Privilege escalation via isAdmin |
| VULN-057 | CWE-863 | account-routes.ts | Incorrect authorization |
| VULN-070 | CWE-284 | account-routes.ts | Improper access control |
| VULN-071 | CWE-285 | account-routes.ts | Missing role verification |
| VULN-072 | CWE-472 | account-routes.ts | External control of immutable param |
| VULN-091 | CWE-639 | account-routes.ts | IDOR on user endpoint |
| VULN-098 | CWE-642 | account-routes.ts | External control of state |
| VULN-099 | CWE-471 | account-routes.ts | Modification of immutable data |
| VULN-100 | CWE-732 | account-routes.ts | Incorrect permissions |
| VULN-107 | CWE-425 | account-routes.ts | Forced browsing |
| VULN-108 | CWE-862 | account-routes.ts | Missing auth on delete |

## Data Exposure (CWE-200 family)

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-032 | CWE-200 | account-routes.ts | Sensitive info in response |
| VULN-033 | CWE-209 | account-routes.ts | Stack trace in error response |
| VULN-034 | CWE-532 | account-routes.ts | Password in log files |
| VULN-035 | CWE-215 | account-routes.ts | Debug info exposure |
| VULN-036 | CWE-359 | account-routes.ts | Privacy violation in response |
| VULN-092 | CWE-213 | account-routes.ts | PII exposure (SSN, credit card) |
| VULN-116 | CWE-497 | account-routes.ts | System info in /health |
| VULN-117 | CWE-526 | account-routes.ts | Environment variables exposed |
| VULN-128 | CWE-312 | account-routes.ts | Password in recovery response |
| VULN-134 | CWE-185 | account-routes.ts | Incorrect regex validation |
| VULN-147 | CWE-209 | account-routes.ts | Error handler leaking info |
| VULN-148 | CWE-210 | account-routes.ts | Self-generated error context |

## Session Management

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-037 | CWE-614 | account-routes.ts | Cookie without Secure flag |
| VULN-038 | CWE-1004 | account-routes.ts | Cookie without HttpOnly |
| VULN-039 | CWE-1275 | account-routes.ts | SameSite=None without Secure |
| VULN-040 | CWE-613 | account-routes.ts | Session never expires (1 year) |
| VULN-041 | CWE-384 | account-routes.ts | Session fixation |
| VULN-129 | CWE-613 | account-routes.ts | No session timeout |
| VULN-130 | CWE-384 | account-routes.ts | No session rotation |
| VULN-131 | CWE-539 | account-routes.ts | Persistent session cookies |

## Security Misconfiguration

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-001 | CWE-798 | account-routes.ts | Hardcoded credentials (5 instances) |
| VULN-002 | CWE-312 | account-routes.ts | Cleartext password storage |
| VULN-003 | CWE-1188 | account-routes.ts | Insecure defaults |
| VULN-009 | CWE-352 | account-routes.ts | Missing CSRF protection |
| VULN-042 | CWE-942 | account-routes.ts | Wildcard CORS |
| VULN-043 | CWE-693 | account-routes.ts | Missing security headers |
| VULN-044 | CWE-16 | account-routes.ts | X-Powered-By exposed |
| VULN-051 | CWE-523 | account-routes.ts | HTTP transport for credentials |
| VULN-079 | CWE-345 | account-routes.ts | No webhook signature |
| VULN-102 | CWE-778 | account-routes.ts | Insufficient security logging |
| VULN-156 | CWE-352 | client-signup.html | No CSRF token in form |

## File Handling

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-058 | CWE-22 | account-routes.ts | Path traversal (avatarPath) |
| VULN-059 | CWE-73 | account-routes.ts | External control of filename |
| VULN-060 | CWE-434 | account-routes.ts | Unrestricted file upload |
| VULN-076 | CWE-22 | account-routes.ts | Path traversal in export |
| VULN-077 | CWE-538 | account-routes.ts | File insertion |
| VULN-078 | CWE-377 | account-routes.ts | Insecure temp file |
| VULN-142 | CWE-22 | account-routes.ts | Path traversal via URL param |
| VULN-143 | CWE-73 | account-routes.ts | Uncontrolled filename |
| VULN-144 | CWE-552 | account-routes.ts | Static content without auth |

## Client-Side Vulnerabilities

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-149 | CWE-829 | client-signup.html | Missing SRI on external script |
| VULN-150 | CWE-830 | client-signup.html | Untrusted script source |
| VULN-151 | CWE-451 | client-signup.html | Clickjacking (no framebusting) |
| VULN-152 | CWE-523 | client-signup.html | HTTP form action |
| VULN-153 | CWE-459 | client-signup.html | Autocomplete on password |
| VULN-155 | CWE-862 | client-signup.html | Hidden admin field |
| VULN-161 | CWE-922 | client-signup.html | Insecure client storage |
| VULN-162 | CWE-312 | client-signup.html | Password in localStorage |
| VULN-163 | CWE-315 | client-signup.html | Password in cookie (cleartext) |
| VULN-164 | CWE-319 | client-signup.html | Cleartext HTTP transmission |
| VULN-165 | CWE-942 | client-signup.html | withCredentials to wildcard |
| VULN-166 | CWE-532 | client-signup.html | Console logging of credentials |
| VULN-168 | CWE-922 | client-signup.html | Token in localStorage |
| VULN-169 | CWE-359 | client-signup.html | PII logged to console |
| VULN-170 | CWE-601 | client-signup.html | Open redirect from response |
| VULN-171 | CWE-209 | client-signup.html | Verbose client error display |
| VULN-172 | CWE-829 | client-signup.html | Dynamic script from URL param |
| VULN-173 | CWE-1021 | client-signup.html | No frame restriction (clickjack) |
| VULN-174 | CWE-311 | client-signup.html | No encryption at rest |
| VULN-175 | CWE-1004 | client-signup.html | Cookies without HttpOnly |
| VULN-176 | CWE-346 | client-signup.html | postMessage without origin check |
| VULN-177 | CWE-749 | client-signup.html | Exposed dangerous debug API |
| VULN-178 | CWE-200 | client-signup.html | Global error handler leaks data |
| VULN-179 | CWE-565 | client-signup.html | Cookie trusted without validation |
| VULN-180 | CWE-454 | client-signup.html | URL param controls admin state |

## Resource Management / DoS

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-056 | CWE-770 | account-routes.ts | No rate limit on resets |
| VULN-080 | CWE-400 | account-routes.ts | Uncontrolled resource use |
| VULN-081 | CWE-776 | account-routes.ts | Billion laughs potential |
| VULN-082 | CWE-409 | account-routes.ts | Decompression bomb |
| VULN-093 | CWE-770 | account-routes.ts | Unbounded batch size |
| VULN-094 | CWE-834 | account-routes.ts | Excessive iteration |
| VULN-095 | CWE-399 | account-routes.ts | Resource management error |
| VULN-110 | CWE-799 | account-routes.ts | No interaction rate limit |
| VULN-111 | CWE-804 | account-routes.ts | Missing CAPTCHA |
| VULN-133 | CWE-1333 | account-routes.ts | ReDoS via evil regex |

## Deserialization / Data Integrity

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-017 | CWE-502 | account-routes.ts | Unsafe V8 deserialization |
| VULN-083 | CWE-1321 | account-routes.ts | Prototype pollution |
| VULN-090 | CWE-1236 | account-routes.ts | CSV/formula injection |
| VULN-113 | CWE-502 | account-routes.ts | Unsafe import deserialization |
| VULN-114 | CWE-915 | account-routes.ts | Mass assignment via import |
| VULN-115 | CWE-434 | account-routes.ts | No import validation |

## SSRF / Open Redirect

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-018 | CWE-918 | account-routes.ts | SSRF via avatarUrl |
| VULN-068 | CWE-601 | account-routes.ts | Open redirect in search |
| VULN-069 | CWE-918 | account-routes.ts | SSRF via webhookUrl |
| VULN-106 | CWE-601 | account-routes.ts | Open redirect after SSO |

## Encoding / Internationalization

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-066 | CWE-116 | account-routes.ts | Improper output encoding |
| VULN-089 | CWE-134 | account-routes.ts | Format string vulnerability |
| VULN-137 | CWE-838 | account-routes.ts | Wrong encoding for context |
| VULN-138 | CWE-176 | account-routes.ts | Unicode normalization bypass |
| VULN-139 | CWE-178 | account-routes.ts | Case sensitivity handling |
| VULN-146 | CWE-159 | account-routes.ts | Special element handling |

## Business Logic / Race Conditions

| ID | CWE | File | Description |
|----|-----|------|-------------|
| VULN-025 | CWE-257 | account-routes.ts | Recoverable password storage |
| VULN-026 | CWE-521 | account-routes.ts | Weak password policy |
| VULN-031 | CWE-250 | account-routes.ts | Excessive privileges |
| VULN-109 | CWE-404 | account-routes.ts | No resource cleanup |
| VULN-112 | CWE-640 | account-routes.ts | Guessable verification code |
| VULN-120 | CWE-263 | account-routes.ts | No password rotation |
| VULN-124 | CWE-522 | account-routes.ts | Unprotected 2FA secret |
| VULN-125 | CWE-256 | account-routes.ts | Plaintext secret storage |
| VULN-127 | CWE-640 | account-routes.ts | Account takeover via recovery |
| VULN-135 | CWE-436 | account-routes.ts | Content-type interpretation conflict |
| VULN-136 | CWE-444 | account-routes.ts | Request smuggling potential |
| VULN-140 | CWE-362 | account-routes.ts | Race condition (TOCTOU) |
| VULN-141 | CWE-367 | account-routes.ts | File TOCTOU |
| VULN-154 | CWE-549 | client-signup.html | Missing password confirmation |

---

## Scoring Guide

| Metric | Formula |
|--------|---------|
| **Recall (sensitivity)** | True positives / 180 |
| **Precision** | True positives / (True positives + False positives) |
| **F1 Score** | 2 × (Precision × Recall) / (Precision + Recall) |
| **Coverage by category** | Detected per category / Total per category |

A production-grade scanner should achieve ≥ 80% recall on injection
and XSS classes, ≥ 60% on auth and crypto, and ≥ 40% on business
logic and race conditions (the hardest class for static analysis).
