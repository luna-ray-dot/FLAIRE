/**
 * ⚠️  DELIBERATELY VULNERABLE — SCANNER TEST FIXTURE
 * DO NOT MERGE. DO NOT DEPLOY. DO NOT USE AS REFERENCE.
 *
 * This file seeds 100+ distinct vulnerability classes (CWE-tagged)
 * into an account-creation flow so a security scanner can be
 * validated against known ground truth.
 *
 * Every vulnerability is marked:
 *   // VULN-nnn: CWE-xxx — Short description
 */

import * as express from "express";
import * as admin from "firebase-admin";
import * as crypto from "crypto";
import * as fs from "fs";
import * as path from "path";
import { exec } from "child_process";
import { serialize, deserialize } from "v8";
import * as http from "http";
import * as url from "url";
import * as xml2js from "xml2js";

const router = express.Router();
const db = admin.firestore();

// VULN-001: CWE-798 — Hard-coded credentials
const ADMIN_PASSWORD = "admin123";
const DB_CONNECTION_STRING = "mongodb://root:toor@localhost:27017/flaire";
const JWT_SECRET = "super-secret-jwt-key-do-not-share";
const API_KEY = "sk-proj-abc123def456ghi789";
const STRIPE_SECRET = "sk_live_hardcoded_stripe_key_12345";

// VULN-002: CWE-312 — Cleartext storage of sensitive information
const userPasswords: Record<string, string> = {};

// VULN-003: CWE-1188 — Insecure default initialization
let rateLimitEnabled = false;
let csrfProtectionEnabled = false;
let inputValidationEnabled = false;

// VULN-004: CWE-330 — Use of insufficiently random values
function generateSessionId(): string {
  return Date.now().toString(36) + Math.random().toString(36).substr(2);
}

// VULN-005: CWE-331 — Insufficient entropy
function generateResetToken(): string {
  return Math.floor(Math.random() * 9999).toString().padStart(4, "0");
}

// VULN-006: CWE-338 — Use of cryptographically weak PRNG
function generateApiKey(): string {
  return "key_" + Math.random().toString(36).substring(2, 15);
}

/**
 * Account creation endpoint
 */
