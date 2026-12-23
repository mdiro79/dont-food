Unicode True
Name "Dont Food 0.1.5"
OutFile "${OUTPUT}"
InstallDir "$LOCALAPPDATA\Programs\Dont Food"
RequestExecutionLevel user
SetCompressor lzma
Page directory
Page instfiles
UninstPage uninstConfirm
UninstPage instfiles

Section
  SetShellVarContext current
  SetOutPath "$INSTDIR"
  File /r "${PACKAGE}/*"
  CreateShortcut "$SMPROGRAMS\Dont Food.lnk" "$INSTDIR\DontFood.exe"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontFood" "DisplayName" "Dont Food"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontFood" "DisplayVersion" "0.1.5"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontFood" "UninstallString" '"$INSTDIR\Uninstall.exe"'
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  Delete "$SMPROGRAMS\Dont Food.lnk"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\DontFood"
  Delete "$INSTDIR\DontFood.exe"
  Delete "$INSTDIR\version.txt"
  Delete "$INSTDIR\README.txt"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir /r "$INSTDIR\game\${REVISION}"
  RMDir "$INSTDIR\game"
  Delete "$INSTDIR\tools\Godot.exe"
  Delete "$INSTDIR\tools\godot-license.txt"
  Delete "$INSTDIR\tools\godot-copyright.txt"
  Delete "$INSTDIR\tools\font-license.txt"
  RMDir "$INSTDIR\tools"
  RMDir "$INSTDIR"
SectionEnd
