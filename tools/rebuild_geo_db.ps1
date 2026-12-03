# Reconstruit geo.db (dissolution des regions/contour depuis le maillage depuis le Lot 167,
# pays de l Union a trois echelles Natural Earth depuis le Lot 172), puis commite le binaire.
# Premier lot 172 : build_db.py telecharge les GeoJSON de Natural Earth dans le dossier
# temporaire et construit tools/maps/union-countries-ne.b64, les gravures suivantes le reutilisent.
# Usage : powershell -ExecutionPolicy Bypass -File tools\rebuild_geo_db.ps1
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")

Write-Host "== 1/4 git pull" -ForegroundColor Cyan
git pull

Write-Host "== 2/4 suppression de l'ancien geo.db" -ForegroundColor Cyan
if (Test-Path "assets\db\geo.db") { Remove-Item "assets\db\geo.db" -Force }
if (Test-Path "assets\db\geo.db") { throw "geo.db non supprime" }

Write-Host "== 3/4 python tools\build_db.py" -ForegroundColor Cyan
python tools\build_db.py
if ($LASTEXITCODE -ne 0) { throw "build_db.py a echoue" }

# Verification : la couche voisins doit exister, les couches transports doivent rester
Write-Host "== 4/4 verification" -ForegroundColor Cyan
python -c "import sqlite3; db = sqlite3.connect(r'assets\db\geo.db'); v = db.execute('SELECT COUNT(*) FROM features WHERE map=? AND layer=?', ('france','voisins')).fetchone()[0]; t = db.execute('SELECT COUNT(*) FROM features WHERE map=? AND layer=?', ('france','paris')).fetchone()[0]; r = db.execute('SELECT COUNT(*) FROM features WHERE map=? AND layer=?', ('france','regions')).fetchone()[0]; c = db.execute('SELECT COUNT(*) FROM features WHERE map=? AND layer=?', ('france','contour')).fetchone()[0]; d = db.execute('SELECT COUNT(*) FROM features WHERE map=? AND layer=?', ('france','departements')).fetchone()[0]; u = db.execute('SELECT COUNT(*) FROM features WHERE map=? AND layer LIKE ?', ('union','membres-10m')).fetchone()[0]; print('voisins:', v, 'paris:', t, 'regions:', r, 'contour:', c, 'departements:', d, 'union membres-10m:', u); db.close(); exit(0 if v > 0 and t > 0 and r >= 68 and c >= 51 and d == 160 and u > 0 else 1)"
if ($LASTEXITCODE -ne 0) { throw "verification echouee : couches absentes ou comptages inattendus" }

Write-Host "geo.db reconstruit : $((Get-Item 'assets\db\geo.db').Length / 1MB) Mo" -ForegroundColor Green

git add assets\db\geo.db
git commit -m "geo.db reconstruit (regions et contour dissous, pays de l Union a trois echelles Natural Earth)"
git push