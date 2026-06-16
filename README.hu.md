# Magento 1 Docker Development Environment

Egy professzionális Docker alapú fejlesztői környezet Magento 1 projektekhez, amely lehetővé teszi a gyors beállítást, a konzisztens fejlesztői élményt és a projekt izolációt.

## Jellemzők

- **Docker alapú**: Teljesen konténerizált környezet PHP-Apache és MySQL szolgáltatásokkal
- **Magento 1 optimalizált**: PHP 7.4, mcrypt kiterjesztés, és testreszabott konfigurációk
- **Több projekt támogatás**: Könnyű váltás különböző Magento projektek között
- **Git worktree kompatibilis**: Támogatja a szimbolikus linkeket és a worktree-öket
- **Automatizált szkriptek**: Adatbázis mentés, importálás és projekt kezelés
- **Health check**: Automatikus egészségellenőrzés a konténerek számára

## Előfeltételek

- Docker
- Docker Compose
- Bash (Linux/macOS/WSL)

## Gyors Kezdés

### 1. Környezet Indítása

```bash
# Alapértelmezett src mappával
./start-dev.sh

# Egyedi forrás mappával
./start-dev.sh /path/to/your/magento/project
```

### 2. Elérhető URL-ek

- **Magento**: http://localhost
- **MySQL**: localhost:3306

### 3. Környezet Leállítása

```bash
./stop-dev.sh
```

## Projekt Menedzsment

### Projekt Váltás

```bash
# Lista elérhető projektekhez
./switch-dev.sh -p

# Váltás másik projektre
./switch-dev.sh /path/to/another/project
```

### Új Projekt Hozzáadása

```bash
./create-project-config.sh /path/to/new/magento/project
```

## Adatbázis Kezelés

### Biztonsági Mentés

```bash
./backup-db.sh
```

### Importálás

```bash
./import-db.sh path/to/backup.sql
```

### Visszaállítás

```bash
./restore-db.sh backup_file.tar.gz
```

### Admin Felhasználó Létrehozása

```bash
docker compose exec -T mysql mysql -u magento -pmagento magento < scripts/install/create-admin-user.sql
```

Ez a parancs létrehoz egy admin felhasználót a következő hitelesítő adatokkal:
- **Felhasználónév**: `admin`
- **Jelszó**: `password1234`

> **Megjegyzés:** Cserélje ki a `magento` adatbázisnevet és felhasználót a `.env` fájlban található projekt-specifikus értékekre (pl. `magento_iceklima`).

## Docker Architektúra

### Szolgáltatások

#### PHP-Apache Konténer
- **Alapkép**: `php:7.4-apache`
- **Port**: 80 (HTTP)
- **PHP kiterjesztések**: gd, pdo_mysql, mysqli, soap, xsl, zip, bcmath, intl, opcache, mcrypt
- **Memory limit**: 512M
- **Max execution time**: 18000 másodperc

#### MySQL Konténer
- **Alapkép**: `mysql:8.0`
- **Port**: 3306
- **Karakterkódolás**: UTF-8MB4
- **Autentikáció**: mysql_native_password

### Volume-ok

- **mysql_data**: Persistent adatbázis tárolás
- **Source code**: Bind mount a Magento kódhoz

## Konfiguráció

### Environment Változók

A `.env` fájlban konfigurálható:

```bash
COMPOSE_PROJECT_NAME=magento-local
SOURCE_PATH=./src
MYSQL_ROOT_PASSWORD=magento
MYSQL_DATABASE=magento
MYSQL_USER=magento
MYSQL_PASSWORD=magento
```

### PHP Beállítások

A `.docker/php/php.ini` fájlban testreszabható:

- Memory limit: 512M
- Max execution time: 18000s
- Upload max filesize: 10M
- OPCache: letiltva (Magento 1 kompatibilitás)

## Hasznos Parancsok

### Docker Műveletek

