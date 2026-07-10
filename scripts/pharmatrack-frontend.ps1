cd C:\Users\luc88\dev\pharmatrack-frontend
Write-Host "Instalando dependencias del frontend..." -ForegroundColor Yellow
corepack yarn install
Write-Host "Frontend iniciando en http://localhost:3030" -ForegroundColor Cyan
corepack yarn dev
