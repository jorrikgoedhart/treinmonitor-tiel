import {identity,suggest,smartIndex,rememberGroup,applySelected} from './smart.mjs';
import {ruleKey} from './finance.mjs';
const tuple=t=>JSON.stringify([t.category,t.subcategory||'',!!t.fixed]);
// Learn only on an explicit completed manual choice, not while editing dropdowns.
export function confirmChoice(data,ids,choice,learn=true){
 const selected=data.transactions.filter(t=>ids.includes(t.id));
 if(!selected.length||!choice.category)throw Error('Kies een transactie en categorie.');
 let next=applySelected({...data,transactions:data.transactions.map(t=>ids.includes(t.id)?{...t,category:''}:t)},ids,choice);
 const key=identity(selected[0]).key;
 if(!learn||!key||selected.some(t=>identity(t).key!==key))return {data:next,applied:0,learned:false};
 const conflicts=next.transactions.some(t=>identity(t).key===key&&t.category&&tuple(t)!==tuple(choice));
 const existing=next.rules[key];
 const exactConflict=selected.some(t=>next.rules[ruleKey(t)]&&tuple(next.rules[ruleKey(t)])!==tuple(choice));
 if(conflicts||exactConflict||(existing&&tuple(existing)!==tuple(choice)))return {data:next,applied:0,learned:false};
 next=rememberGroup(next,key,choice);
 const index=smartIndex(next);
 const matches=next.transactions.filter(t=>!t.category&&identity(t).key===key&&suggest(next,t,index)?.level==='high'&&tuple(suggest(next,t,index))===tuple(choice));
 next=applySelected(next,matches.map(t=>t.id),choice);
 return {data:next,applied:matches.length,learned:true};
}
