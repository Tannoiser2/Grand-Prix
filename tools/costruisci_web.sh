#!/bin/bash
# Esporta il gioco (Godot web) in build/web e ci copia accanto la pagina dei telefoni con carte, auto e segnalini.
# Uso: tools/costruisci_web.sh [comando godot]
set -e
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
rm -rf build/web
mkdir -p build/web
$GODOT --headless --path . --import >/dev/null 2>&1 || true
$GODOT --headless --path . --export-release "Web" build/web/index.html
test -f build/web/index.pck
cp -r web/telefono.html web/js web/css web/font build/web/
mkdir -p build/web/img build/web/dati
cp -r assets/carte build/web/img/carte
cp -r assets/auto build/web/img/auto
cp -r assets/segnalini build/web/img/segnalini
cp assets/carte/carte.json build/web/dati/
cp assets/img/splash.webp assets/img/sfondo.webp assets/img/logo_gp.webp assets/img/logo_ta.webp build/web/
find build/web/img -name "*.import" -delete
rm -f build/web/img/carte/carte.json
# numero di versione (data e ora) per non far usare al browser i file vecchi
V=$(date -u +%Y%m%d%H%M)
sed -i "s/__VERSIONE__/$V/g" build/web/index.html build/web/js/telefono.js
sed -i "s#js/telefono.js#js/telefono.js?v=$V#; s#css/telefono.css#css/telefono.css?v=$V#" build/web/telefono.html
sed -i -E "s#from '\./rete\.js'#from './rete.js?v=$V'#g" build/web/js/ponte.js build/web/js/telefono.js
touch build/web/.nojekyll
echo "Pronto in build/web"
