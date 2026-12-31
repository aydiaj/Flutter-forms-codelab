(() => {
 'use strict';
 const steps=[['Quick recap',12],['State & ownership',8],['Reset and save',25],['Input constraints',20],['Reusable validation',15],['Beyond text fields',30],['Verify & reflect',10]];
 const $=s=>document.querySelector(s), $$=s=>Array.from(document.querySelectorAll(s));
 const key='sict235-forms-codelab-v1';
 let saved={};try{saved=JSON.parse(localStorage.getItem(key)||'{}')||{}}catch(_){}
 let done=new Set(Array.isArray(saved.done)?saved.done.filter(x=>Number.isInteger(x)&&x>=0&&x<steps.length):[]);
 let checks=new Set(Array.isArray(saved.checks)?saved.checks:[]);
 function persist(){try{localStorage.setItem(key,JSON.stringify({done:[...done],checks:[...checks],theme:document.documentElement.dataset.theme}))}catch(_){}}
 let current=0, timer;
 function toast(message){$('#toast').textContent=message;$('#toast').hidden=false;clearTimeout(timer);timer=setTimeout(()=>$('#toast').hidden=true,2200)}
 function toggleSidebar(open){$('#sidebar').classList.toggle('open',open);$('#scrim').hidden=!open;$('#menuToggle').setAttribute('aria-expanded',String(open))}
 $('#menuToggle').addEventListener('click',()=>toggleSidebar(!$('#sidebar').classList.contains('open')));
 $('#sidebarClose').addEventListener('click',()=>toggleSidebar(false));
 $('#scrim').addEventListener('click',()=>toggleSidebar(false));
 document.addEventListener('keydown',e=>{if(e.key==='Escape')toggleSidebar(false)});
 function theme(mode){document.documentElement.dataset.theme=mode;$('#themeToggle').textContent=mode==='dark'?'☀':'◐';persist()}
 theme(saved.theme==='dark'?'dark':'light');
 $('#themeToggle').addEventListener('click',()=>theme(document.documentElement.dataset.theme==='dark'?'light':'dark'));
 function updateProgress(){
  $('#progressLabel').textContent=done.size+' of '+steps.length;
  let pct=done.size/steps.length*100;$('#progressFill').style.width=pct+'%';$('#progressbar').setAttribute('aria-valuenow',String(Math.round(pct)));
  $$('.step-link').forEach((b,i)=>b.classList.toggle('done',done.has(i)));
  $('#markBtn').classList.toggle('done',done.has(current));
  $('#markBtn').textContent=done.has(current)?'✓ Completed':'✓ Mark completed';
  $('#markBtn').setAttribute('aria-pressed',String(done.has(current)));
 }
 function show(i, writeHash=true, scroll=true){
   current=Math.max(0,Math.min(steps.length-1,Number.isInteger(i)?i:0));
   $$('.lesson').forEach(p=>{const active=Number(p.dataset.panel)===current;p.hidden=!active;p.classList.toggle('active',active)});
   $$('.step-link').forEach((b,j)=>{b.classList.toggle('active',j===current);if(j===current)b.setAttribute('aria-current','step');else b.removeAttribute('aria-current')});
   $('#pageIndex').textContent='STEP '+String(current+1).padStart(2,'0')+' OF 07';
   $('#footerDuration').textContent=steps[current][1]+' minute segment';
   $('#prevBtn').disabled=current===0;
   $('#nextBtn').textContent=current===steps.length-1?'Finish workshop ✓':'Next step →';
   updateProgress();
   toggleSidebar(false);
   if(writeHash && location.hash!=='#'+current)history.pushState(null,'','#'+current);
   if(scroll){window.scrollTo({top:0,behavior:'instant'});$('#content').focus({preventScroll:true})}
 }
 $$('.step-link').forEach(b=>b.addEventListener('click',()=>show(Number(b.dataset.step))));
 $('#prevBtn').addEventListener('click',()=>show(current-1));
 $('#nextBtn').addEventListener('click',()=>{if(current===steps.length-1){toast('Workshop complete. Verify your actual Flutter app.');return}show(current+1)});
 $('#markBtn').addEventListener('click',()=>{if(done.has(current))done.delete(current);else done.add(current);updateProgress();persist();toast(done.has(current)?'Step marked completed':'Step marked incomplete')});
 const fromHash=()=>/^#[0-6]$/.test(location.hash)?Number(location.hash.slice(1)):0;
 window.addEventListener('popstate',()=>show(fromHash(),false));
 window.addEventListener('hashchange',()=>show(fromHash(),false));
 show(fromHash(),false,false);
 steps.forEach(([name,min],i)=>{const d=document.createElement('div');d.className='timeline-item';d.innerHTML='<b>'+String(i+1).padStart(2,'0')+' · '+min+' MIN</b><strong>'+name+'</strong>';$('#timeline').appendChild(d)});
 $$('.quiz button').forEach(button=>button.addEventListener('click',()=>{
   const q=button.closest('.quiz');q.querySelectorAll('button').forEach(b=>b.classList.remove('correct','incorrect'));const correct=button.dataset.answer==='true';
   button.classList.add(correct?'correct':'incorrect');
   const feedback=q.querySelector('.feedback');feedback.textContent=(correct?'Correct. ':'Try again. ')+feedback.dataset.explanation;
 }));
 $$('.copy-btn').forEach(b=>b.addEventListener('click',async()=>{
   const code=b.closest('.command').querySelector('code').textContent;
   try {await navigator.clipboard.writeText(code);toast('Code copied')} catch(_){
     const el=document.createElement('textarea');el.value=code;el.style.position='fixed';el.style.left='-9999px';document.body.append(el);el.select();
     try{if(document.execCommand('copy'))toast('Code copied');else toast('Select and copy the code manually')}catch(_){toast('Select and copy the code manually')}finally{el.remove()}
   }
 }));
 $('#printBtn').addEventListener('click',()=>window.print());
 $$('[data-check]').forEach(el=>{el.checked=checks.has(Number(el.dataset.check));el.addEventListener('change',()=>{const n=Number(el.dataset.check);if(el.checked)checks.add(n);else checks.delete(n);persist()})});
 // Illustrative simulation: separate the current draft from a saved value.
 $('#simValidate').onclick=()=>$('#simStatus').textContent=$('#draft').value.trim()?'Validation passed. No data collected yet.':'Validation failed. Enter a value.';
 $('#simSave').onclick=()=>{$('#simSnapshot').textContent=$('#draft').value||'(empty string)';$('#simStatus').textContent='Saved current draft. The form has not validated or reset automatically.'};
 $('#simReset').onclick=()=>{$('#draft').value='';$('#simStatus').textContent='Draft restored to its initial empty value. Saved snapshot unchanged.'};
 function updatePhone(){const v=$('#phoneProposal').value;$('#filterOutput').textContent=v.replace(/[^0-9]/g,'')||'(empty)';$('#predicateOutput').textContent=/^\+?[0-9() .-]*$/.test(v)?'Accept: '+(v||'(empty)'):'Reject: keep previous edit'}
 $('#phoneProposal').addEventListener('input',updatePhone);updatePhone();
 const plain=$('#plainTerms'), registered=$('#registeredTerms'), ps=$('#plainStatus'), rs=$('#registeredStatus');
 $('#termsValidate').onclick=()=>{ps.textContent='Not included in form validation.';rs.textContent=registered.checked?'Valid.':'Error: Accept the terms';rs.classList.toggle('error',!registered.checked)};
 $('#termsSave').onclick=()=>{ps.textContent='No form save callback.';rs.textContent='onSaved called.';rs.classList.remove('error');$('#termsSaved').textContent='Saved value: '+registered.checked};
 $('#termsReset').onclick=()=>{registered.checked=false;ps.textContent='Outside form: unchanged.';rs.textContent='Restored to initialValue: false';rs.classList.remove('error')};
 registered.addEventListener('change',()=>{rs.textContent=registered.checked?'field.didChange(true) · valid':'field.didChange(false) · error: Accept the terms';rs.classList.toggle('error',!registered.checked)});
})();