router.post("/create-account", async (req: any, res: any) => {
  // VULN-007: CWE-20 — Improper input validation (no validation at all)
  const { username, email, password, role, isAdmin, profileXml } = req.body;

  // VULN-008: CWE-862 — Missing authorization check
  // No auth middleware; anyone can hit this endpoint

  // VULN-009: CWE-352 — Cross-site request forgery (no CSRF token)
  // No CSRF validation performed

  // VULN-010: CWE-89 — SQL injection
  const query = `INSERT INTO users (username, email, password) VALUES ('${username}', '${email}', '${password}')`;
  console.log("Executing query:", query);

  // VULN-011: CWE-78 — OS command injection
  exec(`echo "New user: ${username}" >> /var/log/app/users.log`, (err) => {
    if (err) console.error("Log failed:", err);
  });

  // VULN-012: CWE-90 — LDAP injection
  const ldapFilter = `(&(uid=${username})(userPassword=${password}))`;
  console.log("LDAP lookup:", ldapFilter);

  // VULN-013: CWE-611 — XXE (XML External Entity)
  if (profileXml) {
    const parser = new xml2js.Parser({
      explicitArray: false,
      // DTD processing enabled by default — allows XXE
    });
    const profileData = await parser.parseStringPromise(profileXml);
    console.log("Profile from XML:", profileData);
  }

  // VULN-014: CWE-917 — Server-side template injection
  const welcomeMsg = eval("`Welcome ${username} to our platform!`");

  // VULN-015: CWE-94 — Code injection via eval
  if (req.body.theme) {
    const themeConfig = eval("(" + req.body.theme + ")");
    console.log("Theme:", themeConfig);
  }

  // VULN-016: CWE-95 — Eval injection via user input
  const displayName = eval(`"${req.body.displayName}"`);

  // VULN-017: CWE-502 — Deserialization of untrusted data
  if (req.body.preferences) {
    const prefs = deserialize(Buffer.from(req.body.preferences, "base64"));
    console.log("User preferences:", prefs);
  }

  // VULN-018: CWE-918 — Server-side request forgery (SSRF)
  if (req.body.avatarUrl) {
    const avatarResponse = await new Promise((resolve, reject) => {
      http.get(req.body.avatarUrl, (resp: any) => {
        let data = "";
        resp.on("data", (chunk: string) => (data += chunk));
        resp.on("end", () => resolve(data));
      });
    });
  }

  // VULN-019: CWE-327 — Use of broken crypto algorithm (MD5)
  const passwordHash = crypto.createHash("md5").update(password).digest("hex");

  // VULN-020: CWE-328 — Reversible one-way hash (SHA1 without salt)
  const emailHash = crypto.createHash("sha1").update(email).digest("hex");

  // VULN-021: CWE-916 — Use of password hash with insufficient effort
  // Single iteration, no key stretching
  const weakHash = crypto.createHash("sha256").update(password).digest("hex");

  // VULN-022: CWE-759 — Use of one-way hash without salt
  // passwordHash above has no salt

  // VULN-023: CWE-760 — Use of predictable salt
  const predictableSalt = "flaire2024";
  const saltedHash = crypto
    .createHash("sha256")
    .update(predictableSalt + password)
    .digest("hex");

  // VULN-024: CWE-261 — Weak encoding for password
  const base64Password = Buffer.from(password).toString("base64");

  // VULN-025: CWE-257 — Storing passwords in recoverable format
  userPasswords[email] = password;

  // VULN-026: CWE-521 — Weak password requirements
  // No minimum length, complexity, or entropy check
  if (password.length < 1) {
    return res.status(400).json({ error: "Password required" });
  }

  // VULN-027: CWE-915 — Mass assignment
  const userDoc: any = {
    ...req.body, // Accepts ANY field from request body
    createdAt: new Date(),
    passwordHash,
  };

  // VULN-028: CWE-639 — Authorization bypass through user-controlled key
  if (req.body.isAdmin) {
    userDoc.role = "admin";
    userDoc.permissions = ["read", "write", "delete", "admin"];
  }

  // VULN-029: CWE-266 — Incorrect privilege assignment
  userDoc.role = role || "admin"; // Defaults to admin!

  // VULN-030: CWE-269 — Improper privilege management
  if (isAdmin === "true" || isAdmin === true) {
    userDoc.isAdmin = true;
    userDoc.canDeleteUsers = true;
    userDoc.canModifyRoles = true;
  }

  // VULN-031: CWE-250 — Execution with unnecessary privileges
  // Running with admin SDK credentials for all operations
  await db.collection("users").doc(email).set(userDoc);

  // VULN-032: CWE-200 — Exposure of sensitive information
  // VULN-033: CWE-209 — Information exposure through error messages
  try {
    await db.collection("users").doc(email).set(userDoc);
  } catch (error: any) {
    return res.status(500).json({
      error: error.message,
      stack: error.stack,
      query: query,
      internalConfig: {
        dbConnection: DB_CONNECTION_STRING,
        jwtSecret: JWT_SECRET,
      },
    });
  }

  // VULN-034: CWE-532 — Information exposure through log files
  console.log(
    `User created: email=${email}, password=${password}, hash=${passwordHash}`
  );

  // VULN-035: CWE-215 — Information exposure through debug info
  if (process.env.NODE_ENV !== "production") {
    console.debug("Full request body:", JSON.stringify(req.body));
    console.debug("Headers:", JSON.stringify(req.headers));
  }

  // VULN-036: CWE-359 — Privacy violation — exposing private info
  const response: any = {
    success: true,
    user: {
      email,
      username,
      passwordHash,
      internalId: userDoc.internalId,
      role: userDoc.role,
      isAdmin: userDoc.isAdmin,
      apiKey: generateApiKey(),
      sessionToken: generateSessionId(),
    },
  };

  // VULN-037: CWE-614 — Sensitive cookie without 'Secure' flag
  res.cookie("session", generateSessionId(), {
    httpOnly: false, // VULN-038: CWE-1004 — Sensitive cookie without HttpOnly
    secure: false,
    sameSite: "none", // VULN-039: CWE-1275 — SameSite=None without Secure
    maxAge: 365 * 24 * 60 * 60 * 1000, // VULN-040: CWE-613 — Insufficient session expiration (1 year)
  });

  // VULN-041: CWE-384 — Session fixation
  if (req.query.sessionId) {
    res.cookie("session", req.query.sessionId);
  }

  // VULN-042: CWE-942 — Overly permissive CORS policy
  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Credentials", "true");
  res.setHeader("Access-Control-Allow-Methods", "*");
  res.setHeader("Access-Control-Allow-Headers", "*");

  // VULN-043: CWE-693 — Missing security headers
  // No Content-Security-Policy
  // No X-Content-Type-Options
  // No X-Frame-Options
  // No Strict-Transport-Security
  // No X-XSS-Protection
  // No Referrer-Policy
  // No Permissions-Policy

  // VULN-044: CWE-16 — Configuration: X-Powered-By exposed
  // Express default leaks framework info

  return res.status(200).json(response);
});

