// Đăng nhập Google bằng popup của Firebase JS SDK, trả về Google ID token cho
// app Flutter (xem lib/features/account/google_id_token_source_web.dart).
// Nạp SDK ngay khi mở trang: nếu đợi tới lúc bấm nút, trình duyệt có thể không
// còn coi đó là thao tác của người dùng và chặn popup.
const SDK = 'https://www.gstatic.com/firebasejs/11.0.2';
const sdkReady = Promise.all([
  import(`${SDK}/firebase-app.js`),
  import(`${SDK}/firebase-auth.js`),
]);
sdkReady.catch(() => {}); // offline: chỉ báo lỗi khi người dùng bấm đăng nhập

let auth;

window.simpleChineseGoogleSignIn = async (apiKey, authDomain) => {
  try {
    const [{ initializeApp }, authSdk] = await sdkReady;
    auth ??= authSdk.initializeAuth(initializeApp({ apiKey, authDomain }), {
      persistence: authSdk.inMemoryPersistence,
      popupRedirectResolver: authSdk.browserPopupRedirectResolver,
    });
    const provider = new authSdk.GoogleAuthProvider();
    provider.setCustomParameters({ prompt: 'select_account' });
    const result = await authSdk.signInWithPopup(auth, provider);
    const token = authSdk.GoogleAuthProvider.credentialFromResult(result)?.idToken;
    if (!token) throw new Error('Google không trả về ID token');
    return token;
  } catch (e) {
    throw e.code ?? e.message ?? String(e);
  }
};
