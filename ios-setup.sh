#!/bin/bash
# Prepares the generated Capacitor iOS project: icon, Info.plist texts, entitlements.
set -euo pipefail
APP=ios/App/App
PB=/usr/libexec/PlistBuddy
PLIST="$APP/Info.plist"

# App icon: 1024px, no alpha channel (App Store rejects icons with alpha).
sips -s format jpeg resources/icon.png --out /tmp/icon.jpg >/dev/null
for f in "$APP"/Assets.xcassets/AppIcon.appiconset/*.png; do
  sips -s format png -z 1024 1024 /tmp/icon.jpg --out "$f" >/dev/null
done

setk() { $PB -c "Delete :$1" "$PLIST" 2>/dev/null || true; $PB -c "Add :$1 $2 $3" "$PLIST"; }
setk CFBundleDisplayName string "Jarnama"
setk ITSAppUsesNonExemptEncryption bool false
setk NSCameraUsageDescription string "РљР°РјРµСЂР° РЅСѓР¶РЅР°, С‡С‚РѕР±С‹ СЃС„РѕС‚РѕРіСЂР°С„РёСЂРѕРІР°С‚СЊ РёР»Рё СЃРЅСЏС‚СЊ РІРёРґРµРѕ РґР»СЏ РѕР±СЉСЏРІР»РµРЅРёСЏ."
setk NSPhotoLibraryUsageDescription string "Р”РѕСЃС‚СѓРї Рє С„РѕС‚Рѕ РЅСѓР¶РµРЅ, С‡С‚РѕР±С‹ РґРѕР±Р°РІРёС‚СЊ СЃРЅРёРјРєРё РІ РѕР±СЉСЏРІР»РµРЅРёРµ."
setk NSPhotoLibraryAddUsageDescription string "Р Р°Р·СЂРµС€РёС‚Рµ СЃРѕС…СЂР°РЅСЏС‚СЊ С„РѕС‚Рѕ РёР· РѕР±СЉСЏРІР»РµРЅРёР№."
setk NSMicrophoneUsageDescription string "РњРёРєСЂРѕС„РѕРЅ РЅСѓР¶РµРЅ РґР»СЏ Р·Р°РїРёСЃРё РІРёРґРµРѕ Рє РѕР±СЉСЏРІР»РµРЅРёСЋ."
setk NSLocationWhenInUseUsageDescription string "РњРµСЃС‚РѕРїРѕР»РѕР¶РµРЅРёРµ РЅСѓР¶РЅРѕ, С‡С‚РѕР±С‹ РїРѕРєР°Р·Р°С‚СЊ РѕР±СЉСЏРІР»РµРЅРёСЏ СЂСЏРґРѕРј СЃ РІР°РјРё."

# App link kg.jarnama.app://auth brings the user back after Google sign-in in the browser sheet.
$PB -c "Delete :CFBundleURLTypes" "$PLIST" 2>/dev/null || true
$PB -c "Add :CFBundleURLTypes array" "$PLIST"
$PB -c "Add :CFBundleURLTypes:0 dict" "$PLIST"
$PB -c "Add :CFBundleURLTypes:0:CFBundleURLName string kg.jarnama.app" "$PLIST"
$PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes array" "$PLIST"
$PB -c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string kg.jarnama.app" "$PLIST"

cat > "$APP/App.entitlements" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>com.apple.developer.applesignin</key>
  <array><string>Default</string></array>
  <key>aps-environment</key>
  <string>production</string>
</dict>
</plist>
EOF

cat > ios/App/ExportOptions.plist <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>GSX6QM35M8</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
EOF
echo "iOS project prepared"

# TestFlight-only design preview, with the previous bundle still accessible.
cp www/index.html www/original.html
cat > www/index.html <<'JARNAMA_DEMO'
<!doctype html><html lang="uz"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>
*{box-sizing:border-box}body{--bg:#f3f5f6;--c:white;--t:#142329;margin:0;background:var(--bg);color:var(--t);font:15px -apple-system,Arial;padding:16px 14px 100px}body.dark{--bg:#101819;--c:#203031;--t:white}button,input,a{background:var(--c);border:0;color:inherit;font:inherit;padding:12px;border-radius:15px;text-decoration:none}header,nav,.row{display:flex;align-items:center;justify-content:space-between;gap:6px}strong{font-size:28px;letter-spacing:-1px}em{color:#00b47c;font-style:normal}.scroll{display:flex;gap:8px;overflow:auto;margin:13px 0;scrollbar-width:none;white-space:nowrap}.on,.green{background:#008963;color:white}input{width:100%;min-width:0}small{display:block;opacity:.74;margin:7px 0;line-height:1.5}.grid{display:grid;grid-template-columns:1fr 1fr;gap:10px}article{background:var(--c);border-radius:18px;overflow:hidden;position:relative}section{padding:12px}svg{display:block;width:100%}b{font-size:18px}.heart{position:absolute;right:6px;top:6px;font-size:21px;padding:5px 9px;color:#ed465d}.hero{background:linear-gradient(115deg,#0c2926,#19614a);color:white;border-radius:21px;padding:18px;position:relative;overflow:hidden}.hero svg{width:61%;position:absolute;right:-10px;bottom:0}.hero b{color:#c0ff85}.ring{border:3px solid #36ce87;border-radius:50%;width:66px;height:66px;font-size:12px;font-weight:bold;padding:0;flex-shrink:0}nav{position:fixed;bottom:0;left:0;right:0;background:var(--c);padding:7px 3px max(12px,env(safe-area-inset-bottom));z-index:3}nav button{font-size:11px;padding:9px 6px}nav b{display:block;margin-bottom:4px;font-size:21px}dialog{background:var(--bg);color:inherit;border:0;border-radius:22px;width:94%;max-height:87vh}dialog::backdrop{background:#071c24aa}.movie{overflow:hidden;background:#132b31;color:white;border-radius:20px;padding:20px;min-height:62vh;display:grid;align-content:space-evenly;touch-action:pan-x}.movie svg{animation:zoom 4s infinite alternate}.movie button{background:#315452}@keyframes zoom{to{transform:scale(1.18)}}.wide{width:100%;margin:7px 0}td{padding:10px 2px;border-bottom:1px solid #8884;font-size:13px}table{width:100%}
</style><header><strong>Jarnama<em>.</em></strong><button onclick="theme()">◐</button><button onclick="notes()">Хабарлар</button></header><small>TestFlight · Демо маълумотлар · <a style="padding:4px" href="original.html">Аввалги версия ↗</a></small><main id="main"></main><nav id="nav"></nav><dialog id="box"></dialog><script>
const $=x=>document.getElementById(x),data=[['BMW M5',44900,2021,42,4.4,12.5,'#39609b'],['Hyundai Avante',14500,2022,38,1.6,6.3,'#efefec'],['Toyota Camry',21900,2020,67,2.5,7.8,'#354048'],['Mercedes E',26900,2019,81,2,7.2,'#becad2'],['BMW 530i',18900,2018,95,2,7,'#273764'],['Kia K5',14900,2021,59,2,7.5,'#ba3842'],['Toyota Prius',11900,2017,120,1.8,4.5,'#e0dfd6'],['Hyundai Sonata',13800,2019,72,2,7.1,'#5f7578']],ids=data.map((_,i)=>i),city=i=>[2,7].includes(i)?'Бишкек':'Ош',key='jnDemo1',state=JSON.parse(localStorage.getItem(key)||'{"likes":[1],"hits":{},"alerts":[],"prices":{}}'),save=()=>localStorage.setItem(key,JSON.stringify(state)),price=i=>state.prices[i]||data[i][1],money=i=>'$'+price(i).toLocaleString('en-US'),brand=i=>data[i][0].split(' ')[0],heart=i=>state.likes.includes(i)?'♥':'♡';
let page=0,v=0,pick=-1,filter=0,seq=0;
function art(i,clear=false){let u='u'+seq++,c=data[i][6];return '<svg viewBox="0 0 350 220"><defs><linearGradient id="'+u+'" x2="0" y2="1"><stop stop-color="white"/><stop offset=".35" stop-color="'+c+'"/><stop offset=".8" stop-color="'+c+'"/><stop offset="1" stop-color="#1c2831"/></linearGradient></defs>'+(clear?'':'<rect width="350" height="220" fill="'+['#c0d5df','#efd6bb','#a6c3b5'][i%3]+'"/><circle cx="266" cy="46" r="30" fill="#fff8"/><path fill="#728d99" d="M0 120L65 47 120 95 193 23 290 99 350 60V160H0"/><path fill="#edf3f3" d="M151 65L193 23 235 56 201 47 187 55 179 46Z"/><path fill="#52696f" d="M0 138L112 102 225 133 350 95V160H0"/><path fill="#657078" d="M0 144H350V220H0"/><path stroke="white" stroke-width="3" d="M0 207L350 190"/>')+'<ellipse cx="175" cy="177" rx="156" ry="14" fill="#0005"/><path d="M16 163L23 128 81 114 126 78Q138 70 210 73L269 111 319 125 336 142 330 167 30 173Z" fill="url(#'+u+')" stroke="#233444" stroke-width="2"/><path fill="#253947" d="M99 112L136 82 171 81 168 110ZM180 81L209 82 250 110H178Z"/><path stroke="#fff9" stroke-width="3" d="M26 134L280 122"/><path stroke="#233444" d="M171 115V163M141 124h14M218 124h14"/><path fill="#ebffff" d="M270 122L320 129 329 139 286 135Z"/><path fill="#101d27" d="M290 143H333L328 160H297Z"/><path fill="#ef374b" d="M23 129L53 124 44 138H20Z"/>'+[74,261].map(x=>'<g transform="translate('+x+' 164)"><circle r="29" fill="#131a20"/><circle r="20" fill="#c2ccd0"/><circle r="15" fill="none" stroke="#33444e" stroke-width="9" stroke-dasharray="7 4.78"/><circle r="6" fill="#273942"/></g>').join('')+'</svg>'}
function pop(s){$('box').innerHTML='<button style="float:right" onclick="shut()">✕</button>'+s;if(!$('box').open)$('box').showModal()}
function shut(){$('box').close()}
function theme(){state.dark=!state.dark;save();document.body.classList.toggle('dark',!!state.dark)}
function like(i){state.likes=state.likes.includes(i)?state.likes.filter(j=>j!==i):[...state.likes,i];save();shut();draw()}
function info(i){let a=data[i];return '<b>'+money(i)+'</b><p>'+a[0]+'</p><small>'+a[2]+' · '+a[3]+' 000 км<br>'+city(i)+' · '+a[4]+' л</small>'}
function cards(list){return list.length?'<div class="grid">'+list.map(i=>'<article><div onclick="detail('+i+')">'+art(i)+'<section>'+info(i)+'</section></div><button class="heart" onclick="like('+i+')">'+heart(i)+'</button><button style="color:#00ad78;font-size:13px" onclick="pair('+i+')">'+(pick===i?'✓ Танланган':'⇄ Таққослаш')+'</button></article>').join('')+'</div>':'<p>Эълон топилмади</p>'}
function detail(i){let b=brand(i);state.hits[b]=(state.hits[b]||0)+1;save();pop('<h3>'+data[i][0]+'</h3>'+art(i)+info(i)+'Сарфи '+data[i][5]+' л / 100 км<button class="wide green" onclick="like('+i+')">'+(heart(i)==='♥'?'Сақланганлардан олиш':'Сақлаш ва нархни кузатиш')+'</button><button class="wide" onclick="v='+i+';go(1)">▶ Видео</button>');draw()}
function pair(i){if(pick<0||pick===i){pick=pick===i?-1:i;draw();return}let j=pick;pick=-1;pop('<h3>Таққослаш</h3><table>'+[['',data[j][0],data[i][0]],['Нарх',money(j),money(i)],...['Йил','Минг км','Мотор, л','Л/100 км'].map((s,k)=>[s,data[j][k+2],data[i][k+2]])].map(r=>'<tr>'+r.map(x=>'<td>'+x+'</td>').join('')+'</tr>').join('')+'</table>');draw()}
function notes(){pop('<h3>Хабарлар</h3>'+state.alerts.map(i=>'<p>'+data[i][0]+' $1000 арзонлашди · '+money(i)+'</p>').join('')+(state.likes.length?'<button class="wide green" onclick="drop()">Нарх тушишини синаш</button>':'Машинани сақланг'))}
function drop(){let i=state.likes[0];if(price(i)>1000){state.prices[i]=price(i)-1000;state.alerts.unshift(i);save();draw();notes()}}
function find(q){q=q.toLowerCase().replace(/(\d)\s+(?=\d)/g,'$1');let n=+(q.match(/\d{3,}/)||[999999])[0],b=ids.map(brand).find(x=>q.includes(x.toLowerCase()));if(/минг|тыс/.test(q))n=+(q.match(/\d+/)||[999])[0]*1000;return ids.filter(i=>price(i)<=n&&(!b||brand(i)===b)&&(!q.includes('ош')||city(i)==='Ош')&&(!q.includes('бишкек')||city(i)==='Бишкек'))}
function ai(){pop('<h3>✦ Jarnama AI · демо</h3><input id="ask" value="Ошдан 15000 долларга машина"><button class="wide green" onclick="answers()">Топиш</button><div id="ans"></div>')}
function answers(){$('ans').innerHTML=find($('ask').value).map(i=>'<button class="wide" onclick="detail('+i+')">'+data[i][0]+' · '+money(i)+'</button>').join('')||'Топилмади'}
function story(i){pop('<h3>Сторис · '+brand(i)+'</h3><div class="movie">'+art(i)+info(i)+'<button onclick="detail('+i+')">Эълон</button><button onclick="story('+(i+1)%8+')">Кейинги →</button></div>')}
function home(){let list=filter===1?[1,5,6]:filter===2?[...ids].sort((a,b)=>price(a)-price(b)):filter===3?ids.filter(i=>city(i)==='Ош'):[...ids].sort((a,b)=>(state.hits[brand(b)]||0)-(state.hits[brand(a)]||0));return '<div class="row"><input placeholder="Марка ёки модель" oninput="search(this.value)"><button class="green" onclick="ai()">✦AI</button></div><div class="scroll"><button class="on" onclick="go(0)">Автомобиль</button><a href="original.html">Уй-жой ва бошқалар ↗</a></div><div class="scroll">'+ids.map(i=>'<button class="ring" onclick="story('+i+')">'+brand(i)+'</button>').join('')+'</div><div class="hero" onclick="detail(1)"><small>БУГУНГИ ТАКЛИФ</small><h3>Hyundai<br>Avante</h3><b>'+money(1)+' →</b>'+art(1,true)+'</div><h3>Сиз учун</h3><div class="scroll">'+['Тавсиялар','Яхши нарх','Арзонроқ','Ош'].map((s,i)=>'<button class="'+(filter===i?'on':'')+'" onclick="filter='+i+';draw()">'+s+'</button>').join('')+'</div>'+(pick>=0?'Яна битта машина танланг':'')+'<div id="results">'+cards(list)+'</div>'}
function search(q){$('results').innerHTML=cards(ids.filter(i=>data[i][0].toLowerCase().includes(q.toLowerCase())))}
function move(n){v=(v+n+8)%8;draw()}
function go(n){shut();page=n;draw();scrollTo(0,0)}
function draw(){$('nav').innerHTML=['Асосий','Видео','Эълон','Сақланган','Профиль'].map((s,i)=>'<button class="'+(page===i?'on':'')+'" onclick="go('+i+')"><b>'+['⌂','▷','＋','♡','◎'][i]+'</b>'+s+'</button>').join('');$('main').innerHTML=[home,()=>'<div class="movie" id="film"><small>Jarnama · Анимация '+(v+1)+'/8</small>'+art(v)+info(v)+'<div class="row"><button onclick="move(-1)">↑</button><button onclick="detail('+v+')">Батафсил</button><button onclick="like('+v+')">'+heart(v)+'</button><button onclick="move(1)">↓</button></div></div>',()=>'<h2>Эълон</h2><input id="draft" placeholder="Марка ва модель"><input id="cost" type="number" placeholder="Нарх $"><button class="wide green" onclick="draftSave()">Қораламани сақлаш</button><small>Фақат шу қурилмада сақланади.</small>',()=>'<h2>Сақланганлар</h2><button class="wide" onclick="notes()">Нарх хабарлари</button>'+cards(state.likes),()=>'<h2>Профиль</h2><button class="wide" onclick="theme()">Кундузги / тунги режим</button><button class="wide" onclick="ai()">✦ AI ёрдамчи</button><button class="wide" onclick="vip()">★ VIP хизматлар</button>'][page]();if(page===2&&state.draft){$('draft').value=state.draft[0];$('cost').value=state.draft[1]}if(page===1){let y;$('film').ontouchstart=e=>y=e.touches[0].clientY;$('film').ontouchend=e=>{let d=y-e.changedTouches[0].clientY;if(Math.abs(d)>45)move(d>0?1:-1)}}}
function vip(){pop('<h3>VIP</h3>Эълонни кўтариш · Сторисга жойлаш<small>Демо · тўлов йўқ</small>')}
function draftSave(){state.draft=[$('draft').value,$('cost').value];save();pop('<h3>Қоралама сақланди</h3>')}
document.body.classList.toggle('dark',!!state.dark);draw()
</script></html>
JARNAMA_DEMO
