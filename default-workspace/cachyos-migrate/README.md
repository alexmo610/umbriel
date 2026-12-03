# CachyOS – obnova programů po reinstalaci

Přenosný balíček, který na nové CachyOS nainstaluje stejné programy, jaké máš teď.

**Stav při vytvoření:** 215 balíčků z repozitářů + 31 z AUR, 0 Flatpaků.
Odškrtnuté balíčky si skript pamatuje, takže aktuální počty se mohou lišit.
(Zdroj: `pacman -Qqen` / `pacman -Qqem` na tvém současném systému.)

---

## Postup ve zkratce

### 1. Na starém systému (teď, před reinstalací)

```bash
cd cachyos-migrate
./generate-lists.sh
```

Vytvoří/obnoví `packages/native.txt`, `packages/aur.txt` a `packages/full-snapshot.txt`.
Projdi si `packages/aur.txt` – AUR balíčky se kompilují ze zdrojáků a občas se přejmenují nebo rozbijí.

### 2. Přenes složku `cachyos-migrate/` na nový systém

Stačí USB flashka, cloud nebo jiný disk. Nic se neinstaluje samo.

### 3. Na novém CachyOS

```bash
cd cachyos-migrate
chmod +x *.sh
./install-packages.sh --dry-run     # nejdřív jen zkouška: co by se instalovalo
./install-packages.sh -y            # ostrá instalace
```

Volitelně i zapnutí služeb (bluetooth, cups, sshd, ufw, libvirtd, duplicati) a stejný desktop:

```bash
./install-packages.sh -y --services
./install-packages.sh -y --desktop      # umbriel + niri + sddm (viz níže)
```

Hotovo. Log najdeš v `install-log-DATUM-ČAS.log`, nenalezené balíčky v `missing-packages.txt`.

---

## Desktop a přihlašovací správce (`--desktop`)

Desktop je oddělený v [packages/desktop.txt](packages/desktop.txt), protože nová CachyOS ho umí
vybrat v instalátoru. Ve výchozím stavu se **neinstaluje**.

```bash
./install-packages.sh --desktop -y
```

Obsahuje: `sddm`, `umbriel`, `niri`, `cachyos-niri-noctalia`, `xwayland-satellite`.
Kosmetika (`cachyos-wallpapers`, `cachyos-settings`, `noctalia-shell`) je tam zakomentovaná – odkomentuj, pokud ji chceš.

Použij `--desktop` jen tehdy, když na novém systému chceš **stejný desktop**. Pokud v instalátoru
zvolíš jiný (KDE, GNOME…), nech přepínač vypnutý, jinak si přineseš i umbriel a sddm navíc.
Volitelné balíčky z `desktop.txt` se do `native.txt` nedostanou, takže se neinstalují omylem.

## Odškrtávání balíčků (`#`)

Co nechceš instalovat, zakomentuj mřížkou přímo v `packages/native.txt` nebo `packages/aur.txt`.
Fungují všechny tyhle zápisy:

```
htop                      ← nainstaluje se
#htop                     ← přeskočí se
# htop                     ← přeskočí se
#htop   # nepotřebuju     ← přeskočí se, poznámka zůstane
```

Pravidla:

- Odškrtnutí **přežije** opakované spuštění `./generate-lists.sh` – seznam se obnoví,
  ale zakomentované balíčky zůstanou zakomentované i s poznámkou.
- Zápis se normalizuje na `#nazev` (mezera po mřížce se zahodí).
- Chceš-li opravdu čistý seznam bez odškrtnutí: `./generate-lists.sh --force`.
- Volné poznámky piš dvěma mřížkami: `## hry`, `## pracovní`. Jedna mřížka + slovo,
  které vypadá jako balíček, by se bralo jako odškrtnutý balíček.
- Odškrtnutý balíček se může stejně objevit jako **závislost** jiného balíčku – to je
  normální, jen nebude označený jako explicitně instalovaný.
- Instalátor počet odškrtnutých ukáže v plánu: `odškrtnuto # : 12 (neinstaluje se)`.

## Volby skriptu `install-packages.sh`

