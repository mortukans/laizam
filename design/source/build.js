const fs=require('fs'),path=require('path');const R=f=>fs.readFileSync(path.join(__dirname,f),'utf8');
const {LOT,LOT_META}=require('./src/lottie.js');
const js=['src/data.js','src/copy.js'].map(R).join('\n').replace(/if\(typeof module[^\n]*\n?/g,'')+'\nconst LOT='+JSON.stringify(LOT)+';\n'+R('src/app.js')+'\n'+R('src/screens.js')+'\n'+R('src/premium.js')+'\n'+R('src/juice.js');
const extra=process.argv[2]==='snap'&&fs.existsSync(path.join(__dirname,'src/system.js'))?R('src/system.js'):'';
const html=`<!DOCTYPE html>
<html lang="lv"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>LAIŽAM! — klikšķināms prototips</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Unbounded:wght@500;600;700;900&family=Onest:wght@400;500;600;700&family=Lora:wght@600;700&display=swap">
<style>
${R('src/styles.css')}
</style></head><body>
<div class="shell"><aside class="panel" id="panel" aria-label="Prototipa vadība"></aside><main class="stage"><div class="phone" id="phone"><div id="ui"></div><div id="fx"></div></div></main></div>
<button class="fab" data-a="panel" aria-label="Prototipa vadība: plūsmas un stāvokļi">PLŪSMAS</button>
<script src="https://cdnjs.cloudflare.com/ajax/libs/lottie-web/5.12.2/lottie.min.js"></script>
<script>
${js}
${extra}
render();bootSplash();
</script></body></html>`;
fs.mkdirSync(path.join(__dirname,'dist'),{recursive:true});
fs.writeFileSync(path.join(__dirname,'dist',process.argv[2]==='snap'?'snap.html':'index.html'),html);
// check copy keys
const keys=new Set(Object.keys(require('./src/copy.js').T));const used=new Set();(R('src/app.js')+R('src/screens.js')+R('src/premium.js')+R('src/juice.js')).replace(/\bt\("([A-Za-z0-9]+)"/g,(m,k)=>used.add(k));
const miss=[...used].filter(k=>!keys.has(k));console.log('size',html.length,'missing keys:',miss.join(',')||'none');
