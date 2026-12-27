# Antigravity Team - jeu Roblox (equipe de 3)

Ce dossier = 1 seul depot GitHub qui contient TOUT :

- `extension/`  : le plugin Antigravity (chat equipe + contexte IA)
- `src/`        : le JEU Roblox (fichiers), relie a Roblox Studio via Rojo
- `team/`       : le journal de l'equipe
- `tools/rojo.exe` : Rojo deja inclus (rien a installer)
- `AGENTS.md`   : ce que l'IA lit pour connaitre l'etat du projet

---

## 1) Tes potes - RIEN a installer (juste Antigravity)

1. Va sur **https://github.com/juls0192837465-star/antigravity-team**
2. Bouton vert **Code** -> **Download ZIP**.
3. Clic droit sur le ZIP telecharge -> **Extraire tout...** (mets-le sur le Bureau).
4. Dans le dossier extrait : double-clic sur **`INSTALLER.bat`**.
   Il installe Git tout seul (si besoin) + les plugins.
5. Redemarre **Antigravity** -> **Ouvrir le dossier** -> ce dossier.

C'est tout, rien d'autre a installer.

> Alternative (si Git est deja present) :
> `$d = [Environment]::GetFolderPath('Desktop'); git clone https://github.com/juls0192837465-star/antigravity-team.git "$d\antigravity-team"; & "$d\antigravity-team\INSTALLER.bat"`

---

## 2) Au quotidien

- **Pour bosser : double-clic sur `DEMARRER.vbs`.**
  - Il **recupere** le travail des autres a l'ouverture, et l'**envoie** quand tu fermes Antigravity.
- **Voir ce que les autres ont fait** : ouvre `team\CONTEXT.md`.
- (`SYNC.bat` : seulement pour forcer un envoi/recu a la main si besoin.)

## 3) Pour bosser - double-clic sur `DEMARRER.vbs`

- Ca ouvre **Antigravity** et lance Rojo en arriere-plan (aucune fenetre).
- Quand tu **fermes Antigravity**, Rojo se ferme tout seul.

### Voir le jeu dans Roblox Studio
1. Ouvre **Roblox Studio** et ton jeu.
2. Onglet **Plugins** -> **Rojo** -> **Connect**.
3. Les fichiers `src/` et Studio sont relies.

(Besoin de Rojo sans Antigravity ? `DEMARRER-ROJO.bat` / `ARRETER-ROJO.bat`.)

## 4) Toi (mettre a jour le depot)

- Double-clic sur **`PUSH.bat`** (la 1re fois, colle le lien du depot).

---

## A savoir
On ne partage **pas** ton compte Google IA (interdit par Google). On partage le code + le journal.