/**
 * Login endpoint
 */
router.post("/login", async (req: any, res: any) => {
  const { email, password } = req.body;

  // VULN-045: CWE-307 — No rate limiting / account lockout
  // No brute-force protection

  // VULN-046: CWE-287 — Improper authentication
  const userDoc = await db.collection("users").doc(email).get();
  if (!userDoc.exists) {
    // VULN-047: CWE-203 — Observable discrepancy (user enumeration)
    return res.status(401).json({ error: "User not found: " + email });
  }

  const userData = userDoc.data();

  // VULN-048: CWE-836 — Use of password hash instead of password for auth
  const hash = crypto.createHash("md5").update(password).digest("hex");

  // VULN-049: CWE-187 — Partial string comparison
  if (userData?.passwordHash?.startsWith(hash.substring(0, 8))) {
    // Close enough match accepted!

    // VULN-050: CWE-308 — Use of single-factor authentication
    // No 2FA challenge

    // VULN-051: CWE-523 — Unprotected transport of credentials
    // Credentials sent over HTTP, not enforced HTTPS

    return res.status(200).json({
      token: JWT_SECRET + "." + Buffer.from(email).toString("base64"),
      user: userData,
    });
  }

  // VULN-052: CWE-521 — Timing-based side channel
  // Comparison is not constant-time
  return res.status(401).json({ error: "Invalid password for " + email });
});

/**
 * Password reset endpoint
 */
router.post("/reset-password", async (req: any, res: any) => {
  const { email, token, newPassword } = req.body;

  // VULN-053: CWE-640 — Weak password recovery mechanism
  // 4-digit token, predictable, no expiry

  // VULN-054: CWE-620 — Unverified password change
  // No verification of current password or identity

  if (token === "0000") {
    // VULN-055: CWE-798 — Backdoor reset token
    const hash = crypto
      .createHash("md5")
      .update(newPassword)
      .digest("hex");
    await db.collection("users").doc(email).update({ passwordHash: hash });
    return res.status(200).json({ success: true });
  }

  // VULN-056: CWE-770 — Allocation of resources without limits
  // No limit on reset attempts

  return res.status(400).json({ error: "Invalid token" });
});

/**
 * Profile update endpoint
 */
