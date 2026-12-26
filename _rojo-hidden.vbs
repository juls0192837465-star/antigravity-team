' Lance Rojo en arriere-plan, SANS fenetre visible.
' Utilise par DEMARRER-ROJO.bat
Set args = WScript.Arguments
exe = args(0)
Set sh = CreateObject("WScript.Shell")
sh.CurrentDirectory = args(1)
' window style 0 = fenetre cachee, False = ne pas attendre la fin
sh.Run """" & exe & """ serve", 0, False
