(function () {
'use strict';
const api = 'https://vranquest-analytics.chrisgroz.chatgpt.site';
const login = document.getElementById('login'), report = document.getElementById('report'), status = document.getElementById('status'), actions = document.getElementById('actions'), rows = document.getElementById('rows');
let token = ''; try { token = sessionStorage.getItem('vrq:visitorAccess') || ''; } catch (_) {}
function remember(value) { token = value; try { if(value) sessionStorage.setItem('vrq:visitorAccess',value); else sessionStorage.removeItem('vrq:visitorAccess'); } catch (_) {} }
function reset() { remember(''); login.hidden=false; report.hidden=true; actions.hidden=true; rows.replaceChildren(); }
async function request(path, options={}) {
 const controller=new AbortController(), timer=setTimeout(()=>controller.abort(),12000);
 try { return await fetch(api+path,{...options,credentials:'omit',signal:controller.signal}); } finally { clearTimeout(timer); }
}
async function refresh() {
 status.textContent='Loading visitors…';
 try {
  const response=await request('/api/visits',{headers:{Authorization:'Bearer '+token}});
  if(response.status===401||response.status===403){reset();status.textContent='Enter the password to view visitors.';return;}
  if(!response.ok) throw new Error('Unavailable');
  const data=await response.json();
  const countries=new Intl.DisplayNames(['en-GB'],{type:'region'});
  rows.replaceChildren();
  for(const visit of data.visits){
   const row=document.createElement('tr');
   const country=/^[A-Z]{2}$/.test(visit.country)?countries.of(visit.country):'Unknown';
   const place=[visit.city,visit.region].filter(Boolean).filter((v,i,a)=>a.indexOf(v)===i).join(', ')||'Unknown';
   for(const value of [new Date(visit.visited_at*1000).toLocaleString('en-GB',{timeZone:'Europe/London',dateStyle:'medium',timeStyle:'short'}),visit.name||'Not entered',visit.ip,country,place,visit.browser||'Unknown']){const cell=document.createElement('td');cell.textContent=value;row.appendChild(cell);}
   rows.appendChild(row);
  }
  login.hidden=true;report.hidden=false;actions.hidden=false;
  status.textContent=data.visits.length ? data.visits.length+' visits shown.' : 'No visits recorded yet.';
 }catch(_){status.textContent='Could not load visitors. Please try again.';}
}
login.addEventListener('submit',async event=>{
 event.preventDefault();const input=document.getElementById('password'), button=login.querySelector('button');const password=input.value;input.value='';button.disabled=true;status.textContent='Signing in…';
 try {
  const response=await request('/login',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({password})});
  const data=await response.json();
  if(!response.ok){status.textContent=data.error||'Could not sign in. Please try again.';return;}
  remember(data.token);await refresh();
 }catch(_){status.textContent='Could not sign in. Please try again.';}finally{button.disabled=false;}
});
document.getElementById('refresh').addEventListener('click',refresh);
document.getElementById('logout').addEventListener('click',()=>{reset();status.textContent='Logged out.';document.getElementById('password').focus();});
if(token) refresh();
}());
