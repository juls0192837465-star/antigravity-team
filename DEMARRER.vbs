' DEMARRER.vbs
' Double-clic : lance le plugin Rojo (cache) + Antigravity.
' Quand tu FERMES Antigravity, Rojo se ferme tout seul.
Option Explicit

Dim sh, fso, base, ag, wmi, col, started, guard
Set sh  = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
base = fso.GetParentFolderName(WScript.ScriptFullName)
sh.CurrentDirectory = base

' 1) Rojo en arriere-plan, sans aucune fenetre
If fso.FileExists(base & "\tools\rojo.exe") Then
  sh.Run """" & base & "\tools\rojo.exe"" serve", 0, False
End If

' 2) Ou est Antigravity
Dim la
la = sh.ExpandEnvironmentStrings("%LOCALAPPDATA%")
ag = la & "\Programs\antigravity\Antigravity.exe"
If Not fso.FileExists(ag) Then ag = la & "\Programs\Antigravity\Antigravity.exe"
If Not fso.FileExists(ag) Then ag = sh.ExpandEnvironmentStrings("%ProgramFiles%") & "\Antigravity\Antigravity.exe"
If Not fso.FileExists(ag) Then
  ' introuvable : on ne touche pas a Rojo
  WScript.Quit
End If

' 3) Lancer Antigravity
sh.Run """" & ag & """", 1, False

' 4) Attendre qu'il demarre (max ~30s)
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

' 5) Attendre la fermeture d'Antigravity, puis tout fermer
If started Then
  Do
    WScript.Sleep 2000
    Set col = wmi.ExecQuery("SELECT * FROM Win32_Process WHERE Name='Antigravity.exe'")
  Loop While col.Count > 0
  ' 6) Antigravity ferme -> on ferme Rojo
  sh.Run "taskkill /IM rojo.exe /F", 0, True
End If
