import {legacyMap} from './legacy-map.mjs';
import {parseTab,ruleKey} from './finance.mjs';
const months=['jan','feb','maa','apr','mei','jun','jul','aug','sep','okt','nov','dec'];
const admin=['Inkomsten','Administratief','Overige uitgaven'];
const amount=v=>{if(typeof v!=='number'||!Number.isFinite(v)||!Number.isSafeInteger(Math.round(v*100))||Math.abs(v*100-Math.round(v*100))>0.00001)throw Error('Ongeldig geldbedrag');return v.toFixed(2).replace('.',',')};
export function readHistoricalRows(sheets){let rows=[],headers=0;for(const name of months){let header=false;for(const [i,r] of (sheets[name]||[]).entries()){
 if(r[1]==='Rekeningnummer'&&r[2]==='Muntsoort'&&r[3]==='Transactiedatum'){header=true;headers++;continue;}
 if(!header&&r[2]==='EUR'&&/^\d{8}$/.test(String(r[3]))){header=true;headers++;}
 if(!header||r[1]==null&&r[2]==null&&r[3]==null)continue;
 if(r[2]!=='EUR')throw Error(`${name}, rij ${i+1}: onverwachte rij na afschriftkop`);
 try{const account=String(r[1]).padStart(9,'0');if(!/^\d{9}$/.test(account)||typeof r[8]!=='string'||!r[8].trim()||/[\t\r\n]/.test(r[8]))throw Error('Ongeldige rekening of omschrijving');
 const line=[account,r[2],String(r[3]),amount(r[5]),amount(r[6]),String(r[4]),amount(r[7]),r[8].trim()].join('\t');rows.push({line,legacyCode:String(r[9]??'').trim(),sourceSheet:name,sourceRow:i+1});}catch(e){throw Error(`${name}, rij ${i+1}: ${e.message}`)}
 }}if(!headers||!rows.length)throw Error('Geen ondersteunde maandtabbladen met transacties gevonden');
 // Historical workbook rows need not have uninterrupted coverage; validate each individually.
 return rows.map(({line,...meta})=>({...parseTab(line)[0],...meta}));}
export function classifyLegacy(t,budgets){const m=legacyMap[t.legacyCode.toUpperCase()];if(!m||(!admin.includes(m[0])&&!budgets.some(b=>b.name===m[0]&&!b.archived)))return t;return {...t,category:m[0],subcategory:admin.includes(m[0])?'':m[1],fixed:m[2]};}
const tuple=t=>JSON.stringify([t.account,t.currency,t.date,t.valueDate,t.before,t.after,t.amount]);
export function safeFresh(existing,incoming){
 const index=rows=>{const m=new Map();for(const t of rows){const k=tuple(t);m.set(k,[...(m.get(k)||[]),t]);}return m;};
 const old=index(existing), next=index(incoming), ids=new Set(existing.map(t=>t.id)), out=[];let duplicates=0, alternate=0;
 if(new Set([...existing,...incoming].map(t=>t.account)).size>1)throw Error('Andere rekening: deze versie ondersteunt één rekening.');
 for(const t of incoming){const k=tuple(t), matches=old.get(k)||[];
 if(ids.has(t.id)){duplicates++;continue;}
 if(matches.length){if(matches.length!==1||next.get(k).length!==1)throw Error('Meerdere mogelijke overeenkomsten: controleer het afschrift.');duplicates++;alternate++;continue;}
 if(next.get(k).length!==1)throw Error('Meerdere financieel identieke regels: controleer het afschrift.');
 ids.add(t.id);out.push(t);}
 return {fresh:out,duplicates,alternate};
}
// Only manually mapped source rows qualify as historical examples. Conflicts and generic intermediaries abstain.
export function learnHistory(transactions,budgets){const groups=new Map();for(const t of transactions){if(!t.sourceSheet)continue;const key=ruleKey(t);if(!key||/TIKKIE|STRIPE|PAYPAL|BOL\.COM|AMAZON|MOLLIE|ADYEN|KLARNA/i.test(key))continue;const m=classifyLegacy({...t,category:'',subcategory:'',fixed:false},budgets);const group=groups.get(key)||[];group.push(m.category?JSON.stringify([m.category,m.subcategory||'',m.fixed]):'');groups.set(key,group);}
 const rules={};for(const [k,g] of groups){if(g.length<3||!g[0]||g.some(v=>v!==g[0]))continue;const [category,subcategory,fixed]=JSON.parse(g[0]);rules[k]={category,subcategory,fixed,source:'history',count:g.length};}return rules;}
export function prepareHistory(data,rows){const {fresh,duplicates}=safeFresh(data.transactions,rows);const mapped=fresh.map(t=>classifyLegacy(t,data.budgets));const budgets=data.budgets.map(b=>({...b,subcategories:[...new Set([...(b.subcategories||[]),...mapped.filter(t=>t.category===b.name&&t.subcategory).map(t=>t.subcategory)])]}));const transactions=[...data.transactions,...mapped];return {data:{...data,budgets,transactions},duplicates,mapped:mapped.filter(t=>t.category).length,review:mapped.filter(t=>!t.category).length,fresh:mapped.length};}
export function effectiveRules(data){return Object.fromEntries(Object.entries({...learnHistory(data.transactions,data.budgets),...data.rules}).filter(([,r])=>admin.includes(r.category)||data.budgets.some(b=>b.name===r.category&&!b.archived)));}
