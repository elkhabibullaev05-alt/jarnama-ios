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
setk NSCameraUsageDescription string "Машинани суратга ёки видеога олиш учун камера керак."
setk NSPhotoLibraryUsageDescription string "Эълон учун расм ёки видео танлашга рухсат беринг."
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
echo '<style>html,body{max-width:100%;overflow-x:clip;overscroll-behavior-x:none}input,select,textarea{font-size:16px!important;min-width:0;max-width:100%}#dlg{max-width:100%;max-height:95svh}#pf>*{min-width:0;overflow-wrap:anywhere}</style>' >> www/original.html
node <<'PATCH'
const fs=require('fs');
let app=fs.readFileSync('www/app.js','utf8');
function patch(anchor,code){
 if(app.split(anchor).length!==2)throw Error('Unexpected app version: '+anchor);
 app=app.replace(anchor,()=>code+anchor);
}
patch('  b.querySelector("#pf").onsubmit = async e => {',`
  if(pre?.transfer){
    const {d,photos}=pre.transfer;
    for(const k of ['brand','model','year','engine','km','gear','fuel','color']){
      const input=b.querySelector('#fa-'+k);
      if(input)input.value=d[k]||'';
    }
    fillGen();
    b.querySelector('#p-title').value=[d.brand,d.model,d.year].filter(Boolean).join(' ');
    b.querySelector('#p-price').value=d.cost;
    b.querySelector('#p-cur').value=d.currency;
    if(d.city)b.querySelector('#p-city').value=d.city;
    b.querySelector('#p-desc').value=d.description;
    files=photos.map((url,i)=>new File([Uint8Array.from(atob(url.split(',')[1]),c=>c.charCodeAt(0))],'auto-'+i+'.jpg',{type:'image/jpeg'}));
    drawThumbs();
    sessionStorage.removeItem('jnTransfer');
    const note=document.createElement('p');
    note.className='full';note.textContent='Жойлашдан олдин йил, мотор ҳажми, нарх, шаҳар ва телефонни текширинг.';
    b.querySelector('#pf').prepend(note);
  }
`);
patch('await refreshCouriers(); load(true); renderTops(true); fromHash();',`
 if(location.hash==='#car-review' && sessionStorage.getItem('jnTransfer')){
   const transfer=JSON.parse(sessionStorage.getItem('jnTransfer'));
   history.replaceState(null,'',location.pathname);
   openPost({cat:'auto',vt:'car',lab:'Автомобиль',ic:'🚗',transfer});
 }
`);
fs.writeFileSync('www/app.js',app);
PATCH

