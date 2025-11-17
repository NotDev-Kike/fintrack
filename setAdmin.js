const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json'); // ruta a tu JSON

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const email = 'admin@admin.com';

async function setAdmin() {
  try {
    const user = await admin.auth().getUserByEmail(email);
    await admin.auth().setCustomUserClaims(user.uid, { admin: true });
    console.log(`Usuario ${email} ahora es admin.`);
  } catch (error) {
    console.error('Error asignando admin:', error);
  }
}

setAdmin();