```bash
# Konténerek státusza
docker compose ps

# Logok megtekintése
docker compose logs -f

# Konténerek újraindítása
docker compose restart

# Teljes környezet leállítása és törlése
docker compose down -v
```

### Közvetlen Szkript Használat

A szkripteket közvetlenül is meghívhatja a scripts könyvtárból:

```bash
# Környezet indítása (közvetlen hívás)
./scripts/environment/start.sh

# Adatbázis mentés (közvetlen hívás)
./scripts/database/backup.sh

# Összes elérhető szkript listázása
find scripts/ -name "*.sh" -type f
```

### Debuggolás

```bash
# PHP konténer belépése
docker compose exec php-apache bash

# MySQL konténer belépése
docker compose exec mysql mysql -u magento -p

# Szkript dokumentáció megtekintése
cat scripts/README.md
```

## Projekt Struktúra

```
magento-1-docker-development-environment/
├── docker-compose.yml          # Docker Compose konfiguráció
├── .env                        # Environment változók
├── .docker/
│   └── php/
│       ├── Dockerfile          # PHP konténer build
│       └── php.ini            # PHP konfiguráció
├── scripts/                   # Rendezett szkript könyvtár
│   ├── environment/           # Környezet menedzsment
│   │   ├── start.sh          # Docker környezet indítása
│   │   ├── stop.sh           # Docker környezet leállítása
│   │   └── switch.sh         # Projektek közötti váltás
│   ├── project/              # Projekt menedzsment
│   │   └── create-config.sh  # Projekt konfiguráció létrehozása
│   ├── database/             # Adatbázis menedzsment
│   │   ├── backup.sh         # Adatbázis biztonsági mentés
│   │   ├── import.sh         # Adatbázis importálás
│   │   └── restore.sh        # Adatbázis visszaállítás
│   ├── install/              # Telepítési szkriptek
│   │   └── create-admin-user.sql
│   ├── utils/                # Közös segédfüggvények
│   │   └── common.sh         # Megosztott függvények
│   └── maintenance/          # Karbantartási szkriptek
├── project-configs/           # Projekt specifikus konfigurációk
├── start-dev.sh               # Wrapper a scripts/environment/start.shhez
├── stop-dev.sh                # Wrapper a scripts/environment/stop.shhoz
├── switch-dev.sh              # Wrapper a scripts/environment/switch.shhez
├── create-project-config.sh   # Wrapper a scripts/project/create-config.shhez
├── backup-db.sh               # Wrapper a scripts/database/backup.shhez
├── import-db.sh               # Wrapper a scripts/database/import.shhez
└── restore-db.sh              # Wrapper a scripts/database/restore.shhez
```

## Hibaelhárítás

### Gyakori Problémák

**Port 80 már foglalt:**
```bash
# Módosítsa a docker-compose.yml-ben a portot
ports:
  - "8080:80"  # 8080-as port használata
```

**Docker nem fut:**
```bash
# Docker indítása
sudo systemctl start docker  # Linux
# vagy indítsa el a Docker Desktop alkalmazást
```

**Engedély hiba:**
```bash
# Szkriptek futtathatósága
chmod +x *.sh
```

### Logok Ellenőrzése

```bash
# PHP konténer logok
docker compose logs php-apache

# MySQL konténer logok
docker compose logs mysql

# Minden konténer logja
docker compose logs
```

## Contributing

1. Fork-olja a repository-t
2. Hozzon létre egy feature branch-et (`git checkout -b feature/AmazingFeature`)
3. Commit-olja a változtatásait (`git commit -m 'Add some AmazingFeature'`)
4. Push-olja a branch-et (`git push origin feature/AmazingFeature`)
5. Nyisson egy Pull Request-et

## Licenc

Ez a projekt MIT licenc alatt érhető el.

## Támogatás

Ha problémába ütközik vagy kérdése van, kérjük nyisson egy issue-t a GitHub repository-ban.