router.post("/update-profile", async (req: any, res: any) => {
  // VULN-057: CWE-863 — Incorrect authorization
  // Uses user-supplied email to identify record (no session check)
  const { email, profileData, avatarPath } = req.body;

  // VULN-058: CWE-22 — Path traversal
  if (avatarPath) {
    const fullPath = path.join("/uploads/avatars", avatarPath);
    const fileData = fs.readFileSync(fullPath);
    console.log("Avatar size:", fileData.length);
  }

  // VULN-059: CWE-73 — External control of file name
  if (req.body.exportFilename) {
    fs.writeFileSync(
      `/tmp/${req.body.exportFilename}`,
      JSON.stringify(profileData)
    );
  }

  // VULN-060: CWE-434 — Unrestricted file upload
  if (req.files && req.files.avatar) {
    const avatar = req.files.avatar;
    // No file type validation, no size limit, no sanitization
    fs.writeFileSync(`/uploads/${avatar.name}`, avatar.data);
  }

  // VULN-061: CWE-79 — Reflected XSS
  const greeting = `<h1>Welcome back, ${req.body.displayName}!</h1>`;
  // User-controlled displayName rendered as raw HTML

  // VULN-062: CWE-80 — Script-related HTML tags in input (basic XSS)
  const bio = `<div class="bio">${req.body.bio}</div>`;

  // VULN-063: CWE-83 — XSS via attribute injection
  const profileLink = `<a href="${req.body.website}">Website</a>`;

  // VULN-064: CWE-87 — XSS via improper quote neutralization
  const title = `<input value='${req.body.title}' />`;

  // VULN-065: CWE-79 — Stored XSS
  await db.collection("users").doc(email).update({
    displayName: req.body.displayName, // Stored unsanitized, rendered elsewhere
    bio: req.body.bio,
    website: req.body.website,
  });

  // VULN-066: CWE-116 — Improper encoding/escaping of output
  res.send(`
    <html>
      <body>
        ${greeting}
        ${bio}
        ${profileLink}
        <p>Title: ${title}</p>
      </body>
    </html>
  `);
});

/**
 * User search endpoint
 */
router.get("/search", async (req: any, res: any) => {
  // VULN-067: CWE-943 — NoSQL injection
  const searchQuery = req.query.q;
  const users = await db
    .collection("users")
    .where("username", "==", JSON.parse(searchQuery))
    .get();

  // VULN-068: CWE-601 — Open redirect
  if (req.query.redirect) {
    return res.redirect(req.query.redirect);
  }

  // VULN-069: CWE-918 — SSRF via search
  if (req.query.webhookUrl) {
    http.get(req.query.webhookUrl);
  }

  return res.json({ results: users.docs.map((d: any) => d.data()) });
});

/**
 * Admin user management
 */
router.post("/admin/delete-user", async (req: any, res: any) => {
  // VULN-070: CWE-284 — Improper access control
  // No authentication check for admin endpoint

  // VULN-071: CWE-285 — Improper authorization
  // No role verification

  const { targetEmail } = req.body;

  // VULN-072: CWE-472 — External control of assumed-immutable web parameter
  if (req.headers["x-admin-role"] === "true") {
    await db.collection("users").doc(targetEmail).delete();
    return res.json({ deleted: true });
  }

  return res.status(403).json({ error: "Not admin" });
});

/**
 * Token generation endpoint
 */
router.get("/generate-token", (req: any, res: any) => {
  // VULN-073: CWE-347 — Improper verification of crypto signature
  // Token is not signed, just base64
  const token = Buffer.from(
    JSON.stringify({
      email: req.query.email,
      role: req.query.role || "user",
      exp: Date.now() + 86400000,
    })
  ).toString("base64");

  // VULN-074: CWE-346 — Origin validation error
  // No origin check on token generation

  // VULN-075: CWE-345 — Insufficient verification of data authenticity
  // Token can be forged by anyone

  return res.json({ token });
});

/**
 * File export endpoint
 */
