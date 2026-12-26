# Antigravity Team

Plugin Antigravity pour coder a 3 sur le meme jeu Roblox (3 PC differents).

---

## LA COMMANDE (tes potes) - une seule ligne

Ouvre **PowerShell** et colle (remplace `TON_PSEUDO`) :

```powershell
git clone https://github.com/TON_PSEUDO/antigravity-team.git "$env:TEMP\agt"; & "$env:TEMP\agt\INSTALLER.bat"
```

C'est tout. Ca telecharge et installe le plugin.

> Pas de Git installe ? Installe "Git for Windows" (https://git-scm.com/download/win) puis relance.
> Alternative sans Git :
> ```powershell
> iwr https://github.com/TON_PSEUDO/antigravity-team/archive/refs/heads/main.zip -OutFile "$env:TEMP\agt.zip"; Expand-Archive "$env:TEMP\agt.zip" "$env:TEMP\agt" -Force; & "$env:TEMP\agt\antigravity-team-main\INSTALLER.bat"
> ```

---

## Toi (le chef du plugin)

1. Cree un depot **vide** sur github.com, nomme-le `antigravity-team`.
2. Double-clic sur **`PUSH.bat`** et colle le lien du depot la 1re fois.
3. Apres chaque modif : re-double-clic sur **`PUSH.bat`**. (les potes font juste re-clone)

---

## Au quotidien (dans le dossier du JEU)

- **`PUBLIER.bat`** : "j'ai fini un truc" -> tu tapes quoi, il partage et envoie sur GitHub.
- **`SYNC.bat`** : recupere le travail des autres + envoie le tien.

Dans Antigravity : panneau **Equipe** (icone a gauche) -> boutons **Publier** / **Synchroniser** / **Contexte IA**.

---

## Ce que ca fait

- Partager le code du jeu (GitHub).
- Journal d'equipe (qui a fait quoi).
- L'IA de chacun lit `AGENTS.md` + `team/` -> elle "sait" ce que les autres ont fait.

## A savoir

On ne partage **pas** ton compte Google IA (interdit par Google). On partage le code + les notes.

---

## Dossier

```
AntigravityTeam\
  INSTALLER.bat   <- installe le plugin (appele par la commande)
  PUSH.bat        <- toi : envoyer le plugin sur GitHub
  extension\      <- le plugin
  kit\            <- fichiers a copier dans le projet Roblox
```
