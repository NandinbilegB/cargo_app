# Карго апп

Гадаадаас ирэх ачааг бүртгэж, явцыг нь хянах Flutter апп. Хэрэглэгч ачаагаа бүртгүүлж хянана, админ бүх ачааг жинлэж, төлөвийг урагшлуулна.

## Оюутны код ба тариф

- Оюутны код: 22b1num6566
- 1 кг-ийн тариф: 2500 + 100 × 6 = **3100₮**
- Доод үнэ: 3000₮

## Ажиллуулах

Firebase-ийг нэг удаа тохируулна (төсөл: `cargo-app-bb5c9`):

1. Console → Authentication → Sign-in method → **Email/Password** идэвхжүүлнэ.
2. Console → Firestore Database үүсгэнэ.
3. Rules байрлуулна: `firebase deploy --only firestore:rules --project cargo-app-bb5c9` (эсвэл `firestore.rules`-ийг Console → Rules дээр хуулж Publish).
4. Доорх «Туршилтын админ»-ыг үүсгэнэ.

```bash
flutter pub get
flutter emulators --launch Pixel_8
flutter run
```

## Шалгах

```bash
flutter analyze
flutter test
```

## Туршилтын админ

- Утас: `99999999`
- Нууц үг: `admin123`

Нэг удаа Console-оос үүсгэнэ (rules нь аппаас админ үүсгэхийг хориглодог):

1. Authentication → Add user: `99999999@cargo.app`, нууц үг `admin123`. UID-г хуулна.
2. Firestore → `users` collection → Document ID = тэр UID. Талбарууд (бүгд string): `name` = `Админ`, `phone` = `99999999`, `role` = `admin`.

Утсыг апп дотроо `<утас>@cargo.app` хэлбэрээр Firebase Auth-д бүртгэнэ.

## Бүртгэл: өдөр бүр нэмсэн зүйл

### 1-р өдөр: дүрэм, схем, тасалбарын загвар
- Нэмсэн: үнэ бодох дүрэм, төлөвийн дараалал, validator, SQLite схем, тасалбар загвар, unit болон widget тест.
- Би өөрөө хийсэн: Flutter төсөл үүсгэж, эмулятор тохируулсан. Оюутны кодын дагуу тарифыг тохируулсан.

### 2-р өдөр: бүртгэл, нэвтрэлт, роль, router
- Нэмсэн: бүртгэл, нууц үгийн salt + hash, бэлэн админ, нэвтэрсэн төлөв хадгалах, router redirect.
- Би өөрөө хийсэн: сангуудыг нэмж, `repo.dart`-ын төрлийн алдааг Claude-ийн засвараар зассан. Бүртгэл, нэвтрэлтийг туршсан.

### 3-р өдөр: хэрэглэгчийн ачаа
- Нэмсэн: ачаа нэмэх, засах, устгах, жагсаалт, дэлгэрэнгүй, төлөвийн түүх, төлөх дүн.
- Би өөрөө хийсэн: кодыг төсөлд нэгтгэж, эмулятор дээр туршсан.

### 4-р өдөр: админ
- Нэмсэн: бүх ачааны жагсаалт, хайлт, шүүлт, төлөв бүрийн тоо, жин бүртгэх, үнэ автоматаар бодох, төлөв урагшлуулах.
- Би өөрөө хийсэн: админы урсгалыг туршиж, `analyze`-ийн зөвлөмжийг зассан.

### Firebase шилжилт
- Нэмсэн: Firebase Auth, Firestore, Security Rules, SQLite офлайн кэш.
- AI: Claude код болон rules-ийг бичсэн.

## Дэлгэцийн зураг

| Тасалбар (жишээ өгөгдөл) | Бүртгүүлэх | Нэвтрэх |
|---|---|---|
| <img src="docs/tasalbar1.png" width="220"> | <img src="docs/burtguuleh.png" width="220"> | <img src="docs/nevtreh.png" width="220"> |

| Жагсаалт | Дэлгэрэнгүй | Устгах |
|---|---|---|
| <img src="docs/jagsaalt.png" width="220"> | <img src="docs/delgerengui.png" width="220"> | <img src="docs/ustgah.png" width="220"> |

| Админ | Жин бүртгэх | Түүх |
|---|---|---|
| <img src="docs/admin.png" width="220"> | <img src="docs/jin.png" width="220"> | <img src="docs/tuuh.png" width="220"> |

## Хавтасны бүтэц

- `lib/domain`: дүрэм, validator
- `lib/data`: Firestore + SQLite кэш
- `lib/session.dart`: нэвтрэлтийн төлөв
- `lib/ui`: дэлгэцүүд
- `test`: тест
- `docs`: дэлгэцийн зураг

## Нэмэлт сан

- `firebase_core`, `firebase_auth`: нэвтрэлт. Нууц үгийг Firebase Auth hash хийж хадгална, апп хадгалахгүй.
- `cloud_firestore`: үндсэн өгөгдөл, Security Rules
- `sqflite`, `path`: офлайн кэш
- `material_ui`: Material виджетүүд

## AI хэрэглэсэн байдал

Claude кодын эх хувилбар (дүрэм, өгөгдөл, дэлгэц, тест, Firebase, rules) болон README-ийн загварыг бичсэн. Эмулятор, build, analyze-ийн алдааг засахад мөн тусалсан.

## Хийж амжаагүй

- Офлайн үед зөвхөн уншина; нэмэх, засах, төлөв солиход интернэт хэрэгтэй.
- Security Rules-ийн автомат тест байхгүй.
