import test from 'node:test';import assert from 'node:assert/strict';import {parseTab,mergeTransactions,budgetFor} from '../lib/finance.mjs';
const sample='TEST\tEUR\t20270101\t1000,00\t900,00\t20270101\t-100,00\tSEPA NAAM: TESTWINKEL\nTEST\tEUR\t20270102\t900,00\t950,00\t20270102\t50,00\tTEST';
test('validatie en herimport',()=>{const t=parseTab(sample);assert.equal(t.length,2);assert.equal(t[0].amount,-10000);assert.equal(mergeTransactions(t,t,{}).length,2);assert.throws(()=>parseTab(sample.replace('950,00','951,00')));});
test('corrigerend budget behoudt tekort',()=>{const b={name:'Boodschappen',amount:75000,mode:'negative'};const t=[{date:'2027-01-10',amount:-85000,category:b.name},{date:'2027-02-10',amount:-70000,category:b.name}];assert.equal(budgetFor(b,'2027-02',t).effective,65000);assert.equal(budgetFor(b,'2027-03',t).carry,-5000);});
test('negatieve effectieve ruimte blijft schuld',()=>{const b={name:'Wonen',amount:10000,mode:'both'};const t=[{date:'2027-01-10',amount:-35000,category:b.name},{date:'2027-02-10',amount:-2000,category:b.name}];assert.equal(budgetFor(b,'2027-02',t).available,0);assert.equal(budgetFor(b,'2027-03',t).carry,-17000)});

import {addCategory,renameCategory,addSubcategory} from '../lib/category.mjs';
import {test as categoryTest} from 'node:test';
import {strict as check} from 'node:assert';
categoryTest('categorie hernoemen behoudt budget en koppelingen',()=>{let d={budgets:[{name:'Kinderen',amount:25000}],transactions:[{id:'a',category:'Kinderen'}],rules:{x:{category:'Kinderen'}}};d=renameCategory(d,'Kinderen','Gezin');check.equal(d.budgets[0].amount,25000);check.equal(d.transactions[0].category,'Gezin');check.equal(d.rules.x.category,'Gezin');});
categoryTest('subcategorie toevoegen en dubbele namen weigeren',()=>{let d={budgets:[],transactions:[],rules:{}};d=addCategory(d,'Test');d=addSubcategory(d,'Test','Kleding');check.deepEqual(d.budgets[0].subcategories,['Kleding']);check.throws(()=>addCategory(d,'test'));check.throws(()=>addSubcategory(d,'Test','kleding'));});
