"""Create synthetic passphrase-era vaults without a retired executable."""

from contextlib import closing
from hashlib import scrypt
import json
import os
from pathlib import Path
import sqlite3
import sys


def seed_vault(directory, passphrase, name, issuer, secret, *, archived=False):
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    database = directory / "accounts.db"
    if database.exists():
        raise FileExistsError(database)
    salt = os.urandom(16)
    key = scrypt(passphrase.encode(), salt=salt, n=2**17, r=8, p=1, dklen=32, maxmem=256 * 1024**2)
    if sys.platform == "win32":
        import win32crypt

        def seal(data, purpose):
            return win32crypt.CryptProtectData(data, "Authenticator CLI", key, None, None, 1)

        version = 2
    else:
        from Crypto.Cipher import AES

        def seal(data, purpose):
            nonce = os.urandom(12)
            cipher = AES.new(key, AES.MODE_GCM, nonce=nonce)
            cipher.update(purpose)
            ciphertext, tag = cipher.encrypt_and_digest(data)
            return nonce + tag + ciphertext

        version = 1
    account = json.dumps({"version": 1, "name": name, "issuer": issuer, "secret": secret.hex(),
                          "algorithm": "sha1", "digits": 6}).encode()
    with closing(sqlite3.connect(database)) as db, db:
        db.execute("CREATE TABLE accounts (id INTEGER PRIMARY KEY AUTOINCREMENT, protected BLOB NOT NULL)")
        db.execute("CREATE TABLE protection (id INTEGER PRIMARY KEY CHECK (id = 1), version INTEGER NOT NULL, "
                   "salt BLOB NOT NULL, verifier BLOB NOT NULL)")
        db.execute("INSERT INTO protection VALUES (1, ?, ?, ?)",
                   (version, salt, seal(b"Authenticator CLI vault", b"vault-check-v1")))
        db.execute("INSERT INTO accounts (id, protected) VALUES (1, ?)", (seal(account, b"account-v1"),))
        if archived:
            db.execute("CREATE TABLE archived_accounts (id INTEGER PRIMARY KEY, protected BLOB NOT NULL)")
            db.execute("INSERT INTO archived_accounts SELECT id, protected FROM accounts WHERE id = 1")
            db.execute("DELETE FROM accounts WHERE id = 1")


if __name__ == "__main__":
    seed_vault(Path(sys.argv[1]), "synthetic test login phrase", "qr@example.invalid", "Fixture",
               b"Synthetic Unix release fixture", archived=True)