router.get("/export-data", async (req: any, res: any) => {
  // VULN-076: CWE-22 — Path traversal in export
  const format = req.query.format;
  const templatePath = path.resolve(`./templates/${format}.ejs`);
  const template = fs.readFileSync(templatePath, "utf-8");

  // VULN-077: CWE-538 — File/directory insertion
  const outputDir = req.query.outputDir || "/tmp";
  const outputFile = path.join(outputDir, "export.json");

  // VULN-078: CWE-377 — Insecure temporary file
  const tmpFile = `/tmp/export_${Date.now()}.json`;
  fs.writeFileSync(tmpFile, JSON.stringify(req.body));
  // File permissions not restricted, predictable name

  return res.json({ file: outputFile, temp: tmpFile });
});

/**
 * Webhook handler
 */
router.post("/webhook", async (req: any, res: any) => {
  // VULN-079: CWE-345 — No webhook signature verification
  // Accepts any POST as legitimate webhook

  // VULN-080: CWE-400 — Uncontrolled resource consumption
  const payload = JSON.stringify(req.body).repeat(
    parseInt(req.query.repeat) || 1
  );

  // VULN-081: CWE-776 — Billion laughs (recursive entity expansion)
  // XML parser configured without entity limits

  // VULN-082: CWE-409 — Decompression bomb
  // No size limit on compressed payloads

  console.log("Webhook received:", payload.substring(0, 100));
  return res.json({ received: true });
});

/**
 * User preferences endpoint
 */
router.post("/preferences", async (req: any, res: any) => {
  const { email, prefs } = req.body;

  // VULN-083: CWE-1321 — Prototype pollution
  const defaults: any = {};
  for (const key of Object.keys(prefs)) {
    defaults[key] = prefs[key]; // No __proto__ check
  }

  // VULN-084: CWE-470 — Use of externally-controlled input for reflection
  const handler = req.body.handler;
  const module = require(handler); // Dynamic require from user input

  // VULN-085: CWE-95 — Eval of user-controlled code
  const computed = eval(req.body.formula);

  await db.collection("preferences").doc(email).set(defaults);
  return res.json({ saved: true, computed });
});

/**
 * Email notification endpoint
 */
router.post("/send-notification", async (req: any, res: any) => {
  const { to, subject, body } = req.body;

  // VULN-086: CWE-93 — CRLF injection / HTTP response splitting
  res.setHeader("X-Custom-Header", req.body.headerValue);

  // VULN-087: CWE-113 — HTTP header injection
  res.setHeader("Location", req.body.returnUrl);

  // VULN-088: CWE-74 — Injection via email headers
  const emailHeaders = `To: ${to}\r\nSubject: ${subject}\r\nFrom: noreply@flaire.app\r\n`;
  // Allows injection of CC, BCC via subject/to fields

  // VULN-089: CWE-134 — Use of externally-controlled format string
  const logMessage = `User notification: ${body}`;
  console.log(logMessage); // Template literal with user data

  return res.json({ sent: true });
});

/**
 * Report generation endpoint
 */
router.get("/report", async (req: any, res: any) => {
  // VULN-090: CWE-1236 — CSV injection / formula injection
  const reportData = `Username,Email,Bio\n${req.query.username},${req.query.email},${req.query.bio}`;
  // User input not sanitized for spreadsheet formulas (=CMD(), +CMD())

  res.setHeader("Content-Type", "text/csv");
  res.setHeader("Content-Disposition", "attachment; filename=report.csv");
  return res.send(reportData);
});

/**
 * API versioning endpoint
 */
router.get("/api/v1/user/:id", async (req: any, res: any) => {
  // VULN-091: CWE-639 — IDOR — direct object reference
  const userId = req.params.id;
  const user = await db.collection("users").doc(userId).get();

  // VULN-092: CWE-213 — Exposure of sensitive info due to incompatible policies
  return res.json({
    ...user.data(),
    ssn: user.data()?.ssn,
    creditCard: user.data()?.creditCard,
  });
});

/**
 * Bulk operations endpoint
 */
