cd C:\Users\luc88\dev\pharmatrack-api
$env:DATABASE_URL = "postgresql://postgres:postgres@localhost/pharmatrack"
$env:PYTHONUTF8 = "1"
Write-Host "Backend iniciando en http://localhost:8000" -ForegroundColor Green
poetry run uvicorn pharmatrack.main:app --reload --host 0.0.0.0
