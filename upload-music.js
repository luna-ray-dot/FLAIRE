const { initializeApp } = require('firebase/app');
const { getStorage, ref, uploadBytes, getDownloadURL } = require('firebase/storage');
const fs = require('fs');
const path = require('path');

// Your Firebase config
const firebaseConfig = {
  apiKey: "AIzaSyBg8iF9Z3TyxqQ5s8Y-8Ys5pK7sQ7qK7sQ", // Replace with actual
  authDomain: "maxx-a1e63.firebaseapp.com",
  projectId: "maxx-a1e63",
  storageBucket: "maxx-a1e63.appspot.com",
  messagingSenderId: "123456789",
  appId: "1:123456789:web:abcdef"
};

// Initialize Firebase
const app = initializeApp(firebaseConfig);
const storage = getStorage(app);

const moods = ['professional', 'casual', 'energetic', 'calm', 'educational', 'storytelling', 'conversational'];

async function uploadFile(mood) {
  const filePath = path.join(__dirname, 'assets', 'music', mood, 'track1.mp3');
  const storagePath = `music/${mood}/track1.mp3`;
  
  try {
    console.log(`📤 Uploading ${mood}...`);
    
    const fileBuffer = fs.readFileSync(filePath);
    const storageRef = ref(storage, storagePath);
    
    await uploadBytes(storageRef, fileBuffer, {
      contentType: 'audio/mpeg',
      cacheControl: 'public, max-age=31536000'
    });
    
    const url = await getDownloadURL(storageRef);
    console.log(`   ✅ ${mood} uploaded`);
    return true;
  } catch (error) {
    console.log(`   ❌ ${mood} failed: ${error.message}`);
    return false;
  }
}

async function uploadAll() {
  console.log('🚀 Uploading music to Firebase Storage...\n');
  
  for (const mood of moods) {
    await uploadFile(mood);
  }
  
  console.log('\n🎉 Upload complete!');
}

uploadAll().catch(console.error);