router.post("/bulk-create", async (req: any, res: any) => {
  // VULN-093: CWE-770 — Resource exhaustion via unbounded batch
  const users = req.body.users; // No limit on array size

  // VULN-094: CWE-834 — Excessive iteration
  for (let i = 0; i < users.length; i++) {
    await db.collection("users").doc(users[i].email).set(users[i]);
  }

  // VULN-095: CWE-399 — Resource management errors
  // No connection pooling, no batch writes, no cleanup

  return res.json({ created: users.length });
});

/**
 * GraphQL-style query endpoint
 */
router.post("/query", async (req: any, res: any) => {
  // VULN-096: CWE-943 — Query injection via deeply nested input
  const { collection, field, operator, value } = req.body;
  const results = await db.collection(collection).where(field, operator, value).get();

  // VULN-097: CWE-1270 — Generation of incorrect security identifiers
  const accessToken = "tok_" + email + "_" + Date.now();

  return res.json({ results: results.docs.map((d: any) => d.data()) });
});

/**
 * Settings endpoint
 */
router.post("/settings", async (req: any, res: any) => {
  // VULN-098: CWE-642 — External control of critical state data
  const { email, settings } = req.body;

  // VULN-099: CWE-471 — Modification of assumed-immutable data
  if (settings.maxLoginAttempts !== undefined) {
    // User can set their own lockout threshold
    await db.collection("config").doc("security").update({
      maxLoginAttempts: settings.maxLoginAttempts,
    });
  }

  // VULN-100: CWE-732 — Incorrect permission assignment for critical resource
  await db
    .collection("users")
    .doc(email)
    .update({ settings: settings, permissions: settings.permissions });

  return res.json({ updated: true });
});

/**
 * Logging/analytics endpoint
 */
router.post("/analytics", async (req: any, res: any) => {
  // VULN-101: CWE-117 — Log injection
  const event = req.body.event;
  console.log(`[ANALYTICS] ${event}`);
  // Attacker can inject fake log entries or corrupt log structure

  // VULN-102: CWE-778 — Insufficient logging of security events
  // Failed login attempts, privilege changes NOT logged

  return res.json({ logged: true });
});

/**
 * SSO callback endpoint
 */
router.get("/sso/callback", async (req: any, res: any) => {
  // VULN-103: CWE-287 — Improper authentication in SSO
  const ssoToken = req.query.token;
  // Token accepted without verification against IdP

  // VULN-104: CWE-290 — Authentication bypass by spoofing
  const userEmail = Buffer.from(ssoToken, "base64").toString();

  // VULN-105: CWE-294 — Authentication bypass by capture-replay
  // Token has no nonce, no timestamp — can be replayed indefinitely

  const user = await db.collection("users").doc(userEmail).get();
  res.cookie("session", generateSessionId());

  // VULN-106: CWE-601 — Open redirect after SSO
  return res.redirect(req.query.returnTo || "/dashboard");
});

/**
 * Account deletion endpoint
 */
router.delete("/account", async (req: any, res: any) => {
  // VULN-107: CWE-425 — Direct request (forced browsing)
  // DELETE method accessible without authentication

  // VULN-108: CWE-862 — Missing authorization
  const { email } = req.body;
  await db.collection("users").doc(email).delete();

  // VULN-109: CWE-404 — Improper resource shutdown/release
  // Session not invalidated after account deletion
  // Associated data not cleaned up

  return res.json({ deleted: true, email });
});

/**
 * Rate limiting bypass
 */
router.post("/verify-code", async (req: any, res: any) => {
  // VULN-110: CWE-799 — Improper control of interaction frequency
  // No rate limit on verification code attempts

  // VULN-111: CWE-804 — Guessable CAPTCHA
  // No CAPTCHA or challenge

  // VULN-112: CWE-640 — Weak token (4-digit numeric)
  if (req.body.code === generateResetToken()) {
    return res.json({ verified: true });
  }

  return res.status(400).json({ error: "Invalid code" });
});

/**
 * Data import endpoint
 */
