// Create user profile document using Firebase REST API
// This script uses your existing Firebase authentication

const https = require('https');
const fs = require('fs');
const path = require('path');

const PROJECT_ID = 'maxx-a1e63';
const USER_ID = 'kILY7vn0vJPbrh9Sbe7X93uvbW43';

// Get the Firebase auth token from the config
const configPath = path.join(process.env.HOME, '.config/configstore/firebase-tools.json');

async function getAccessToken() {
  try {
    const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));
    if (config.tokens && config.tokens.access_token) {
      return config.tokens.access_token;
    }
    throw new Error('No access token found');
  } catch (error) {
    console.error('Error reading Firebase config:', error.message);
    process.exit(1);
  }
}

async function createUserProfile(accessToken) {
  const timestamp = new Date().toISOString();
  
  const documentData = {
    fields: {
      displayName: { stringValue: "Approved Thuram" },
      email: { stringValue: "approvedthuram@gmail.com" },
      username: { stringValue: "approvedthuram" },
      isOnline: { booleanValue: false },
      level: { integerValue: "1" },
      xp: { integerValue: "0" },
      totalXP: { integerValue: "0" },
      photoURL: { stringValue: "" },
      bio: { stringValue: "" },
      createdAt: { timestampValue: timestamp },
      lastActive: { timestampValue: timestamp }
    }
  };

  const data = JSON.stringify(documentData);

  const options = {
    hostname: 'firestore.googleapis.com',
    port: 443,
    path: `/v1/projects/${PROJECT_ID}/databases/(default)/documents/user_profiles?documentId=${USER_ID}`,
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Content-Length': data.length,
      'Authorization': `Bearer ${accessToken}`
    },
    timeout: 30000
  };

  return new Promise((resolve, reject) => {
    const req = https.request(options, (res) => {
      let body = '';
      res.on('data', (chunk) => body += chunk);
      res.on('end', () => {
        if (res.statusCode === 200 || res.statusCode === 201) {
          resolve({ success: true, body: JSON.parse(body) });
        } else if (res.statusCode === 409) {
          resolve({ success: true, exists: true, message: 'Document already exists' });
        } else {
          reject(new Error(`HTTP ${res.statusCode}: ${body}`));
        }
      });
    });

    req.on('error', (error) => reject(error));
    req.on('timeout', () => {
      req.destroy();
      reject(new Error('Request timed out'));
    });

    req.write(data);
    req.end();
  });
}

async function main() {
  console.log('🔥 Creating User Profile Document via Firebase REST API\n');
  console.log(`📝 Collection: user_profiles`);
  console.log(`📝 Document ID: ${USER_ID}\n`);

  try {
    console.log('🔑 Getting Firebase access token...');
    const accessToken = await getAccessToken();
    console.log('✅ Access token retrieved\n');

    console.log('📤 Creating document...');
    const result = await createUserProfile(accessToken);
    
    if (result.exists) {
      console.log('ℹ️  Document already exists (no action needed)');
    } else {
      console.log('✅ User profile created successfully!');
    }
    
    console.log('\n🎉 Done! The user profile document is now in Firestore.');

  } catch (error) {
    console.error('❌ Error:', error.message);
    
    if (error.message.includes('409') || error.message.includes('ALREADY_EXISTS')) {
      console.log('\nℹ️  The document already exists - this is OK!');
    } else if (error.message.includes('timeout') || error.message.includes('Timeout')) {
      console.log('\n⚠️  Request timed out. Try again or create manually in Firebase Console.');
    } else {
      console.log('\n💡 Try creating the document manually in Firebase Console:');
      console.log(`   https://console.firebase.google.com/project/${PROJECT_ID}/firestore/data/~2Fuser_profiles`);
    }
  }
}

main();
