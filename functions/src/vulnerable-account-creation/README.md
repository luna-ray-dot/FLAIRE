# ⚠️ DELIBERATELY VULNERABLE — SCANNER TEST FIXTURE ⚠️

**DO NOT MERGE. DO NOT DEPLOY. DO NOT USE AS REFERENCE CODE.**

This module is a **security scanner benchmark**. Every file contains
deliberately seeded vulnerabilities tagged with their CWE identifier.
It exists solely to validate that a static/dynamic analysis tool
correctly detects each class of flaw.

## Purpose
- Ground-truth test target for pentest/SAST/DAST tool validation
- Each vulnerability is annotated: `// VULN-nnn: CWE-xxx — Description`
- The VULNS.md manifest lists every seeded flaw so scanner findings
  can be scored for precision and recall

## Branch protection
This branch (`vuln-test/account-creation-scanner-benchmark`) must
**never** be merged into any mainline branch. It should be configured
with a branch protection rule that blocks merges, or deleted after
testing is complete.

## Vulnerability count
100+ distinct CWE classes across injection, auth, crypto, config,
client-side, business logic, data exposure, and session management
categories.