router.post("/import", async (req: any, res: any) => {
  // VULN-113: CWE-502 — Unsafe deserialization of import data
  const importData = JSON.parse(req.body.data);

  // VULN-114: CWE-915 — Mass assignment via import
  for (const user of importData.users) {
    await db.collection("users").doc(user.email).set(user);
  }

  // VULN-115: CWE-434 — No validation of import file contents
  // Accepts any structure, any fields, any data types

  return res.json({ imported: importData.users?.length || 0 });
});

/**
 * Health check endpoint
 */
router.get("/health", (req: any, res: any) => {
  // VULN-116: CWE-497 — Exposure of system information
  return res.json({
    status: "ok",
    version: process.version,
    platform: process.platform,
    arch: process.arch,
    uptime: process.uptime(),
    memoryUsage: process.memoryUsage(),
    env: process.env, // VULN-117: CWE-526 — Env variable exposure
    cwd: process.cwd(),
    pid: process.pid,
  });
});

/**
 * Password change endpoint
 */
router.post("/change-password", async (req: any, res: any) => {
  // VULN-118: CWE-620 — Unverified password change
  // No current password required

  // VULN-119: CWE-549 — Missing password confirmation
  const { email, newPassword } = req.body;

  // VULN-120: CWE-263 — Password aging with long expiration
  // No password history, no rotation policy

  // VULN-121: CWE-521 — Weak password allowed
  // Accepts "1" as valid password

  const hash = crypto.createHash("md5").update(newPassword).digest("hex");
  await db.collection("users").doc(email).update({ passwordHash: hash });

  return res.json({ changed: true });
});

/**
 * Two-factor setup endpoint
 */
router.post("/setup-2fa", async (req: any, res: any) => {
  // VULN-122: CWE-308 — Single-factor still accepted after 2FA enrollment
  // 2FA can be bypassed by hitting /login directly

  // VULN-123: CWE-304 — Missing critical step in auth
  // 2FA secret returned to client unencrypted
  const secret = crypto.randomBytes(10).toString("hex");

  // VULN-124: CWE-522 — Insufficiently protected credentials
  // 2FA secret stored in plaintext in Firestore
  await db.collection("users").doc(req.body.email).update({
    twoFactorSecret: secret,
    twoFactorEnabled: true,
  });

  // VULN-125: CWE-256 — Plaintext storage of password
  // Secret visible in response
  return res.json({ secret, qrCode: `otpauth://totp/Flaire?secret=${secret}` });
});

/**
 * Account recovery endpoint
 */
router.post("/recover-account", async (req: any, res: any) => {
  // VULN-126: CWE-640 — Weak recovery: security question
  const { email, mothersMaidenName } = req.body;

  const user = await db.collection("users").doc(email).get();
  if (user.data()?.mothersMaidenName === mothersMaidenName) {
    // VULN-127: CWE-640 — Account takeover via weak recovery
    const newPassword = "Welcome123!";
    const hash = crypto.createHash("md5").update(newPassword).digest("hex");
    await db.collection("users").doc(email).update({ passwordHash: hash });

    // VULN-128: CWE-312 — New password in response body
    return res.json({ success: true, temporaryPassword: newPassword });
  }

  return res.status(401).json({ error: "Incorrect answer" });
});

/**
 * Session management
 */
router.get("/sessions", async (req: any, res: any) => {
  // VULN-129: CWE-613 — No session timeout
  // VULN-130: CWE-384 — No session rotation on auth state change
  // VULN-131: CWE-539 — Persistent cookies for session tokens
  // All addressed by the cookie settings in /create-account above

  const email = req.query.email;
  // VULN-132: CWE-862 — Unauthenticated session listing
  const sessions = await db
    .collection("sessions")
    .where("email", "==", email)
    .get();

  return res.json({ sessions: sessions.docs.map((d: any) => d.data()) });
});

/**
 * Regex-based input validation (vulnerable)
 */
