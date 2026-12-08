const $ = id => document.getElementById(id);
const board = $('board'), ctx = board.getContext('2d');
const preview = $('preview'), pctx = preview.getContext('2d');
const names = ['I', 'O', 'T', 'S', 'Z', 'J', 'L'];
const colors = ['#80d9dc', '#efce79', '#b5a0e9', '#c9ed9c', '#e99584', '#8ba9df', '#dfb17d'];
// These are drawing templates for the preview only. The game supplies all
// playfield/ghost coordinates and all gameplay decisions from WebAssembly.
const previewShapes = [ [[0,1],[1,1],[2,1],[3,1]], [[1,0],[2,0],[1,1],[2,1]], [[1,0],[0,1],[1,1],[2,1]], [[1,0],[2,0],[0,1],[1,1]], [[0,0],[1,0],[1,1],[2,1]], [[0,0],[0,1],[1,1],[2,1]], [[2,0],[0,1],[1,1],[2,1]] ];
let game, accumulator = 0, previousTime = null, started = false, lastAnnouncement = '';
const pressed = new Set();
const keyActions = new Map([['ArrowLeft',0],['ArrowRight',1],['ArrowDown',2],['ArrowUp',3],['KeyX',3],['KeyZ',4],['Space',5]]);

function clearClock() { accumulator = 0; previousTime = null; }
function announce(text) { if (text !== lastAnnouncement) { $('announcement').textContent = text; lastAnnouncement = text; } }
function block(context, x, y, size, piece, ghost = false) {
  const color = colors[piece] || colors[0];
  context.lineWidth = ghost ? 1 : 1.2;
  context.fillStyle = ghost ? '#21322c' : color;
  context.strokeStyle = ghost ? '#82997e' : '#f5ffe3aa';
  context.fillRect(x + 2, y + 2, size - 4, size - 4);
  context.strokeRect(x + 2.5, y + 2.5, size - 5, size - 5);
  if (!ghost) {
    context.fillStyle = '#0c181644';
    context.fillRect(x + 5, y + 5, size - 10, 2);
    // A distinct center mark makes piece identity readable without color.
    context.fillStyle = '#15221c';
    context.font = `${Math.max(8, size * .32)}px monospace`;
    context.textAlign = 'center'; context.textBaseline = 'middle';
    context.fillText(names[piece] || '?', x + size / 2, y + size / 2 + 1);
  }
}
function render() {
  if (!game) return;
  const mode = game.game_mode();
  const score = game.game_score(), lines = game.game_lines(), level = game.game_level();
  $('score').textContent = score.toLocaleString('en-US');
  $('lines').textContent = String(lines); $('level').textContent = String(level);
  $('mode').textContent = !started ? 'READY TO PLAY' : ['IN PLAY','PAUSED','GAME OVER','LOADING'][mode];
  $('pause').innerHTML = `${mode === 1 ? 'Resume' : 'Pause'} <span aria-hidden="true">${mode === 1 ? '▷' : 'Ⅱ'}</span>`;
  $('pause').disabled = !started || mode === 2;
  $('overlay').hidden = started && mode === 0;
  if (!started) {
    $('overlay-heading').textContent = 'A fresh start.';
    $('overlay-detail').textContent = 'Stack pieces. Clear lines. Find your rhythm.';
  } else if (mode === 1) {
    $('overlay-heading').textContent = 'Take a breath.';
    $('overlay-detail').textContent = 'Your game is right here. Resume when you’re ready.';
  } else if (mode === 2) {
    $('overlay-heading').textContent = 'Out of space.';
    $('overlay-detail').textContent = `${lines} lines cleared. Restart this seed, or try a new game.`;
  }
  $('start').hidden = started && mode !== 1;
  $('start').innerHTML = `${started ? 'Resume game' : 'Start playing'} <span aria-hidden="true">↗</span>`;
  const size = 30;
  ctx.fillStyle = '#0a1012'; ctx.fillRect(0,0,300,600);
  ctx.strokeStyle = '#1c2829'; ctx.lineWidth = .5;
  for (let x=1;x<10;x++) {ctx.beginPath();ctx.moveTo(x*size,0);ctx.lineTo(x*size,600);ctx.stroke();}
  for (let y=1;y<20;y++) {ctx.beginPath();ctx.moveTo(0,y*size);ctx.lineTo(300,y*size);ctx.stroke();}
  for (let y=4;y<24;y++) for(let x=0;x<10;x++) {
    const cell = game.game_cell(x,y); if(cell>0) block(ctx,x*size,(y-4)*size,size,cell-1);
  }
  if(mode !== 2) for(let i=0;i<4;i++) {
    const x = game.game_active_x(i), y = game.game_ghost_y(i);
    if(y>=4) block(ctx,x*size,(y-4)*size,size,game.game_piece(),true);
  }
  if(mode !== 2) for(let i=0;i<4;i++) {
    const x=game.game_active_x(i), y=game.game_active_y(i);
    if(y>=4) block(ctx,x*size,(y-4)*size,size,game.game_piece());
  }
  pctx.clearRect(0,0,preview.width,preview.height);
  const next = [];
  for(let i=0;i<5;i++) {
    const piece=game.game_next(i); next.push(names[piece]);
    const template=previewShapes[piece]; if(!template) continue;
    const unit=i===0?22:18;
    const width=(Math.max(...template.map(c=>c[0]))+1)*unit;
    const offset=(180-width)/2;
    pctx.globalAlpha=i===0?1:.65;
    for(const [x,y] of template) block(pctx,offset+x*unit,8+i*57+y*unit,unit,piece);
  }
  pctx.globalAlpha=1;
  $('preview-text').replaceChildren(...next.map(name=>{const li=document.createElement('li');li.textContent=name;return li;}));
  preview.setAttribute('aria-label',`Next pieces: ${next.join(', ')}`);
  announce(`${!started?'Ready':mode===1?'Paused':mode===2?'Game over':'Playing'}. Score ${score}. Lines ${lines}. Level ${level}.`);
}
function input(action, down) { game.game_input(action, down ? 1 : 0); }
function cleanup() {
  if(!game) return;
  pressed.clear(); input(7,true); clearClock(); render();
}
function resume() {
  if(!game || game.game_mode()===2) return;
  started=true; input(8,true); clearClock(); board.focus(); render();
}
function reset(seed) {
  pressed.clear(); game.game_reset(seed >>> 0); clearClock();
  $('seed').value=String(game.game_seed()>>>0); started=true; board.focus(); render();
}
board.addEventListener('keydown',event=>{
  if(!game) return;
  const action=keyActions.get(event.code);
  if(action!==undefined || ['KeyP','Escape','KeyR'].includes(event.code)) event.preventDefault();
  if(event.repeat || pressed.has(event.code)) return;
  if(event.code==='KeyP' || event.code==='Escape') {
    if(game.game_mode()===1) resume(); else {input(6,true);pressed.clear();clearClock();render();}
    return;
  }
  if(event.code==='KeyR') {reset(game.game_seed());return;}
  if(action!==undefined && started) {pressed.add(event.code);input(action,true);}
});
board.addEventListener('keyup',event=>{
  const action=keyActions.get(event.code);
  if(action!==undefined) {event.preventDefault();pressed.delete(event.code);if(game) input(action,false);}
});
board.addEventListener('blur',cleanup);
window.addEventListener('blur',cleanup);
document.addEventListener('visibilitychange',()=>{if(document.hidden) cleanup();});
$('start').addEventListener('click',resume);
// Preserve board focus for pointer activation. Keyboard navigation still moves
// focus normally and therefore pauses when it leaves the playfield.
for(const id of ['pause','restart','new-game']) $(id).addEventListener('mousedown',event=>event.preventDefault());
$('pause').addEventListener('click',()=>{if(game.game_mode()===1) resume();else cleanup();});
$('restart').addEventListener('click',()=>reset(game.game_seed()));
$('new-game').addEventListener('click',()=>{const seed=new Uint32Array(1);crypto.getRandomValues(seed);reset(seed[0]);});
$('seed-form').addEventListener('submit',event=>{
  event.preventDefault();
  const raw=$('seed').value.trim(), seed=Number(raw);
  if(!/^\d+$/.test(raw) || !Number.isInteger(seed) || seed<0 || seed>4294967295) {
    $('seed').setCustomValidity('Enter a whole-number seed from 0 to 4294967295.');$('seed').reportValidity();return;
  }
  $('seed').setCustomValidity('');reset(seed);
});
$('seed').addEventListener('input',()=>$('seed').setCustomValidity(''));
function frame(time) {
  if(game && started && game.game_mode()===0 && !document.hidden) {
    if(previousTime!==null) accumulator+=Math.min(250,Math.max(0,time-previousTime));
    previousTime=time;
    while(accumulator>=10) {game.game_step();accumulator-=10;if(game.game_mode()!==0){clearClock();break;}}
  } else clearClock();
  render();requestAnimationFrame(frame);
}
async function load() {
  try {
    const response=await fetch('./game.wasm');
    if(!response.ok) throw new Error(`game.wasm returned HTTP ${response.status}`);
    const module=await WebAssembly.compile(await response.arrayBuffer());
    const imports=WebAssembly.Module.imports(module);
    if(imports.length) throw new Error(`Unexpected WebAssembly imports: ${imports.map(i=>`${i.module}.${i.name}`).join(', ')}`);
    const instance=await WebAssembly.instantiate(module,{}); game=instance.exports;
    game.game_reset(1);input(7,true);$('seed').value=String(game.game_seed()>>>0);
    for(const button of document.querySelectorAll('button')) button.disabled=false;
    $('start').hidden=false;render();requestAnimationFrame(frame);
  } catch(error) {
    document.body.classList.add('error');$('mode').textContent='LOAD FAILED';
    $('overlay-heading').textContent='Couldn’t load the game.';
    $('overlay-detail').textContent=`${error.message}. Serve the complete dist folder over HTTP, then reload.`;
    announce($('overlay-detail').textContent);console.error(error);
  }
}
load();
