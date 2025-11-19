const admin = require("firebase-admin");

admin.initializeApp({
  credential: admin.credential.cert(require("./serviceAccountKey.json")),
});

const uid = "dgrBsDMdSjNKJoZ52XpFKEiiCd23"; // reemplaza con el UID real del usuario

admin.auth().setCustomUserClaims(uid, { admin: true })
  .then(() => {
    console.log(`Usuario ${uid} ahora es ADMIN`);
  })
  .catch((error) => {
    console.error("Error asignando admin:", error);
  });
