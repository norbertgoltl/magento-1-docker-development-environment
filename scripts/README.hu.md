# Scripts Könyvtár

Ez a könyvtár tartalmazza a Magento 1 Docker fejlesztői környezet összes szkriptjét, kategóriák szerint rendezve.

## Kategóriák

### Environment (`scripts/environment/`)
Környezet menedzsment szkriptek a Docker konténerek kezelésére.

- **`start.sh`** - Docker környezet indítása
- **`stop.sh`** - Docker környezet leállítása
- **`switch.sh`** - Projekt váltás közötti munkamenetekben

### Project (`scripts/project/`)
Projekt specifikus menedzsment.

- **`create-config.sh`** - Új projekt konfiguráció létrehozása

### Database (`scripts/database/`)
Adatbázis menedzsment és biztonsági mentés.

- **`backup.sh`** - Adatbázis biztonsági mentés készítése
- **`import.sh`** - Adatbázis importálása SQL fájlból
- **`restore.sh`** - Adatbázis visszaállítása backup fájlból

### Install (`scripts/install/`)
Telepítési és inicializációs szkriptek.

- **`create-admin-user.sql`** - Admin felhasználó létrehozása Magento-ban

### Utils (`scripts/utils/`)
Közös segédfüggvények és eszközök.

- **`common.sh`** - Megosztott függvények a többi szkript számára

### Maintenance (`scripts/maintenance/`)
Karbantartási szkriptek (jövőbeli bővítésekhez).

## Használat

### Wrapper szkriptek (root szinten)
A meglévő parancsok továbbra is működnek a gyökérkönyvtárból:

```bash
./start-dev.sh           # Meghívja: scripts/environment/start.sh
./stop-dev.sh            # Meghívja: scripts/environment/stop.sh
./switch-dev.sh          # Meghívja: scripts/environment/switch.sh
./backup-db.sh           # Meghívja: scripts/database/backup.sh
./import-db.sh           # Meghívja: scripts/database/import.sh
./restore-db.sh          # Meghívja: scripts/database/restore.sh
./create-project-config.sh # Meghívja: scripts/project/create-config.sh
```

### Közvetlen hívás
Közvetlenül is meghívhatók a szkriptek:

```bash
./scripts/environment/start.sh
./scripts/database/backup.sh
./scripts/project/create-config.sh
```

## Közös Függvények

A `scripts/utils/common.sh` fájl tartalmazza a közösen használt függvényeket:

- **Színes kimenet**: `print_status()`, `print_success()`, `print_warning()`, `print_error()`
- **Docker ellenőrzés**: `check_docker()`, `check_docker_compose()`
- **Konfiguráció betöltése**: `load_env_config()`, `validate_source_path()`
- **Segédfüggvények**: `show_container_status()`, `show_urls()`, `backup_file()`

### Közös függvények használata

```bash
#!/bin/bash
# Saját szkript elejére
source "$(dirname "$0")/../utils/common.sh"

print_status "Ez egy információs üzenet"
print_success "A művelet sikeres volt"
print_warning "Figyelmeztetés"
print_error "Hiba történt"

check_docker
show_container_status
```

## Fejlesztési Irányelvek

1. **Új szkriptek** megfelelő kategóriába helyezése
2. **Közös függvények** használata a `common.sh`-ből
3. **Hibakezelés** színes kimenettel
4. **Dokumentáció** frissítése új szkripteknél
5. **Wrapper szkript** létrehozása root szinten, ha szükséges

## Szkript Kategóriák Részletesen

### Environment Szkriptek
Ezek a szkriptek kezelik a Docker környezet életciklusát:
- **Start**: Konténerek inicializálása, függőségek ellenőrzése, státusz megjelenítése
- **Stop**: Konténerek elegáns leállítása
- **Switch**: Projekt kontextus váltása indítás nélkül

### Project Szkriptek
Projekt konfiguráció és menedzsment:
- **Create config**: Új projekt konfigurációk beállítása

### Database Szkriptek
Adatbázis műveletek:
- **Backup**: Időbélyeggel ellátott adatbázis mentések készítése
- **Import**: SQL fájlok importálása az adatbázisba
- **Restore**: Visszaállítás mentés archívumokból

### Install Szkriptek
Egyszeri beállítás és inicializáció:
- **Admin user**: Magento admin felhasználói fiókok létrehozása

```bash
docker compose exec -T mysql mysql -u magento -pmagento magento < scripts/install/create-admin-user.sql
```

Alapértelmezett hitelesítő adatok: `admin` / `password1234`

### Utility Szkriptek
Megosztott funkcionalitás:
- **Common functions**: Centralizált segédfüggvények

### Maintenance Szkriptek
Jövőbeli karbantartási és takarítási műveletek.

## Best Practices

1. **Közös függvények használata** a konzisztens kimenet és hibakezelés érdekében
2. **Függőségek ellenőrzése** a műveletek végrehajtása előtt
3. **Világos visszajelzés** adása a felhasználónak a műveletekről
4. **Graceful hibakezelés** informatív üzenetekkel
5. **Új szkriptek dokumentálása** használati példákkal
6. **Szkriptek tesztelése** mielőtt élesbe kerülnének

## Fájl Elnevezési Konvenciók

- Kisbetűk kötőjellel: `backup-database.sh`
- A nevek legyenek leíróak, de tömörek
- Akció-objektum minta: `create-config.sh`, `backup-db.sh`
- Kapcsolódó szkriptek megfelelő könyvtárakba helyezése

## Hibakezelés

Minden szkriptnek:
- Használja a `set -e` opciót hibák esetén történő kilépéshez
- Ellenőrizze a szükséges függőségeket
- Tájékoztató hibaüzeneteket adjon
- Színes kimenetet használjon a különböző üzenet típusokhoz
- Validálja a bemeneti paramétereket

## Biztonsági Megfontolások

- Validálja az összes bemeneti paramétert
- Abszolút útvonalakat használjon, ahol lehetséges
- Ellenőrizze a fájl jogosultságokat
- Kezelje a szenzitív adatokat megfelelően
- Kerülje a hitelesítő adatok kódolását