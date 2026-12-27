/// SQLite хүснэгтүүд. Нууц үгийг зөвхөн salt + hash хэлбэрээр хадгална.
const schema = [
  '''CREATE TABLE users(
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    phone TEXT NOT NULL UNIQUE,
    role TEXT NOT NULL CHECK(role IN ('user','admin')),
    salt TEXT NOT NULL,
    hash TEXT NOT NULL)''',
  '''CREATE TABLE parcels(
    id TEXT PRIMARY KEY,
    owner_id TEXT NOT NULL REFERENCES users(id),
    track TEXT NOT NULL UNIQUE,
    description TEXT NOT NULL,
    status TEXT NOT NULL,
    weight_kg REAL,
    price INTEGER)''',
  '''CREATE TABLE status_events(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    parcel_id TEXT NOT NULL REFERENCES parcels(id) ON DELETE CASCADE,
    status TEXT NOT NULL,
    created_at TEXT NOT NULL)''',
];