cat > www/index.html <<'JARNAMA_DEMO'
<!doctype html><html lang="uz"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"><style>
*{box-sizing:border-box}body{--bg:#f3f5f6;--c:white;--t:#142329;margin:0;background:var(--bg);color:var(--t);font:15px -apple-system,Arial;padding:16px 14px 100px}body.dark{--bg:#101819;--c:#203031;--t:white}button,input,a{background:var(--c);border:0;color:inherit;font:inherit;padding:12px;border-radius:15px;text-decoration:none}header,nav,.row{display:flex;align-items:center;justify-content:space-between;gap:6px}strong{font-size:28px;letter-spacing:-1px}em{color:#00b47c;font-style:normal}.scroll{display:flex;gap:8px;overflow:auto;margin:13px 0;scrollbar-width:none;white-space:nowrap}.on,.green{background:#008963;color:white}input{width:100%;min-width:0}small{display:block;opacity:.74;margin:7px 0;line-height:1.5}.grid{display:grid;grid-template-columns:1fr 1fr;gap:10px}article{background:var(--c);border-radius:18px;overflow:hidden;position:relative}section{padding:12px}svg{display:block;width:100%}b{font-size:18px}.heart{position:absolute;right:6px;top:6px;font-size:21px;padding:5px 9px;color:#ed465d}.hero{background:linear-gradient(115deg,#0c2926,#19614a);color:white;border-radius:21px;padding:18px;position:relative;overflow:hidden}.hero svg{width:61%;position:absolute;right:-10px;bottom:0}.hero b{color:#c0ff85}.ring{border:3px solid #36ce87;border-radius:50%;width:66px;height:66px;font-size:12px;font-weight:bold;padding:0;flex-shrink:0}nav{position:fixed;bottom:0;left:0;right:0;background:var(--c);padding:7px 3px max(12px,env(safe-area-inset-bottom));z-index:3}nav button{font-size:11px;padding:9px 6px}nav b{display:block;margin-bottom:4px;font-size:21px}dialog{background:var(--bg);color:inherit;border:0;border-radius:22px;width:94%;max-height:87vh}dialog::backdrop{background:#071c24aa}.movie{overflow:hidden;background:#132b31;color:white;border-radius:20px;padding:20px;min-height:62vh;display:grid;align-content:space-evenly;touch-action:pan-x}.movie svg{animation:zoom 4s infinite alternate}.movie button{background:#315452}@keyframes zoom{to{transform:scale(1.18)}}.wide{width:100%;margin:7px 0}td{padding:10px 2px;border-bottom:1px solid #8884;font-size:13px}table{width:100%}
html,body{width:100%;max-width:100%;overflow-x:clip;overscroll-behavior-x:none;-webkit-text-size-adjust:100%}
body{padding:max(12px,env(safe-area-inset-top)) max(12px,env(safe-area-inset-right)) calc(94px + env(safe-area-inset-bottom)) max(12px,env(safe-area-inset-left));min-height:100svh;overflow-wrap:anywhere}
header{margin-bottom:8px}header strong{font-size:clamp(21px,6.6vw,30px)}
header button{padding:10px;min-height:44px}
nav{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:0;padding:6px max(3px,env(safe-area-inset-right)) calc(6px + env(safe-area-inset-bottom)) max(3px,env(safe-area-inset-left))}
nav button{padding:8px 0;font-size:clamp(9px,2.7vw,12px);min-width:0}
.grid{grid-template-columns:repeat(2,minmax(0,1fr))}
.scroll{flex-wrap:wrap;white-space:normal;overflow:visible;gap:6px}
.scroll :is(a,button):not(.ring){flex:1 1 42%;text-align:center;padding:11px 4px;min-height:44px}
.scroll:has(.ring){display:grid;grid-template-columns:repeat(4,minmax(0,1fr));justify-items:center}
.ring{width:min(100%,74px);height:auto;aspect-ratio:1;font-size:clamp(10px,2.8vw,12px)}
input,select,textarea{font-size:16px;scroll-margin-block:90px;max-width:100%}
.movie{min-height:60svh;grid-template-columns:minmax(0,1fr);touch-action:pan-y pinch-zoom}
#film{touch-action:pinch-zoom;min-height:clamp(300px,100svh - 245px,780px)}
.movie svg{max-height:36svh}
.row{flex-wrap:wrap}.row input{flex:1}
dialog{max-height:80svh;overscroll-behavior:contain}
#listing section{background:var(--c);border-radius:18px;margin-bottom:12px;padding:16px}
#listing h3{margin:0 0 12px}
#listing label{display:block;font-weight:600;margin-top:12px;font-size:14px}
#listing :is(input,select,textarea){display:block;width:100%;padding:13px 12px;margin-top:6px;background:var(--bg);color:var(--t);border:1px solid #87999155;border-radius:12px;font:400 16px system-ui}
#listing button{min-height:44px}
#listing .choices button{padding:9px 12px;margin:5px 5px 0 0;background:var(--bg);border:1px solid #679b8844}
#listing .choices button[aria-pressed=true]{background:#00684b;color:white}
#listing .green{background:#00684b}
#listing .upload{background:#16795c16;border:1px dashed #308b70;padding:20px;border-radius:14px;text-align:center;cursor:pointer}
#shots{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:4px}
#shots button{position:relative;padding:0;overflow:hidden;aspect-ratio:1;margin-top:8px}
#shots img{width:100%;height:100%;object-fit:cover}
#shots span{position:absolute;right:3px;top:3px;background:#000a;color:white;border-radius:100%;width:24px;line-height:24px}
#shots button:first-child{outline:2px solid #008963}
#review{border-left:4px solid #c88c18;padding-left:12px;line-height:1.5}
@media(prefers-reduced-motion:reduce){.movie svg{animation:none}}
#allMakes{max-height:38svh;overflow-y:auto;overscroll-behavior:contain}#directory summary{padding:14px 0;font-weight:600}#listing #expand{background:var(--bg)}
</style><header><strong>Jarnama<em>.</em></strong><button onclick="theme()">◐</button><button onclick="notes()">Хабарлар</button></header><small>TestFlight · Демо маълумотлар · <a style="padding:4px" href="original.html">Аввалги версия ↗</a></small><main id="main"></main><nav id="nav"></nav><dialog id="box"></dialog><script src="cars.js"></script><script src="gens.js"></script><script src="supabase.js"></script><script src="config.js"></script><script src="backend.js"></script><script>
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
function go(n){if(page===2){requestId++;state.draft=values()}shut();page=n;draw();scrollTo(0,0)}
function draw(){if(page===2&&$("listing")){state.draft=values();requestId++}$('nav').innerHTML=['Асосий','Видео','Эълон','Сақланган','Профиль'].map((s,i)=>'<button class="'+(page===i?'on':'')+'" onclick="go('+i+')"><b>'+['⌂','▷','＋','♡','◎'][i]+'</b>'+s+'</button>').join('');$('main').innerHTML=[home,()=>'<div class="movie" id="film"><small>Jarnama · Анимация '+(v+1)+'/8</small>'+art(v)+info(v)+'<div class="row"><button onclick="move(-1)">↑</button><button onclick="detail('+v+')">Батафсил</button><button onclick="like('+v+')">'+heart(v)+'</button><button onclick="move(1)">↓</button></div></div>',listing,()=>'<h2>Сақланганлар</h2><button class="wide" onclick="notes()">Нарх хабарлари</button>'+cards(state.likes),()=>'<h2>Профиль</h2><button class="wide" onclick="theme()">Кундузги / тунги режим</button><button class="wide" onclick="ai()">✦ AI ёрдамчи</button><button class="wide" onclick="vip()">★ VIP хизматлар</button>'][page]();if(page===2)mountListing();if(page===1){let y;$('film').ontouchstart=e=>y=e.touches[0].clientY;$('film').ontouchend=e=>{let d=y-e.changedTouches[0].clientY;if(Math.abs(d)>45)move(d>0?1:-1)}}}
function vip(){pop('<h3>VIP</h3>Эълонни кўтариш · Сторисга жойлаш<small>Демо · тўлов йўқ</small>')}
const currentYear=new Date().getFullYear();
const terms={Hyundai:['хундай','хендай','хюндай','hunday','hyunday'],Honda:['хонда'],Haval:['хавал'],Hongqi:['хончи'],Toyota:['тойота','тоёта'],Kia:['киа'],BMW:['бмв'],'Mercedes-Benz':['мерс','мерседес'],Chevrolet:['шевроле'],Lexus:['лексус'],Avante:['аванте'],Camry:['камри'],Sonata:['соната'],Porter:['портер'],Elantra:['элантра'],Prius:['приус'],BYD:['бид','бйд']};
// Regional, historic and low-volume makes complement the model catalogue.
const extraMakes=`Abarth|AC|Acura|Adler|AEV|Aiways|Aion|Aito|Aixam|Alfa Romeo|Alpina|Alpine|AMC|Amphicar|Anadol|Apollo|Arcfox|Ariel|ARO|Artega|Ascari|Asia Motors|Aston Martin|Auburn|Aurus|Austin|Austin-Healey|Autobianchi|Avatr|BAIC|Baojun|BAW|Bentley|Bertone|Bestune|Beijing|Bisu|Borgward|Brabus|Brilliance|Bristol|Bugatti|Buick|Caterham|Chana|Changfeng|Changhe|Chery iCar|Chrysler|Citroën|Cord|Cupra|Dacia|Daewoo|DAF|Daihatsu|Daimler|Datsun|Dayun|Deepal|DeLorean|Denza|Derways|DeSoto|De Tomaso|DFSK|DMC|Dongfeng|Donkervoort|DS Automobiles|Eagle|Elaris|Elfin|Enovate|Evolute|Fangchengbao|Faraday Future|FAW|Ferrari|Fiat|Fisker|Forthing|Foton|Franklin|FSO|GAC|GAC Trumpchi|Geely Galaxy|Geo|Ginetta|GMC|Gonow|Great Wall Motors|Haima|Hanteng|Hawtai|Hennessey|HiPhi|Hino|Holden|Hozon|Hummer|Hycan|IM Motors|INEOS|Iran Khodro|Isuzu|Iveco|Jaecoo|Jaguar|Jetta|Jinbei|JMC|Kaiser|Kaiyi|Karma|Karry|KGM|Khazar|King Long|Koenigsegg|KTM|Lamborghini|Lancia|Landwind|LDV|LEVC|Li Auto|Lifan|Ligier|Lincoln|Livan|Lotus|Lucid|Luxeed|Luxgen|Lynk & Co|Mahindra|MAN|Maserati|Maxus|Maybach|McLaren|Mercury|MG|Mini|Mitsuoka|Morgan|Neta|Nio|Noble|Oldsmobile|Omoda|Ora|Oshan|Packard|Pagani|Panoz|Perodua|Pininfarina|Plymouth|Polestar|Pontiac|Proton|Qoros|Radar|Rely|Renault Samsung|Rimac|Rising Auto|Rivian|Roewe|Rolls-Royce|Rover|Saab|SAIC|Saipa|Saturn|Scania|Scion|SEAT|Seres|Shineray|Škoda|Skywell|Smart|Soueast|Spyker|SRM|Studebaker|SWM|Talbot|Tata|Tatra|Togg|Trabant|Triumph|TVR|UAZ|Vauxhall|Venucia|VinFast|Wartburg|Weltmeister|Wey|Wiesmann|Willys|Wuling|Xiaomi|Xinkai|Yangwang|Yema|Yudo|Yutong|Zastava|ZAZ|Zenos|Zotye|ZX Auto|Ё-мобиль|ЗАЗ|ЗИЛ|ИЖ|КамАЗ|ЛуАЗ|МАЗ|РАФ|ТагАЗ|Урал`.split('|');
const normalizeMake=s=>String(s).toLowerCase().normalize('NFD').replace(/[\p{M}\p{P}\p{Z}]/gu,'').replace(/^(х|x)/,'h');
const brands=new Map();
function extendBrands(names){
 for(const name of names){
  const key=normalizeMake(name);
  if(key&&!brands.has(key))brands.set(key,name);
 }
}
extendBrands([...CARS.brands('car').filter(b=>b!=='Другая'),...extraMakes]);
try{extendBrands(JSON.parse(localStorage.getItem('jnMakes')||'[]'))}catch{}
Object.assign(terms,{'Li Auto':['лисян','lixiang','理想'],Xiaomi:['сяоми','шаоми','小米'],Zeekr:['зикр','极氪'],Geely:['джили','吉利'],Haval:['хавал','哈弗'],Changan:['чанган','长安'],Chery:['чери','奇瑞'],BYD:['бид','биуайди','比亚迪'],Toyota:['тойота','тоёта','丰田'],Hyundai:[...terms.Hyundai,'现代'],Honda:['хонда','本田'],Volkswagen:['фольксваген','vw'],Nissan:['ниссан'],Audi:['ауди'],Mazda:['мазда'],Ford:['форд'],Skoda:['шкода'],'Lada (ВАЗ)':['лада','ваз','жигули'],Xpeng:['сяопен','小鹏']});
async function expandBrands(){
 const btn=$('expand');btn.disabled=true;btn.textContent='Юкланмоқда…';
 try{
  const response=await fetch('https://vpic.nhtsa.dot.gov/api/vehicles/GetMakesForVehicleType/car?format=json',{credentials:'omit',referrerPolicy:'no-referrer',signal:AbortSignal.timeout(12000)});
  if(!response.ok)throw Error();
  const names=(await response.json()).Results.map(x=>x.MakeName).filter(x=>typeof x==='string'&&x.length<70&&/^[\p{L}\p{N} .&'()-]+$/u.test(x)).slice(0,3000);
  if(!names.length)throw Error();
  extendBrands(names);if(page===2)refresh();btn.textContent='Каталог янгиланди';localStorage.setItem('jnMakes',JSON.stringify(names));
 }catch{btn.textContent='Юкланмади · Қайта уриниш';btn.disabled=false}
}
function matches(list,q){
 const key=normalizeMake(q);if(!key)return list;
 const score=x=>Math.min(...[x,...(terms[x]||[])].map(t=>{
  const s=normalizeMake(t);
  return s===key?0:s.startsWith(key)?1:key.length>1&&s.includes(key)?2:3;
 }));
 const literal=x=>x.toLowerCase().startsWith(q.toLowerCase())?0:1;
 return list.filter(x=>score(x)<3).sort((a,b)=>score(a)-score(b)||literal(a)-literal(b));
}
const specs={brand:'Марка',model:'Модель',year:'Йил',engine:'Двигатель ҳажми, л',color:'Ранг',fuel:'Ёқилғи',gear:'Узатмалар қутиси'};
const fields={...specs,km:'Юрган масофа, км',cost:'Нарх',currency:'Валюта',city:'Шаҳар',description:'Тавсиф'};
const choices={city:["Бишкек","Ош","Джалал-Абад","Каракол","Токмок","Кара-Балта","Нарын","Талас","Баткен","Чолпон-Ата","Кант","Узген","Балыкчы","Кызыл-Кия"],color:["Белый","Чёрный","Серый","Серебристый","Синий","Красный","Зелёный","Коричневый","Бежевый","Жёлтый","Оранжевый","Другой"],gear:['Автомат','Механика','Вариатор','Робот'],fuel:['Бензин','Газ / бензин','Дизель','Гибрид','Электро'],currency:['USD','KGS']};
let photos=[],requestId=0;
function listing(){
 const field=k=>'<label>'+fields[k]+(choices[k]?'<select id="'+k+'">'+(k==='currency'?'':'<option value="">—</option>')+choices[k].map(x=>'<option>'+x+'</option>').join('')+'</select>':k==='description'?'<textarea id="description" rows="4" maxlength="2000"></textarea>':'<input autocomplete="off" id="'+k+'" maxlength="'+(k==='year'?4:80)+'" inputmode="'+(['year','km','cost'].includes(k)?'numeric':k==='engine'?'decimal':'text')+'">')+'</label><div class="choices" id="list-'+k+'"></div>';
 return '<div id="listing"><h2>Машина сотиш</h2><section><h3>01 · Суратлар</h3><label class="upload">＋ Расм қўшиш · 8 тагача<input type="file" id="photo" accept="image/*" multiple style="display:none"></label><div id="shots"></div><small>Биринчи расмни таҳлил қиламиз. Ўчириш учун расмни босинг.</small><button class="wide green" id="scan">✦ Расмдан аниқлаш</button><div id="statusAI" role="status"></div></section><section><h3>02 · Автомобиль</h3><p id="review">Ташқи кўринишдан йил ва мотор ҳажмини аниқ билиб бўлмайди. Тахминларни техпаспорт билан солиштиринг ва керак бўлса ўзгартиринг.</p>'+field('brand')+'<details id="directory"><summary id="count"></summary><div id="allMakes" class="choices"></div><button id="expand" class="wide">NHTSA каталогидан қўшимча юклаш</button></details><small>Топилмаса, марка ва моделни ўзингиз ёзинг.</small>'+field('model')+'<div id="generations" class="choices"></div>'+['year','engine','color','fuel','gear','km'].map(field).join('')+'</section><section><h3>03 · Сотув шартлари</h3>'+['cost','currency','city','description'].map(field).join('')+'</section><p id="summaryAd"></p><button class="wide" id="keep">Қораламани сақлаш</button><small>Матн шу қурилмада сақланади. Расмлар фақат жорий сеансда қолади.</small><button class="wide green" id="nextAd">Текширишга ўтиш →</button><small>Кейинги ойнада телефон ва эълонни текшириб, ўзингиз жойлайсиз.</small></div>';
}
function choice(box,label,action,selected=false){
 const btn=document.createElement('button');btn.textContent=label;btn.onclick=action;btn.setAttribute('aria-pressed',String(selected));box.append(btn);
}
function values(){return Object.fromEntries(Object.keys(fields).map(k=>[k,$(k).value.trim()]))}
function refresh(){
 const d=values(),br=CARS.canon('car',d.brand),models=br?CARS.models('car',br):[];
 for(const k of ['brand','model','year','engine'])$('list-'+k).replaceChildren();
 const select=(b,m='')=>{$('brand').value=b;$('model').value=m;refresh()};
 const found=matches([...brands.values()],d.brand);
 $('count').textContent='Барча маркалар · '+brands.size+(d.brand?' / Мослари · '+found.length:'');
 $('allMakes').replaceChildren();
 if($('directory').open)for(const b of found.slice().sort((a,b)=>a.localeCompare(b)))choice($('allMakes'),b,()=>{$('directory').open=false;select(b);$('brand').scrollIntoView({block:'center'})});
 for(const b of found.slice(0,8))choice($('list-brand'),b,()=>select(b,b===br?d.model:''),b===br);
 if(br&&Array.isArray(models))for(const m of matches(models,d.model).slice(0,8))choice($('list-model'),m,()=>select(br,m),d.model===m);
 if(!d.brand&&d.model)for(const [b,m] of CARS.findModel('car',d.model,6))choice($('list-model'),b+' '+m,()=>select(b,m));
 const block=$('generations');block.replaceChildren();
 const car=window.GENS?.[br],model=Object.keys(car||{}).find(x=>CARS.norm(x)===CARS.norm(d.model)),gens=model?car[model]:[];
 const valid=gens.filter(([,a,z])=>!d.year||(+d.year>=a&&+d.year<=(z||currentYear)));
 if(gens.length)block.textContent=valid.length?'Авлод ва тахминий йиллар':'Каталогда бу йил топилмади. Йилни текширинг.';
 for(const [name,a,z,eng] of gens.slice().reverse()){
  const end=z||currentYear;
  choice(block,name+' · '+a+'–'+end,()=>{
   $('list-year').replaceChildren();
   for(let y=end;y>=a;y--)choice($('list-year'),String(y),()=>{$('year').value=y;refresh()});
   engines([eng]);
  });
 }
 function engines(items){
  $('list-engine').replaceChildren();
  if(d.fuel==='Электро')return;
  const opts=new Set(items.flatMap(x=>String(x).split('|')).map(x=>x.match(/^\d+(?:\.\d+)?/)?.[0]).filter(Boolean));
  for(const item of opts)choice($('list-engine'),item+' л',()=>{$('engine').value=item;refresh()},item===d.engine);
 }
 engines(valid.map(g=>g[3]));
 $('summaryAd').textContent=[d.brand,d.model,d.year,d.engine&&d.engine+' л',d.cost&&d.cost+' '+d.currency,d.city].filter(Boolean).join(' · ');
}
function thumbnails(){
 const box=$('shots');box.replaceChildren();
 photos.forEach((src,i)=>{const el=document.createElement('button');el.setAttribute('aria-label','Расмни ўчириш '+(i+1));el.innerHTML='<img alt=""><span>×</span>';el.firstChild.src=src;el.onclick=()=>{requestId++;photos.splice(i,1);thumbnails();$('statusAI').textContent='Расм ўзгарди. Маълумотларни қайта текширинг.'};box.append(el)});
 $('scan').disabled=!photos.length;$('scan').hidden=!photos.length;
}
async function shrink(file){
 const img=new Image(),url=URL.createObjectURL(file);
 try{img.src=url;await img.decode();const c=document.createElement('canvas'),ratio=Math.min(1,1280/Math.max(img.width,img.height));c.width=Math.round(img.width*ratio);c.height=Math.round(img.height*ratio);c.getContext('2d').drawImage(img,0,0,c.width,c.height);return c.toDataURL('image/jpeg',.78)}
 finally{URL.revokeObjectURL(url)}
}
async function scan(){
 if(!photos.length||!confirm('Биринчи расм Supabase орқали Google Gemini хизматига юборилсинми? Рози бўлмасангиз, қўлда тўлдиринг.'))return;
 const token=++requestId,status=$('statusAI'),before=values();
 status.textContent='Машина таҳлил қилинмоқда…';$('scan').disabled=true;
 try{
  const result=await B.aiFill({cat:'auto',vt:'Легковые',lang:'uz',cities:[],text:'Определи по фотографии марку и модель латиницей, вероятный год и объём в литрах только при наличии признаков. Не придумывай неизвестные данные. Цвет, топливо и коробку укажи только если видны.',image:{mime:'image/jpeg',data:photos[0].split(',')[1]},fields:Object.entries(specs).map(([k,label])=>({k,label,type:choices[k]?'sel':k==='year'?'num':['brand','model'].includes(k)?k:'txt',opts:choices[k]}))});
  if(token!==requestId)return;
  const a=result.attrs||{},changed=[];
  const stale=['brand','model'].some(id=>$(id).value!==before[id]);
  for(const k of Object.keys(specs)){
   let v=String(a[k]??'').trim().slice(0,60);
   if(!v||/unknown|неизвест|номаълум/i.test(v))continue;
   if(k==='brand')v=CARS.canon('car',v)||v;
   if(k==='year'&&(!/^\d{4}$/.test(v)||+v<1886||+v>currentYear+1))continue;
   if(k==='engine'){v=v.replace(',','.').replace(/\s*[лl]$/i,'');if(!(+v>0&&+v<=20))continue}
   if(choices[k]&&!choices[k].includes(v))continue;
   const mismatch=['brand','model'].some(id=>$(id).value&&a[id]&&normalizeMake($(id).value)!==normalizeMake(a[id]));
   if(!stale&&!mismatch&&!before[k]&&!$(k).value)$(k).value=v;
   changed.push(specs[k]+' — '+v);
  }
  status.textContent=changed.length?'AI тахмини · '+changed.join(' · ')+'. Киритилган маълумотлар сақланди. Мос келмаса, пастда тузатинг.':'Аниқланмади. Бошқа расм танланг ёки қўлда тўлдиринг.';
  refresh();
 }catch(e){if(token===requestId)status.textContent='AI жавоб бермади. Аккаунтга кирганингизни ва интернетни текширинг ёки қўлда тўлдиринг.'}
 finally{if(token===requestId)$('scan').disabled=false}
}
function mountListing(){
 $('city').options && ($('city').options[0].textContent='Шаҳарни танланг');
 const draft=Array.isArray(state.draft)?{brand:state.draft[0],cost:state.draft[1]}:state.draft||{};
 for(const k of Object.keys(fields))if(draft[k]!=null)$(k).value=draft[k];
 $('directory').ontoggle=refresh;$('expand').onclick=expandBrands;
 $('brand').placeholder='H, Х, Hyundai…';$('model').placeholder='Масалан, Avante';
 $('listing').oninput=e=>{if(e.target.id!=='photo')refresh()};
 $('photo').onchange=async e=>{
  const selected=Array.from(e.target.files),first=!photos.length;e.target.value='';
  const token=++requestId;let skipped=0;
  for(const file of selected){try{if(photos.length>=8||file.size>40e6){skipped++;continue}const src=await shrink(file);if(token!==requestId)return;photos.push(src)}catch{skipped++}}
  if(token!==requestId)return;thumbnails();
  if(skipped)alert(skipped+' та расм қўшилмади. 8 тагача, ҳар бири 40 МБ дан кичик бўлсин.');
  if(first&&photos.length)scan();
 };
 $('scan').onclick=scan;
 $('keep').onclick=()=>{state.draft=values();save();pop('<h3>Қоралама сақланди</h3>')};
 $('nextAd').onclick=()=>{
  const d=values();if(!d.city){alert('Шаҳарни танланг');$('city').focus();return}d.engine=d.engine.replace(',','.');
  for(const k of ['brand','model','year','engine','km','cost']){
   if(k==='brand'||k==='model'?!!d[k]:!d[k]||(k==='year'?/^\d{4}$/.test(d.year)&&+d.year>=1886&&+d.year<=currentYear+1:k==='engine'?/^\d+(\.\d+)?$/.test(d.engine)&&+d.engine>0&&+d.engine<=20&&d.fuel!=='Электро':/^\d+$/.test(d[k])))continue;
   alert(fields[k]+' майдонини текширинг');$(k).focus();return;
  }
  try{sessionStorage.setItem('jnTransfer',JSON.stringify({d,photos}));location.href='original.html#car-review'}catch{alert('Расмлар ҳажми катта. Камроқ расм билан уриниб кўринг.')}
 };
 thumbnails();refresh();
}
document.body.classList.toggle('dark',!!state.dark);draw()
</script></html>
JARNAMA_DEMO
