// Cấu hình Firebase cho trang admin.
// Lấy ở Firebase Console → Project settings → General → Your apps → Web app → SDK setup (Config).
// Các giá trị này KHÔNG phải bí mật: quyền ghi do firestore.rules quyết định.
export const firebaseConfig = {
  apiKey: 'AIzaSyDPDdqzHBOFKjPXR98wkkJvsTo9-x80fDQ',
  authDomain: 'simple-chinese-2d5e.firebaseapp.com',
  projectId: 'simple-chinese-2d5e',
};

// Mở trang với ?emulator=1 để dùng Firestore/Auth emulator trên máy
// (firebase emulators:start). Khi đó project id dưới đây được dùng.
export const emulatorProjectId = 'demo-simple-chinese';
