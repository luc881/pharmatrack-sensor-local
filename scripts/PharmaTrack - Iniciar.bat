@echo off
title PharmaTrack Launcher

powershell -ExecutionPolicy Bypass -File "%USERPROFILE%\OneDrive\Desktop\pharmatrack-hotspot.ps1"

start "PharmaTrack Backend" powershell -NoExit -ExecutionPolicy Bypass -File "%USERPROFILE%\OneDrive\Desktop\pharmatrack-backend.ps1"

timeout /t 5 /nobreak > nul

start "PharmaTrack Frontend" powershell -NoExit -ExecutionPolicy Bypass -File "%USERPROFILE%\OneDrive\Desktop\pharmatrack-frontend.ps1"

timeout /t 5 /nobreak > nul

start "" "http://localhost:3030"
