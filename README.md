# Antigravity Team - jeu Roblox (equipe de 3)

Ce dossier = 1 seul depot GitHub qui contient TOUT :

- `extension/`  : le plugin Antigravity (chat equipe + contexte IA)
- `src/`        : le JEU Roblox (fichiers), relie a Roblox Studio via Rojo
- `team/`       : le journal de l'equipe
- `tools/rojo.exe` : Rojo deja inclus (rien a installer)
- `AGENTS.md`   : ce que l'IA lit pour connaitre l'etat du projet

---

## 1) Installer (tes potes) - UNE SEULE commande

PowerShell :

```powershell
$d = [Environment]::GetFolderPath('Desktop'); git clone https://github.com/juls0192837465-star/antigravity-team.git "$d\antigravity-team"; & "$d\antigravity-team\INSTALLER.bat"
```

Ensuite :
1. Redemarre **Antigravity**.
2. Dans Antigravity : **Ouvrir le dossier** `antigravity-team`.

---

## 2) Au quotidien (2 choses)

- **`SYNC.bat`** : recupere le travail des autres ET envoie le tien.
- **Voir ce que les autres ont fait** : ouvre `team\CONTEXT.md`.

## 3) Voir le jeu dans Roblox Studio

1. Double-clic sur **`DEMARRER-ROJO.bat`** (Rojo tourne en arriere-plan, aucune fenetre).
2. Ouvre Roblox Studio, ouvre ton jeu.
3. Onglet **Plugins** -> **Rojo** -> **Connect**.
4. Les fichiers `src/` et Studio sont maintenant relies.
Pour arreter Rojo : double-clic sur **`ARRETER-ROJO.bat`**.

## 4) Toi (mettre a jour le depot)

- Double-clic sur **`PUSH.bat`** (la 1re fois, colle le lien du depot).

---

## A savoir
On ne partage **pas** ton compte Google IA (interdit par Google). On partage le code + le journal.