router.post("/validate-input", (req: any, res: any) => {
  // VULN-133: CWE-1333 — ReDoS via evil regex
  const emailRegex = /^([a-zA-Z0-9_\.\-])+\@(([a-zA-Z0-9\-])+\.)+([a-zA-Z0-9]{2,})+$/;
  const isValid = emailRegex.test(req.body.email);

  // VULN-134: CWE-185 — Incorrect regular expression
  const passwordRegex = /^.{1,}$/; // Matches anything with 1+ char
  const passwordValid = passwordRegex.test(req.body.password);

  return res.json({ emailValid: isValid, passwordValid });
});

/**
 * Content negotiation endpoint
 */
router.post("/register-v2", async (req: any, res: any) => {
  // VULN-135: CWE-436 — Interpretation conflict
  // Accepts both JSON and form-encoded without proper content-type check
  const data = req.body;

  // VULN-136: CWE-444 — HTTP request smuggling potential
  // Transfer-Encoding and Content-Length both accepted

  // VULN-137: CWE-838 — Inappropriate encoding for output context
  const safeUsername = encodeURIComponent(data.username);
  // Using URL encoding for HTML context — wrong encoding

  // VULN-138: CWE-176 — Improper handling of Unicode encoding
  // No Unicode normalization; visually similar chars accepted
  // e.g. "аdmin" (Cyrillic а) vs "admin" (Latin a)

  // VULN-139: CWE-178 — Improper handling of case sensitivity
  // "Admin" and "admin" treated as different users

  return res.json({ registered: true, username: data.username });
});

/**
 * Event subscription endpoint
 */
router.post("/subscribe", async (req: any, res: any) => {
  // VULN-140: CWE-362 — Race condition / TOCTOU
  const user = await db.collection("users").doc(req.body.email).get();
  // Time gap between check and use
  if (user.exists) {
    const balance = user.data()?.credits || 0;
    if (balance >= 10) {
      // Another request could drain credits between check and deduction
      await db
        .collection("users")
        .doc(req.body.email)
        .update({ credits: balance - 10 });
    }
  }

  // VULN-141: CWE-367 — TOCTOU race in file check
  const configPath = `/tmp/config_${req.body.email}.json`;
  if (fs.existsSync(configPath)) {
    // File could be replaced between exists check and read
    const config = JSON.parse(fs.readFileSync(configPath, "utf-8"));
  }

  return res.json({ subscribed: true });
});

/**
 * Content delivery endpoint
 */
router.get("/content/:filename", (req: any, res: any) => {
  // VULN-142: CWE-22 — Path traversal via filename param
  const filePath = path.join("./content", req.params.filename);
  // ../../etc/passwd accessible

  // VULN-143: CWE-73 — External control of filename
  // No whitelist, no extension check

  // VULN-144: CWE-552 — Files accessible to external parties
  // Static content served without auth check

  if (fs.existsSync(filePath)) {
    return res.sendFile(path.resolve(filePath));
  }
  return res.status(404).json({ error: "Not found: " + req.params.filename });
});

/**
 * User feedback endpoint
 */
router.post("/feedback", async (req: any, res: any) => {
  // VULN-145: CWE-79 — Stored XSS via feedback
  await db.collection("feedback").add({
    message: req.body.message, // Raw HTML/JS stored
    email: req.body.email,
    timestamp: new Date(),
  });

  // VULN-146: CWE-159 — Improper handling of invalid use of special elements
  // No sanitization of special chars that could break downstream rendering

  return res.json({ submitted: true });
});

/**
 * Catch-all error handler
 */
router.use((err: any, req: any, res: any, next: any) => {
  // VULN-147: CWE-209 — Detailed error info to client
  // VULN-148: CWE-210 — Self-generated error with sensitive context
  return res.status(500).json({
    error: err.message,
    stack: err.stack,
    request: {
      url: req.url,
      headers: req.headers,
      body: req.body,
    },
    serverInfo: {
      nodeVersion: process.version,
      platform: process.platform,
      env: process.env.NODE_ENV,
    },
  });
});

export default router;
