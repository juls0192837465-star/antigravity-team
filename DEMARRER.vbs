' DEMARRER.vbs
' Double-clic : RECUPERE le travail des autres, ouvre Antigravity + Rojo.
' Quand tu FERMES Antigravity : ENVOIE ton travail + ferme Rojo.  (tout est cache)
Option Explicit

Dim sh, fso, base, ag, wmi, col, started, guard, gitExe, p1, p2, p3, la
Set sh  = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
base = fso.GetParentFolderName(WScript.ScriptFullName)
sh.CurrentDirectory = base

' --- Ou est git ? (installe par INSTALLER.bat) ---
p1 = sh.ExpandEnvironmentStrings("%ProgramFiles%") & "\Git\cmd\git.exe"
p2 = sh.ExpandEnvironmentStrings("%ProgramFiles(x86)%") & "\Git\cmd\git.exe"
p3 = sh.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\Programs\Git\cmd\git.exe"
gitExe = "git"
If fso.FileExists(p1) Then gitExe = p1
If fso.FileExists(p2) Then gitExe = p2
If fso.FileExists(p3) Then gitExe = p3

' --- 1) Rojo en arriere-plan, sans fenetre ---
If fso.FileExists(base & "\tools\rojo.exe") Then
  sh.Run """" & base & "\tools\rojo.exe"" serve", 0, False
End If

' --- 2) RECUPERE le travail des autres (avant d'ouvrir Antigravity) ---
RunGit "pull --rebase --autostash"

' --- 3) Lancer Antigravity ---
la = sh.ExpandEnvironmentStrings("%LOCALAPPDATA%")
ag = la & "\Programs\antigravity\Antigravity.exe"
If Not fso.FileExists(ag) Then ag = la & "\Programs\Antigravity\Antigravity.exe"
If Not fso.FileExists(ag) Then ag = sh.ExpandEnvironmentStrings("%ProgramFiles%") & "\Antigravity\Antigravity.exe"
If Not fso.FileExists(ag) Then
  WScript.Quit
End If
sh.Run """" & ag & """", 1, False

' --- 4) Attendre qu'Antigravity demarre (max ~30s) ---
Set wmi = GetObject("winmgmts:\\.\root\cimv2")
started = False
guard = 0
Do
  WScript.Sleep 1000
  guard = guard + 1
  Set col = wmi.ExecQuery("SELECT * FROM Win32_Process WHERE Name='Antigravity.exe'")
  If col.Count > 0 Then started = True
  If started Or guard >= 30 Then Exit Do
Loop

' --- 5) Attendre la fermeture d'Antigravity ---
If started Then
  Do
    WScript.Sleep 2000
    Set col = wmi.ExecQuery("SELECT * FROM Win32_Process WHERE Name='Antigravity.exe'")
  Loop While col.Count > 0

  ' --- 6) ENVOIE ton travail aux autres ---
  RunGit "add -A"
  RunGit "-c core.editor=true commit -m ""sync equipe"""
  RunGit "push"

  ' --- 7) Tout fermer : Rojo ---
  sh.Run "taskkill /IM rojo.exe /F", 0, True
End If

' Lance git en cache et attend la fin (ne plante jamais le lanceur)
Sub RunGit(args)
  If Not fso.FolderExists(base & "\.git") Then Exit Sub
  On Error Resume Next
  sh.Run """" & gitExe & """ " & args, 0, True
End Sub
