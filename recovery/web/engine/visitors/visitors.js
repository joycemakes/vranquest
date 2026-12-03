(function () {
'use strict';
const api = 'https://vranquest-analytics.chrisgroz.chatgpt.site';
const $ = id => document.getElementById(id);
const login = $('login'), report = $('report'), status = $('status'), actions = $('actions');
const number = new Intl.NumberFormat('en-GB');
const dates = new Intl.DateTimeFormat('en-GB', {timeZone:'Europe/London', dateStyle:'medium', timeStyle:'short'});
const countries = new Intl.DisplayNames(['en-GB'], {type:'region'});
const maps = [
 ['MAP01','Now Showing'], ['MAP02','Landlord'], ['MAP09','On Air'], ['MAP10','Passport Office'],
 ['MAP03','Scandinavia'], ['MAP04','The Gathering'], ['MAP11','The Duel'], ['MAP05','Quebec'],
 ['MAP06','Toronto'], ['MAP07','The Hill'], ['MAP08','The Chamber']
];
const mapNames = new Map([...maps,['MAP12','The Basement']]);
const sessionLabels = {loading:'Loading',title:'Title screen',playing:'Playing',paused:'Paused',background:'In background',stalled:'Stalled',unknown:'Unknown'};
let token = '', data = null, activeTab = 'leaderboard', selectedPlayer = '', loading = false, authVersion = 0, reportLoadedAt = 0;
const requests = new Set();
try { token = sessionStorage.getItem('vrq:visitorAccess') || ''; } catch (_) {}
const amount = value => Math.max(0, Number.isFinite(Number(value)) ? Number(value) : 0);
const formatNumber = value => number.format(amount(value));
function time(value) {
 const seconds = Math.floor(amount(value) / 1000);
 if (seconds < 60) return seconds + 's';
 const minutes = Math.floor(seconds / 60);
 if (minutes < 60) return minutes + 'm ' + seconds % 60 + 's';
 const hours = Math.floor(minutes / 60);
 if (hours < 24) return hours + 'h ' + minutes % 60 + 'm';
 return Math.floor(hours / 24) + 'd ' + hours % 24 + 'h';
}
function date(value) { return amount(value) ? dates.format(new Date(amount(value) * 1000)) : 'Unknown'; }
function playTime(value) { return value===undefined || value===null ? 'Not recorded' : amount(value) ? time(value) : 'No gameplay recorded'; }
function recordedTime(value) { return value===undefined || value===null ? 'Not recorded' : time(value); }
function percent(focused, elapsed) { return amount(elapsed) ? Math.min(100, amount(focused) / amount(elapsed) * 100) : null; }
function country(value) { return /^[A-Z]{2}$/.test(value || '') ? countries.of(value) || value : 'Unknown'; }
function element(tag, text, className) {
 const node = document.createElement(tag);
 if (text !== undefined) node.textContent = text;
 if (className) node.className = className;
 return node;
}
function cell(row, text, className) { const node = element('td', text, className); row.appendChild(node); return node; }
function empty(tbody, columns, text) { const row=element('tr'),td=cell(row,text,'empty');td.colSpan=columns;tbody.appendChild(row); }
function badge(player) { return amount(player.assisted) ? element('span','Assisted','badge') : null; }
function timing(row, record, legacy=false) {
 const td=cell(row,undefined,'timing-cell');
 td.append(element('span',legacy?'Not recorded':playTime(record.play_ms),'play-time'));
 td.append(element('small','Page open: '+(legacy?'Not recorded':recordedTime(record.elapsed_ms))));
 td.append(element('small','Focused: '+(legacy?'Not recorded':recordedTime(record.focused_ms))));
 return td;
}
function latestVisit(playerId) {
 return (data.visits||[]).filter(visit=>visit.player_id===playerId).sort((a,b)=>amount(b.last_seen)-amount(a.last_seen)||amount(b.visited_at)-amount(a.visited_at))[0];
}
function sessionContent(visit, detailed=false) {
 const node=element('div',undefined,'session-info');
 const state=visit && Object.prototype.hasOwnProperty.call(sessionLabels,visit.status)?visit.status:'unknown';
 const seen=amount(visit?.last_seen),generated=amount(data?.generatedAt);
 const now=generated?generated+(reportLoadedAt?Math.max(0,Date.now()-reportLoadedAt)/1000:0):Date.now()/1000;
 const age=seen?Math.max(0,now-seen):null,disconnected=age!==null&&age>60;
 node.appendChild(element('span',disconnected?'Disconnected':sessionLabels[state],'session-badge state-'+(disconnected?'disconnected':state)));
 if(disconnected)node.appendChild(element('small','Last reported: '+sessionLabels[state]));
 const map=visit?.current_map;
 node.appendChild(element('small',map?'Level: '+(mapNames.get(map)||map):'No level reported'));
 node.appendChild(element('small',age===null?'Last update: unknown':'Last update: '+(age<1?'just now':time(age*1000)+' ago')));
 if(visit?.startup_error)node.appendChild(element('small','Startup: '+String(visit.startup_error),'startup-error'));
 if(detailed){
  node.appendChild(element('small',!visit?'No recent visit is available in this report.':state==='unknown'?'Startup diagnostics are unknown for this visit.':amount(visit.engine_seen)?'The game engine has reported during this visit.':'No game engine signal recorded yet.'));
  if(disconnected)node.appendChild(element('small','No signal for over 60 seconds. The window may still be open.'));
 }
 return node;
}
function sessionCell(row, visit) { const td=cell(row,undefined,'session-cell');td.appendChild(sessionContent(visit));return td; }
function activity(row, record, legacy=false) {
 const td=cell(row,undefined,'activity-cell'), value=percent(record.focused_ms,record.elapsed_ms);
 if (legacy || value===null) { td.textContent=legacy?'Not recorded':'No time yet';return; }
 const label=element('span',Math.round(value)+'%');
 const bar=element('span',undefined,'activity-track'),fill=element('span');
 fill.style.width=value+'%';bar.appendChild(fill);bar.setAttribute('aria-hidden','true');td.append(label,bar);
}
function playerCell(row, player, fallbackName='') {
 const td=cell(row,undefined,'player-cell');
 const name=player?.name || fallbackName || 'Name not entered';
 if (player?.id) {
  const button=element('button',name,'player-link');button.type='button';
  button.addEventListener('click',()=>openPlayer(player.id));td.appendChild(button);
  td.appendChild(element('small',player.id.slice(0,8),'mono'));
  const assisted=badge(player);if(assisted)td.appendChild(assisted);
 } else {td.append(element('span',name),element('small','Earlier visit','muted'));}
 return td;
}
function remember(value) {
 token=value;
 try { if(value) sessionStorage.setItem('vrq:visitorAccess',value); else sessionStorage.removeItem('vrq:visitorAccess'); } catch (_) {}
}
function reset() {
 authVersion++;remember('');for(const controller of requests)controller.abort();requests.clear();
 data=null;selectedPlayer='';$('search').value='';login.hidden=false;report.hidden=true;actions.hidden=true;$('player-detail').hidden=true;
 for(const id of ['summary','leaderboard-rows','player-rows','visit-rows','detail-summary','detail-session','detail-levels','detail-visits'])$(id).replaceChildren();
 for(const id of ['detail-title','detail-id','result-count'])$(id).textContent='';
}
async function request(path, options={}) {
 const controller=new AbortController(),timer=setTimeout(()=>controller.abort(),12000);requests.add(controller);
 try{return await fetch(api+path,{...options,credentials:'omit',signal:controller.signal});}
 finally{clearTimeout(timer);requests.delete(controller);}
}
function summary() {
 const s=data.summary||{}, active=percent(s.focused_ms,s.elapsed_ms);
 const at=amount(data.generatedAt)?amount(data.generatedAt)+Math.max(0,Date.now()-reportLoadedAt)/1000:Date.now()/1000;
 const livePlayers=new Set((data.visits||[]).filter(v=>v.status==='playing' && at-amount(v.last_seen)<=60).map(v=>v.player_id).filter(Boolean));
 const cards=[['Playing now',formatNumber(livePlayers.size),'Gameplay signal within 60 seconds'],['Recognised players',formatNumber(s.players),'Distinct browser IDs'],['Returning players',formatNumber(s.returning_players),'More than one visit'],['Visits',formatNumber(s.sessions),'Recorded sessions'],['Playing time',playTime(s.play_ms),'Across recorded players'],['Active window',active===null?'No time yet':Math.round(active)+'%','Focused: '+recordedTime(s.focused_ms)],['Page open',recordedTime(s.elapsed_ms),'Total recorded visit time']];
 $('summary').replaceChildren();
 for(const [title,value,note] of cards){const card=element('article',undefined,'summary-card');card.append(element('h2',title),element('p',value,'metric'+(value==='No gameplay recorded'?' metric-message':'')),element('p',note,'metric-note'));$('summary').appendChild(card);}
}
function matches(player,query) {return !query || [player.name,player.id,player.ip].some(value=>String(value||'').toLowerCase().includes(query));}
function render() {
 if(!data)return;
 const query=$('search').value.trim().toLowerCase(),players=Array.isArray(data.players)?data.players:[],visits=Array.isArray(data.visits)?data.visits:[];
 const people=new Map(players.map(player=>[player.id,player]));
 const filtered=players.filter(player=>matches(player,query));
 const boards=$('leaderboard-rows'),peopleRows=$('player-rows'),visitRows=$('visit-rows');
 boards.replaceChildren();peopleRows.replaceChildren();visitRows.replaceChildren();
 players.forEach((player,index)=>{
  if(!matches(player,query))return;
  const row=element('tr');cell(row,index+1,'rank');playerCell(row,player);
  cell(row,formatNumber(player.levels)+' / '+(data.totalLevels||11),'numeric');cell(row,formatNumber(player.score),'score numeric');
  timing(row,player);activity(row,player);sessionCell(row,latestVisit(player.id));cell(row,date(player.last_seen),'nowrap');boards.appendChild(row);
 });
 for(const player of [...filtered].sort((a,b)=>amount(b.last_seen)-amount(a.last_seen))){
  const row=element('tr');playerCell(row,player);cell(row,formatNumber(player.sessions),'numeric');timing(row,player);activity(row,player);sessionCell(row,latestVisit(player.id));
  cell(row,date(player.first_seen),'nowrap');cell(row,date(player.last_seen),'nowrap');cell(row,country(player.country));cell(row,player.ip||'Unknown','mono');peopleRows.appendChild(row);
 }
 const selectedVisits=visits.filter(visit=>!query || [visit.name,visit.player_id,visit.ip,people.get(visit.player_id)?.name].some(value=>String(value||'').toLowerCase().includes(query))).sort((a,b)=>amount(b.last_seen)-amount(a.last_seen)||amount(b.visited_at)-amount(a.visited_at));
 for(const visit of selectedVisits){
  const row=element('tr'),legacy=!visit.player_id;
  cell(row,date(visit.visited_at),'nowrap');playerCell(row,people.get(visit.player_id),visit.name);
  timing(row,visit,legacy);activity(row,visit,legacy);sessionCell(row,visit);cell(row,visit.ip||'Unknown','mono');
  const place=[visit.city,visit.region].filter(Boolean).filter((value,index,array)=>array.indexOf(value)===index).join(', ');
  cell(row,country(visit.country)+(place?' · '+place:''));cell(row,visit.browser||'Unknown');visitRows.appendChild(row);
 }
 if(!filtered.length){empty(boards,8,query?'No players match your search.':'No player records yet.');empty(peopleRows,9,query?'No players match your search.':'New player records appear after the updated game is opened.');}
 if(!selectedVisits.length)empty(visitRows,8,query?'No visits match your search.':'No visits recorded yet.');
 $('result-count').textContent=activeTab==='visits'?formatNumber(selectedVisits.length)+' of '+formatNumber(visits.length)+' recent visits shown.':formatNumber(filtered.length)+' of '+formatNumber(players.length)+' player records shown.';
 if(selectedPlayer)renderPlayer();
}
function renderPlayer() {
 const player=data.players.find(item=>item.id===selectedPlayer);
 if(!player){selectedPlayer='';$('player-detail').hidden=true;return;}
 $('detail-title').textContent=player.name||'Name not entered';$('detail-id').textContent=player.id;
 $('detail-summary').replaceChildren();
 const active=percent(player.focused_ms,player.elapsed_ms);
 const metrics=[['Visits',formatNumber(player.sessions)],['Playing time',playTime(player.play_ms)],['Page open',recordedTime(player.elapsed_ms)],['Focused time',recordedTime(player.focused_ms)],['Active window',active===null?'No time yet':Math.round(active)+'%'],['Best campaign score',formatNumber(player.score)]];
 for(const [label,value] of metrics){const item=element('div');item.append(element('span',label),element('strong',value));$('detail-summary').appendChild(item);}
 const assisted=badge(player);if(assisted)$('detail-summary').appendChild(assisted);
 $('detail-session').replaceChildren(element('h3','Latest session'),sessionContent(latestVisit(selectedPlayer),true));
 const earned=new Map((data.levels||[]).filter(level=>level.player_id===selectedPlayer).map(level=>[level.map,level]));
 $('detail-levels').replaceChildren();
 for(const [map,name] of maps){
  const level=earned.get(map),item=element('article',undefined,'level'+(level?' complete':''));
  item.append(element('small',level?'COMPLETED':'NOT COMPLETED','level-state'),element('h4',name));
  if(level)item.append(element('p',formatNumber(level.score)+' points'),element('small',date(level.completed_at)));
  else item.append(element('p','No completion recorded'));
  $('detail-levels').appendChild(item);
 }
 const rows=$('detail-visits');rows.replaceChildren();
 const recent=data.visits.filter(visit=>visit.player_id===selectedPlayer).sort((a,b)=>amount(b.last_seen)-amount(a.last_seen)||amount(b.visited_at)-amount(a.visited_at)).slice(0,12);
 for(const visit of recent){const row=element('tr');cell(row,date(visit.visited_at),'nowrap');timing(row,visit);activity(row,visit);sessionCell(row,visit);cell(row,visit.ip||'Unknown','mono');rows.appendChild(row);}
 if(!recent.length)empty(rows,5,'No visits for this player in the recent visit log.');
 $('player-detail').hidden=false;
}
function openPlayer(id) {selectedPlayer=id;renderPlayer();$('detail-title').focus({preventScroll:true});$('player-detail').scrollIntoView({block:'start',behavior:'auto'});}
function tab(name,focus=false) {
 activeTab=name;
 for(const button of document.querySelectorAll('[data-tab]')){const selected=button.dataset.tab===name;button.setAttribute('aria-selected',String(selected));button.tabIndex=selected?0:-1;$('panel-'+button.dataset.tab).hidden=!selected;if(selected&&focus)button.focus();}
 render();
}
async function refresh(silent=false) {
 if(!token||loading)return;
 loading=true;const version=authVersion,access=token;$('refresh').disabled=true;report.setAttribute('aria-busy','true');
 if(!silent)status.textContent='Loading player analytics…';
 try{
  const response=await request('/api/analytics',{headers:{Authorization:'Bearer '+access}});
  if(version!==authVersion||access!==token)return;
  if(response.status===401||response.status===403){reset();status.textContent='Enter the password to view analytics.';return;}
  if(!response.ok)throw new Error('Unavailable');
  const next=await response.json();if(version!==authVersion||access!==token)return;
  if(!Array.isArray(next.players)||!Array.isArray(next.visits))throw new Error('Invalid report');
  data=next;reportLoadedAt=Date.now();summary();render();login.hidden=true;report.hidden=false;actions.hidden=false;
  status.textContent='Updated '+new Date().toLocaleTimeString('en-GB',{timeZone:'Europe/London',hour:'2-digit',minute:'2-digit',second:'2-digit'})+' UK · refreshes every 30 seconds while this page is visible.';
 }catch(error){if(version===authVersion&&error.name!=='AbortError')status.textContent=data?'Could not refresh. The last loaded report is still shown.':'Could not load analytics. Please try again.';}
 finally{loading=false;$('refresh').disabled=false;report.removeAttribute('aria-busy');}
}
login.addEventListener('submit',async event=>{
 event.preventDefault();const input=$('password'),button=login.querySelector('button'),password=input.value,version=authVersion;input.value='';button.disabled=true;status.textContent='Signing in…';
 try{
  const response=await request('/login',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({password})});
  const result=await response.json();if(version!==authVersion)return;
  if(!response.ok){status.textContent=result.error||'Could not sign in. Please try again.';return;}
  if(typeof result.token!=='string')throw new Error('Invalid response');
  remember(result.token);await refresh();
 }catch(error){if(version===authVersion&&error.name!=='AbortError')status.textContent='Could not sign in. Please try again.';}finally{button.disabled=false;}
});
$('refresh').addEventListener('click',()=>refresh());
$('logout').addEventListener('click',()=>{reset();status.textContent='Logged out.';$('password').focus();});
$('search').addEventListener('input',render);
$('close-detail').addEventListener('click',()=>{selectedPlayer='';$('player-detail').hidden=true;$('tab-'+activeTab).focus();});
for(const button of document.querySelectorAll('[data-tab]')){
 button.addEventListener('click',()=>tab(button.dataset.tab));
 button.addEventListener('keydown',event=>{const tabs=['leaderboard','players','visits'];let index=tabs.indexOf(activeTab);if(event.key==='ArrowRight')index=(index+1)%3;else if(event.key==='ArrowLeft')index=(index+2)%3;else if(event.key==='Home')index=0;else if(event.key==='End')index=2;else return;event.preventDefault();tab(tabs[index],true);});
}
setInterval(()=>{if(token&&!document.hidden){if(data){summary();render();}refresh(true);}},30000);
document.addEventListener('visibilitychange',()=>{if(token&&!document.hidden)refresh(true);});
if(token)refresh();
}());