| Volba | Význam |
|---|---|
| `-n`, `--dry-run` | jen zkontroluje dostupnost a vypíše plán, nic nemění |
| `-y`, `--yes` | neptá se na potvrzení |
| `--services` | po instalaci zapne služby ze `services.txt` |
| `--native-only` | přeskočí AUR |
| `--aur-only` | jen AUR |
| `--no-sync` | nepustí `pacman -Sy` před instalací |
| `-h`, `--help` | nápověda |

Skript **nesmí běžet jako root** – sudo si vyžádá sám (AUR helper pod rootem nefunguje).
Pokud na novém systému chybí `yay`, skript ho doinstaluje z repozitáře CachyOS.

## Jak to funguje

1. Ověří sudo a udělá `pacman -Sy`.
2. Každý balíček zařadí do: *už nainstalovaný* / *k instalaci* / *v repozitáři není*.
3. Nainstaluje jedním průchodem `pacman -S --needed`. Když transakce selže, zkusí balíčky po jednom,
   aby jeden konflikt nezablokoval zbytek.
4. AUR řeší přes `yay`/`paru` stejně – hromadně, při chybě po jednom.
5. Vypíše souhrn a skončí s nenulovým kódem, pokud něco selhalo.

Díky `--needed` se balíčky, které nová CachyOS už má, jen přeskočí – žádné přeinstalovávání.

## Co se záměrně neinstaluje

Viz `packages/exclude.txt` (dá se libovolně upravit, pak stačí znovu spustit `./generate-lists.sh`):

- **jádra a firmware** – `linux-cachyos*`, `linux-firmware`, `amd-ucode` (nová instalace si je dá sama)
- **bootloader a boot** – `grub`, `efibootmgr`, `plymouth`, GRUB/Plymouth témata
  (záleží, jestli zvolíš GRUB nebo systemd-boot)
- **grafické ovladače** – `chwd`, `mesa`/`vulkan-radeon`/`opencl-mesa` varianty
  (instaluje `chwd` podle hardwaru)
- **desktop a CachyOS systémové balíčky** – `sddm`, `umbriel`, všechny `cachyos-*` metapackages
  (desktop jde zapnout zvlášť přes `--desktop`, viz výše)

Balíčky jako `base`, `sudo`, `bluez`, `networkmanager` v seznamu zůstaly, ale jsou to no-ops –
`--needed` je přeskočí. Neškodí to a sníží riziko, že něco chybí.

## Co skript neřeší (dodělej ručně)

- **domácí konfigurace** – `~/.config`, `~/.bashrc`, `~/.ssh`, profily prohlížečů, `~/.local/bin`
- **`/etc`** – `fstab`, `pacman.conf`, síť, tiskárny, vlastní systemd unity
- **Flatpak / Snap / pipx / `npm -g`** – teď nemáš žádné Flatpaky; npm má jen `node-gyp`, `nopt`, `npm`, `semver`
  (to jsou závislosti, ne samostatné programy)
- **data aplikací** – Steam knihovna, Ollama modely (`~/.ollama`), virtuální stroje v `libvirt`, databáze
- **Snapper/ Timeshift snapshoty, LUKS klíče, GRUB konfigurace**

Rychlá záloha konfigurace před reinstalací:

```bash
tar -czf ~/zaloha-konfig-$(date +%F).tar.gz \
    ~/.config ~/.local/share/applications ~/.bashrc ~/.zshrc ~/.ssh ~/.gitconfig 2>/dev/null || true
sudo tar -czf ~/zaloha-etc-$(date +%F).tar.gz /etc 2>/dev/null || true
```

## Poznámky

- `packages/full-snapshot.txt` obsahuje všechny explicitně nainstalované balíčky s verzemi –
  užitečné, když budeš něco dohledávat ručně.
- V `native.txt` je i `grub-btrfs-support` – má smysl jen při GRUBu. Pokud zvolíš systemd-boot,
  řádek smaž.
- V AUR seznamu je balíček `metadata` – zkontroluj, jestli ho opravdu chceš (může to být zbytek
  po nějakém experimentu).
- Po instalaci je dobré projít `pacman -Qtdq` (osamocené závislosti) a `sudo paccache -rk2`.
